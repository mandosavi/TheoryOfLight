#!/usr/bin/env python3
"""
Phase 5 Ephemeris Adapter (MIT / Public-Domain Stack — ZERO AGPL)

Converts birth date/time/location -> exact `ChartSnapshot` JSON + `EvalBundle`
JSON (`dasha`, `transits`, `query`) compatible with `lightctl`.

Stack:
- Skyfield (MIT)
- NASA JPL DE421 ephemeris (`de421.bsp`, public domain; cached locally)

Strictly decoupled from the Lean 4 trust boundary: Lean never trusts Python
floating-point math; it only consumes discrete, exact integer `Arcsec` snapshots.
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import math
import pathlib
from typing import Dict, List, Tuple

from skyfield.api import Loader

SIGNS = [
    "aries", "taurus", "gemini", "cancer", "leo", "virgo",
    "libra", "scorpio", "sagittarius", "capricorn", "aquarius", "pisces",
]

VIM_ORDER: List[Tuple[str, int]] = [
    ("ketu", 7), ("venus", 20), ("sun", 6), ("moon", 10),
    ("mars", 7), ("rahu", 18), ("jupiter", 16), ("saturn", 19), ("mercury", 17),
]

DAYS_PER_YEAR = 365.2425  # Canonical Gregorian year length (explicitly recorded)
DEFAULT_EPHEMERIS = "de421.bsp"

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
CACHE_DIR = REPO_ROOT / ".venv" / "ephemeris_cache"


def load_ephemeris():
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    loader = Loader(str(CACHE_DIR))
    ts = loader.timescale()
    eph = loader(DEFAULT_EPHEMERIS)
    return ts, eph


def parse_iso_utc(date_str: str, time_str: str, tz_offset_hours: float) -> dt.datetime:
    """Parse local YYYY-MM-DD + HH:MM[:SS] + UTC offset hours -> timezone-aware UTC datetime."""
    parts = [int(x) for x in time_str.split(":")]
    hh = parts[0]
    mm = parts[1] if len(parts) > 1 else 0
    ss = parts[2] if len(parts) > 2 else 0
    y, mo, d = [int(x) for x in date_str.split("-")]
    tz = dt.timezone(dt.timedelta(hours=tz_offset_hours))
    local_dt = dt.datetime(y, mo, d, hh, mm, ss, tzinfo=tz)
    return local_dt.astimezone(dt.timezone.utc)


def julian_centuries_tt(t) -> float:
    return (t.tt - 2451545.0) / 36525.0


def lahiri_ayanamsa_deg(t) -> float:
    """
    Mean Lahiri (Chitrapaksha) Ayanamsa.
    J2000.0 baseline: 23°51'25.53" (23.85709233°), IAU 2003 precession in longitude.
    Accurate within a few arcseconds vs. Swiss Ephemeris SE_SIDM_LAHIRI across 1900–2100.
    """
    T = julian_centuries_tt(t)
    p_arcsec = 5028.796195 * T + 1.1054348 * (T ** 2) + 0.00007964 * (T ** 3)
    return 23.85709233 + p_arcsec / 3600.0


def ayanamsa_deg(t, name: str) -> float:
    base = lahiri_ayanamsa_deg(t)
    if name == "lahiri":
        return base
    if name == "kp":
        return base - 0.095
    if name == "raman":
        return base - 1.448
    if name == "faganBradley":
        return base + 0.880
    raise ValueError(f"Unsupported ayanamsa '{name}' (use lahiri|kp|raman|faganBradley)")


def mean_obliquity_deg(t) -> float:
    """Meeus Ch. 22 Eq. 22.2 mean obliquity of the ecliptic."""
    T = julian_centuries_tt(t)
    return (
        23.4392911
        - 0.013004167 * T
        - 1.63889e-7 * (T ** 2)
        + 5.03611e-7 * (T ** 3)
    )


def mean_rahu_tropical_deg(t) -> float:
    """Meeus Ch. 47 Eq. 47.7 mean ascending lunar node longitude of date."""
    T = julian_centuries_tt(t)
    omega = (
        125.0445479
        - 1934.1362891 * T
        + 0.0020754 * (T ** 2)
        + (T ** 3) / 467441.0
        - (T ** 4) / 60616000.0
    )
    return omega % 360.0


def ascendant_tropical_deg(t, lat_deg: float, lon_deg: float) -> float:
    """Compute exact tropical ecliptic Ascendant (Lagna) longitude in [0, 360)."""
    lst_deg = (t.gast * 15.0 + lon_deg) % 360.0
    lst = math.radians(lst_deg)
    eps = math.radians(mean_obliquity_deg(t))
    lat = math.radians(lat_deg)
    num = math.cos(lst)
    den = -(math.sin(lst) * math.cos(eps) + math.tan(lat) * math.sin(eps))
    return math.degrees(math.atan2(num, den)) % 360.0


def deg_to_arcsec(deg: float) -> int:
    return int(round((deg % 360.0) * 3600.0)) % 1296000


def arcsec_to_dms(arcsec: int) -> Dict[str, object]:
    sign_idx = (arcsec // 108000) % 12
    rem = arcsec % 108000
    d = rem // 3600
    rem %= 3600
    m = rem // 60
    s = rem % 60
    return {"sign": SIGNS[sign_idx], "deg": d, "min": m, "sec": s}


def compute_sidereal_positions(
    ts, eph, utc_dt: dt.datetime, lat_deg: float, lon_deg: float, ayanamsa_name: str
) -> Tuple[int, Dict[str, int], float]:
    t = ts.from_datetime(utc_dt)
    ayan = ayanamsa_deg(t, ayanamsa_name)
    earth = eph["earth"]

    body_map = {
        "sun": eph["sun"],
        "moon": eph["moon"],
        "mars": eph["mars"],
        "mercury": eph["mercury"],
        "jupiter": eph["jupiter barycenter"],
        "venus": eph["venus"],
        "saturn": eph["saturn barycenter"],
    }

    longs: Dict[str, int] = {}
    for name, body in body_map.items():
        _, ecl_lon, _ = earth.at(t).observe(body).apparent().ecliptic_latlon(epoch="date")
        sid_deg = (ecl_lon.degrees - ayan) % 360.0
        longs[name] = deg_to_arcsec(sid_deg)

    rahu_trop = mean_rahu_tropical_deg(t)
    rahu_sid = (rahu_trop - ayan) % 360.0
    ketu_sid = (rahu_sid + 180.0) % 360.0
    longs["rahu"] = deg_to_arcsec(rahu_sid)
    longs["ketu"] = deg_to_arcsec(ketu_sid)

    lagna_trop = ascendant_tropical_deg(t, lat_deg, lon_deg)
    lagna_sid = (lagna_trop - ayan) % 360.0
    lagna_arcsec = deg_to_arcsec(lagna_sid)

    return lagna_arcsec, longs, ayan


def compute_vimshottari(
    birth_utc: dt.datetime, moon_arcsec: int, target_utc: dt.datetime
) -> Dict[str, object]:
    """Compute active Vimshottari Mahadasha and Antardasha at target_utc."""
    nak_arcsec = 48000  # 13°20'
    nak_idx = (moon_arcsec // nak_arcsec) % 27
    frac_elapsed = (moon_arcsec % nak_arcsec) / nak_arcsec
    start_idx = nak_idx % 9

    elapsed_days = (target_utc - birth_utc).total_seconds() / 86400.0
    elapsed_years = elapsed_days / DAYS_PER_YEAR
    if elapsed_years < 0:
        raise ValueError("Target date precedes birth date")

    # Walk forward from birth Mahadasha balance
    first_lord, first_yrs = VIM_ORDER[start_idx]
    first_elapsed = first_yrs * frac_elapsed
    # Represent timeline as (lord_idx, start_age, full_years)
    cursor_age = -first_elapsed
    idx = start_idx
    while True:
        md_lord, md_yrs = VIM_ORDER[idx % 9]
        md_start = cursor_age
        md_end = md_start + md_yrs
        if elapsed_years < md_end:
            # Find Antardasha inside this Mahadasha
            ad_cursor = md_start
            for k in range(9):
                ad_lord, ad_base_yrs = VIM_ORDER[(idx + k) % 9]
                ad_dur = md_yrs * ad_base_yrs / 120.0
                ad_end = ad_cursor + ad_dur
                if elapsed_years < ad_end:
                    return {
                        "mahadasha": md_lord,
                        "antardasha": ad_lord,
                        "birthNakshatraIndex": nak_idx,
                        "ageYears": round(elapsed_years, 3),
                        "mdEndAgeYears": round(md_end, 3),
                        "adEndAgeYears": round(ad_end, 3),
                    }
                ad_cursor = ad_end
        cursor_age = md_end
        idx += 1


def build_chart_json(
    chart_id: str,
    ts,
    eph,
    birth_utc: dt.datetime,
    lat: float,
    lon: float,
    ayanamsa_name: str = "lahiri",
    node_aspects: bool = False,
    transit_rule: str = "eitherSlowPlanet",
) -> Tuple[Dict[str, object], int, float]:
    lagna_as, longs, ayan = compute_sidereal_positions(ts, eph, birth_utc, lat, lon, ayanamsa_name)
    chart = {
        "chartId": chart_id,
        "config": {
            "school": "parashari",
            "bphsEdition": "santhanam1984",
            "ayanamsa": ayanamsa_name,
            "karakaScheme": "sthira",
            "drishtiModel": "grahaDrishti",
            "nodeType": "mean",
            "nodeAspects": node_aspects,
            "transitRule": transit_rule,
        },
        "lagna": arcsec_to_dms(lagna_as),
        "longitudes": {k: arcsec_to_dms(v) for k, v in longs.items()},
        "_meta": {
            "birthUtc": birth_utc.isoformat(),
            "lat": lat,
            "lon": lon,
            "ephemeris": DEFAULT_EPHEMERIS,
            "ayanamsaDeg": round(ayan, 6),
            "dashaYearDays": DAYS_PER_YEAR,
        },
    }
    return chart, longs["moon"], ayan


def build_bundle_json(
    ts,
    eph,
    birth_utc: dt.datetime,
    moon_arcsec: int,
    target_utc: dt.datetime,
    ayanamsa_name: str,
    query_id: str,
    query_label: str,
    primary_houses: List[int],
    karakas: List[str],
    effort: str = "moderate",
    conscious: bool = False,
    focal_house: int | None = None,
    use_dasha_input: bool = True,
    dasha_basis: str = "gregorian",
) -> Dict[str, object]:
    elapsed_sec = int(round((target_utc - birth_utc).total_seconds()))
    if elapsed_sec < 0:
        raise ValueError("Target date precedes birth date")
    _, t_longs, _ = compute_sidereal_positions(ts, eph, target_utc, 0.0, 0.0, ayanamsa_name)
    transits = {
        "saturn": SIGNS[(t_longs["saturn"] // 108000) % 12],
        "jupiter": SIGNS[(t_longs["jupiter"] // 108000) % 12],
        "rahu": SIGNS[(t_longs["rahu"] // 108000) % 12],
        "ketu": SIGNS[(t_longs["ketu"] // 108000) % 12],
    }
    query_obj: Dict[str, object] = {
        "id": query_id,
        "label": query_label,
        "primaryHouses": primary_houses,
        "karakas": karakas,
        "purushartha": {
            "effort": effort,
            "consciousAlignment": conscious,
        },
    }
    if focal_house is not None:
        query_obj["focalHouse"] = focal_house
    bundle: Dict[str, object] = {
        "transits": transits,
        "query": query_obj,
        "_meta": {
            "targetUtc": target_utc.isoformat(),
            "elapsedSeconds": elapsed_sec,
        },
    }
    if use_dasha_input:
        bundle["dashaInput"] = {
            "elapsedSeconds": elapsed_sec,
            "basis": dasha_basis,
        }
    else:
        dasha = compute_vimshottari(birth_utc, moon_arcsec, target_utc)
        bundle["dasha"] = {
            "mahadasha": dasha["mahadasha"],
            "antardasha": dasha["antardasha"],
        }
        bundle["_meta"].update(dasha)
    return bundle


def main() -> None:
    parser = argparse.ArgumentParser(description="MIT/JPL Skyfield ephemeris adapter for lightctl")
    parser.add_argument("--date", required=True, help="Birth date YYYY-MM-DD")
    parser.add_argument("--time", required=True, help="Birth local time HH:MM[:SS]")
    parser.add_argument("--tz", type=float, default=5.5, help="UTC offset in hours (default 5.5 IST)")
    parser.add_argument("--lat", type=float, required=True, help="Latitude degrees (+N)")
    parser.add_argument("--lon", type=float, required=True, help="Longitude degrees (+E)")
    parser.add_argument("--ayanamsa", default="lahiri", choices=["lahiri", "kp", "raman", "faganBradley"])
    parser.add_argument("--transit-rule", default="eitherSlowPlanet", choices=["eitherSlowPlanet", "doubleTransit"])
    parser.add_argument("--node-aspects", action="store_true", default=False, help="Enable disputed Rahu/Ketu 5/7/9 aspects")
    parser.add_argument("--chart-id", default="generated_chart")
    parser.add_argument("--out-chart", required=True, help="Output chart.json path")
    parser.add_argument("--target-date", help="Optional target date YYYY-MM-DD for query bundle")
    parser.add_argument("--out-bundle", help="Optional output query_bundle.json path")
    parser.add_argument("--query-id", default="general_query")
    parser.add_argument("--query-label", default="General inquiry")
    parser.add_argument("--houses", default="10,11", help="Comma-separated 1-based houses")
    parser.add_argument("--focal-house", type=int, default=None, help="Optional 1-based focal house for sharp timing")
    parser.add_argument("--karakas", default="jupiter,saturn", help="Comma-separated karakas")
    parser.add_argument("--effort", default="moderate", choices=["low", "moderate", "high"])
    parser.add_argument("--conscious", action="store_true", default=False)
    parser.add_argument("--dasha-basis", default="gregorian", choices=["gregorian", "julian", "sidereal", "savana", "savana360"])
    args = parser.parse_args()

    ts, eph = load_ephemeris()
    birth_utc = parse_iso_utc(args.date, args.time, args.tz)
    chart, moon_as, ayan = build_chart_json(
        args.chart_id, ts, eph, birth_utc, args.lat, args.lon, args.ayanamsa, args.node_aspects, args.transit_rule
    )
    pathlib.Path(args.out_chart).write_text(json.dumps(chart, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote {args.out_chart} (Lagna={chart['lagna']['sign']}, ayanamsa={ayan:.4f}°)")

    if args.target_date and args.out_bundle:
        target_utc = parse_iso_utc(args.target_date, "12:00:00", args.tz)
        if args.focal_house is not None and not (1 <= args.focal_house <= 12):
            raise SystemExit(f"--focal-house {args.focal_house} out of range [1, 12]")
        houses = [int(h.strip()) for h in args.houses.split(",") if h.strip()]
        if not houses:
            raise SystemExit("--houses must specify at least one house in [1, 12]")
        for h in houses:
            if not (1 <= h <= 12):
                raise SystemExit(f"--houses entry {h} out of range [1, 12]")
        karakas = [k.strip().lower() for k in args.karakas.split(",") if k.strip()]
        bundle = build_bundle_json(
            ts, eph, birth_utc, moon_as, target_utc, args.ayanamsa,
            args.query_id, args.query_label, houses, karakas, args.effort, args.conscious, args.focal_house,
            dasha_basis=args.dasha_basis,
        )
        pathlib.Path(args.out_bundle).write_text(json.dumps(bundle, indent=2) + "\n", encoding="utf-8")
        if "dashaInput" in bundle:
            di = bundle["dashaInput"]
            print(f"Wrote {args.out_bundle} (dashaInput: elapsedSeconds={di['elapsedSeconds']}, basis={di['basis']})")
        else:
            print(f"Wrote {args.out_bundle} (Dasha={bundle['dasha']['mahadasha']}/{bundle['dasha']['antardasha']})")


if __name__ == "__main__":
    main()
