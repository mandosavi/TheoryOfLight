#!/usr/bin/env python3
"""
Differential parity & exact Fraction-oracle test suite for `lightctl dasha`
(exact float-free Vimshottari MD / AD / PD in Lean).
Checks:
1. Exact MD/AD parity vs. `adapters/ephemeris_to_json.py` across 60 cases (incl. >120yr wrap).
2. Independent exact `fractions.Fraction` oracle verifying `pratyantardasha`,
   `pdEndAgeYears`, `pdEndElapsedSeconds`, `birthBalanceYears`, `birthNakshatra` (1..27),
   `birthPada` (1..4), all 4 `DashaYearBasis` values, AND exact transition seconds (`t-1` vs `t`).
3. Strict CLI flag parsing & negative edge cases (`1_000`, flag swallowing, case-insensitive `savana`).
"""

from __future__ import annotations

import datetime as dt
from fractions import Fraction
import json
import pathlib
import subprocess
import sys
import tempfile

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
LIGHTCTL = str(REPO_ROOT / ".lake" / "build" / "bin" / "lightctl")
RAMAN_CHART = str(REPO_ROOT / "examples" / "chart_bv_raman.json")
SIGNS = [
    "aries", "taurus", "gemini", "cancer", "leo", "virgo",
    "libra", "scorpio", "sagittarius", "capricorn", "aquarius", "pisces",
]
BASES = {
    "gregorian": Fraction(146097, 400),
    "julian":    Fraction(1461, 4),
    "sidereal":  Fraction(365256363, 1000000),
    "savana360": Fraction(360, 1),
}

sys.path.insert(0, str(REPO_ROOT / "adapters"))
import ephemeris_to_json as eph_mod  # noqa: E402


def arcsec_to_dms(total: int) -> dict:
    sign_idx = (total // 108000) % 12
    rem = total % 108000
    deg = rem // 3600
    rem %= 3600
    return {"sign": SIGNS[sign_idx], "deg": deg, "min": rem // 60, "sec": rem % 60}


def exact_vimshottari_oracle(moon_as: int, elapsed_sec: int, days_per_year: Fraction) -> dict:
    order = eph_mod.VIM_ORDER
    nak_idx = (moon_as // 48000) % 27
    pada_idx = (moon_as // 12000) % 4
    start_idx = nak_idx % 9
    elapsed_in_nak = moon_as % 48000
    first_yrs = order[start_idx][1]
    balance_yrs = Fraction(first_yrs * (48000 - elapsed_in_nak), 48000)

    first_elapsed = Fraction(first_yrs * elapsed_in_nak, 48000)
    elapsed_yrs = Fraction(elapsed_sec, 86400) / days_per_year
    total = elapsed_yrs + first_elapsed
    cycle_num = int(total // 120)
    pos = total - cycle_num * 120

    # MD
    cur = Fraction(0)
    for k in range(9):
        md_idx = (start_idx + k) % 9
        md_lord, md_yrs = order[md_idx]
        if pos < cur + md_yrs:
            md_start, md_w = cur, Fraction(md_yrs)
            break
        cur += md_yrs

    # AD
    cur = Fraction(0)
    ad_pos = pos - md_start
    for k in range(9):
        ad_idx = (md_idx + k) % 9
        ad_lord, ad_base = order[ad_idx]
        ad_w = md_w * Fraction(ad_base, 120)
        if ad_pos < cur + ad_w:
            ad_start = cur
            break
        cur += ad_w

    # PD
    cur = Fraction(0)
    pd_pos = ad_pos - ad_start
    for k in range(9):
        pd_idx = (ad_idx + k) % 9
        pd_lord, pd_base = order[pd_idx]
        pd_w = ad_w * Fraction(pd_base, 120)
        if pd_pos < cur + pd_w:
            pd_start = cur
            break
        cur += pd_w

    md_end_age = cycle_num * 120 + md_start + md_w - first_elapsed
    ad_end_age = cycle_num * 120 + md_start + ad_start + ad_w - first_elapsed
    pd_end_age = cycle_num * 120 + md_start + ad_start + pd_start + pd_w - first_elapsed
    return {
        "birthNakshatra": nak_idx + 1,
        "birthPada": pada_idx + 1,
        "birthLord": order[start_idx][0],
        "birthBalanceYears": balance_yrs,
        "mahadasha": md_lord,
        "antardasha": ad_lord,
        "pratyantardasha": pd_lord,
        "mdEndAgeYears": md_end_age,
        "adEndAgeYears": ad_end_age,
        "pdEndAgeYears": pd_end_age,
        "mdEndElapsedSeconds": int(md_end_age * days_per_year * 86400),
        "adEndElapsedSeconds": int(ad_end_age * days_per_year * 86400),
        "pdEndElapsedSeconds": int(pd_end_age * days_per_year * 86400),
    }


def rat(obj: dict) -> Fraction:
    return Fraction(obj["num"], obj["den"])


def run_cli(*args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run([LIGHTCTL, *args], text=True, capture_output=True)


def check_against_oracle(label: str, chart_path: str, moon_as: int, elapsed_sec: int, basis: str) -> dict:
    want = exact_vimshottari_oracle(moon_as, elapsed_sec, BASES[basis])
    proc = run_cli("dasha", chart_path, "--elapsed-seconds", str(elapsed_sec), "--basis", basis)
    assert proc.returncode == 0, f"{label}: {proc.stderr}"
    got = json.loads(proc.stdout)
    assert got["birthNakshatra"] == want["birthNakshatra"], (label, got, want)
    assert got["birthPada"] == want["birthPada"], (label, got, want)
    assert got["birthLord"] == want["birthLord"], (label, got, want)
    assert rat(got["birthBalanceYears"]) == want["birthBalanceYears"], (label, got, want)
    assert got["mahadasha"] == want["mahadasha"], (label, got, want)
    assert got["antardasha"] == want["antardasha"], (label, got, want)
    assert got["pratyantardasha"] == want["pratyantardasha"], (label, got, want)
    assert rat(got["mdEndAgeYears"]) == want["mdEndAgeYears"], (label, got, want)
    assert rat(got["adEndAgeYears"]) == want["adEndAgeYears"], (label, got, want)
    assert rat(got["pdEndAgeYears"]) == want["pdEndAgeYears"], (label, got, want)
    assert got["mdEndElapsedSeconds"] == want["mdEndElapsedSeconds"], (label, got, want)
    assert got["adEndElapsedSeconds"] == want["adEndElapsedSeconds"], (label, got, want)
    assert got["pdEndElapsedSeconds"] == want["pdEndElapsedSeconds"], (label, got, want)
    return got


def main() -> None:
    birth = dt.datetime(2000, 1, 1, 0, 0, 0, tzinfo=dt.timezone.utc)
    moon_cases = [
        ("ashwini_0", 0),
        ("krittika_0", 96000),
        ("mid_rohini", 144000 + 24000),
        ("halfway_mrigashira", 204000),
        ("raman_taurus", 108000 + 3600),
        ("revati_last_sec", 1295999),
    ]
    ages_days = [0, 180, 365, 1826, 3652, 7305, 10957, 18262, 29220, 45656]  # includes >120yr wrap

    print("==> 1. Cross-checking lightctl dasha vs Python adapter + exact Fraction oracle (60 cases)")
    base_chart = json.loads(pathlib.Path(RAMAN_CHART).read_text())
    with tempfile.TemporaryDirectory() as td:
        cp = pathlib.Path(td) / "chart.json"
        for label, moon_as in moon_cases:
            c = json.loads(json.dumps(base_chart))
            c["chartId"] = label
            c["longitudes"]["moon"] = arcsec_to_dms(moon_as)
            cp.write_text(json.dumps(c))
            for days in ages_days:
                elapsed_sec = days * 86400
                got = check_against_oracle(f"{label} d={days}", str(cp), moon_as, elapsed_sec, "gregorian")
                py_res = eph_mod.compute_vimshottari(birth, moon_as, birth + dt.timedelta(seconds=elapsed_sec))
                assert got["mahadasha"] == py_res["mahadasha"]
                assert got["antardasha"] == py_res["antardasha"]
                assert got["birthNakshatra"] == py_res["birthNakshatraIndex"] + 1
        print("  OK  60/60 exact MD/AD/PD + balance + pada + >120yr wrap verified")

        print("==> 2. Exact transition-second boundaries (pd/ad/md end sec vs +1)")
        moon_as = 108000 + 3600  # Raman Taurus 1°00' (Krittika Pada 2)
        c = json.loads(json.dumps(base_chart))
        c["longitudes"]["moon"] = arcsec_to_dms(moon_as)
        cp.write_text(json.dumps(c))
        res0 = check_against_oracle("raman_birth", str(cp), moon_as, 0, "gregorian")
        assert res0["birthNakshatra"] == 3 and res0["birthPada"] == 2
        for field in ("pdEndElapsedSeconds", "adEndElapsedSeconds", "mdEndElapsedSeconds"):
            t = res0[field]
            check_against_oracle(f"{field}_at", str(cp), moon_as, t, "gregorian")
            check_against_oracle(f"{field}_plus1", str(cp), moon_as, t + 1, "gregorian")
            if t > 0:
                check_against_oracle(f"{field}_minus1", str(cp), moon_as, t - 1, "gregorian")
        print("  OK  Raman Krittika Pada 2 + exact transition seconds (t-1, t, t+1) verified")

    print("==> 3. All 4 DashaYearBasis values validated against exact Fraction oracle")
    outs = {}
    for basis in BASES:
        outs[basis] = check_against_oracle(f"basis={basis}", RAMAN_CHART, 108000 + 3600, 365 * 86400 * 30, basis)
    assert outs["gregorian"]["mdEndElapsedSeconds"] != outs["savana360"]["mdEndElapsedSeconds"]
    assert outs["gregorian"]["mdEndElapsedSeconds"] != outs["julian"]["mdEndElapsedSeconds"]
    assert outs["gregorian"]["mdEndElapsedSeconds"] != outs["sidereal"]["mdEndElapsedSeconds"]
    print("  OK  all 4 year bases match exact oracle and produce distinct end seconds")

    print("==> 4. CLI parsing, aliases, ordering & negative cases")
    p_sav = run_cli("dasha", "--basis", "SAVANA", "--elapsed-seconds", "0", RAMAN_CHART)
    assert p_sav.returncode == 0 and json.loads(p_sav.stdout)["basis"] == "savana_360"
    print("  OK  flags before positionals & case-insensitive 'SAVANA' alias accepted")

    for label, args, err_substr in [
        ("missing --elapsed-seconds", ("dasha", RAMAN_CHART), "expects"),
        ("negative --elapsed-seconds", ("dasha", RAMAN_CHART, "--elapsed-seconds=-5"), "base-10"),
        ("underscore 1_000 rejected", ("dasha", RAMAN_CHART, "--elapsed-seconds", "1_000"), "base-10"),
        ("plus sign +10 rejected", ("dasha", RAMAN_CHART, "--elapsed-seconds", "+10"), "base-10"),
        ("non-integer 12.5", ("dasha", RAMAN_CHART, "--elapsed-seconds", "12.5"), "base-10"),
        ("flag swallowing next flag", ("dasha", RAMAN_CHART, "--elapsed-seconds", "--basis", "gregorian"), "missing argument"),
        ("duplicate --basis", ("dasha", RAMAN_CHART, "--elapsed-seconds", "0", "--basis", "julian", "--basis", "savana"), "more than once"),
        ("unknown --basis", ("dasha", RAMAN_CHART, "--elapsed-seconds", "0", "--basis", "bogus"), "unknown dasha year basis"),
        ("wrong flag --lineage", ("dasha", RAMAN_CHART, "--elapsed-seconds", "0", "--lineage", "kn_rao"), "not valid"),
    ]:
        p = run_cli(*args)
        assert p.returncode != 0, f"Expected failure for {label}"
        assert err_substr in p.stderr.lower(), f"{label}: missing {err_substr!r} in {p.stderr!r}"
        print(f"  OK  [rejects] {label}")

    print("==> 5. Optional dashaInput & usePratyantardasha inside eval / diff")
    with tempfile.TemporaryDirectory() as td:
        tdir = pathlib.Path(td)
        base_chart = json.loads(pathlib.Path(RAMAN_CHART).read_text())
        # Raman Moon = Taurus 1°00' (111600") -> walk forward to sun/moon/mercury (or any MD/AD in {sun,moon} with PD='mercury')
        # For H9 (Libra, lord Venus in Leo) with karaka=["mercury"]: neither Sun (Cn) nor Moon (Ta) connects to Libra!
        t_scan = 0
        found = None
        found_oracle = None
        for _ in range(100):
            o = exact_vimshottari_oracle(108000 + 3600, t_scan, BASES["gregorian"])
            if o["mahadasha"] in ("sun", "moon") and o["antardasha"] in ("sun", "moon") and o["pratyantardasha"] == "mercury":
                found = t_scan
                found_oracle = o
                break
            t_scan = o["pdEndElapsedSeconds"] + 1
        assert found is not None and found_oracle is not None, "Expected sun/moon MD/AD with PD=mercury"
        md_name, ad_name = found_oracle["mahadasha"], found_oracle["antardasha"]

        def make_bundle(**dasha_fields):
            return {
                **dasha_fields,
                "transits": {"saturn": "leo", "jupiter": "taurus", "rahu": "pisces", "ketu": "virgo"},
                "query": {
                    "id": "pd_test",
                    "label": "PD test",
                    "primaryHouses": [9],
                    "karakas": ["mercury"],
                    "purushartha": {"effort": "moderate", "consciousAlignment": False},
                },
            }

        # 5a. usePratyantardasha=false (default) with dashaInput: MD/AD only (sun/sun doesn't connect!)
        b_pd_off = tdir / "b_pd_off.json"
        b_pd_off.write_text(json.dumps(make_bundle(dashaInput={"elapsedSeconds": found, "basis": "gregorian"})))
        r_off = json.loads(run_cli("eval", RAMAN_CHART, str(b_pd_off), "--lineage", "bphs_strict").stdout)
        rules_off = [s["ruleId"] for s in r_off["trace"]]
        assert "L3_VIMSHOTTARI_DERIVED" in rules_off and "L3_DASHA_YEAR_BASIS" in rules_off
        assert "META_UNIMPLEMENTED_PRATYANTARDASHA" in rules_off
        assert r_off["timing"]["dashaActive"] is False, r_off["timing"]
        print("  OK  dashaInput with usePratyantardasha=false keeps MD/AD behavior & discloses PD")

        # 5b. usePratyantardasha=true with dashaInput: PD=mercury FLIPS dashaActive -> True!
        c_pd = json.loads(json.dumps(base_chart))
        c_pd["config"]["usePratyantardasha"] = True
        fc_pd = tdir / "c_pd.json"
        fc_pd.write_text(json.dumps(c_pd))
        r_on = json.loads(run_cli("eval", str(fc_pd), str(b_pd_off), "--lineage", "bphs_strict").stdout)
        rules_on = [s["ruleId"] for s in r_on["trace"]]
        assert "L3_VIMSHOTTARI_DERIVED" in rules_on
        assert "META_UNIMPLEMENTED_PRATYANTARDASHA" not in rules_on
        assert r_on["effectiveConfig"]["usePratyantardasha"] is True
        assert r_on["timing"]["dashaActive"] is True
        assert r_on["timing"]["activeDashaDrivers"] == ["mercury"], r_on["timing"]
        print(f"  OK  dashaInput with usePratyantardasha=true activates PD driver ({md_name}/{ad_name}/mercury)")

        # 5c. dashaInput with omitted basis defaults to gregorian & discloses "(basis defaulted)"
        b_def = tdir / "b_def.json"
        b_def.write_text(json.dumps(make_bundle(dashaInput={"elapsedSeconds": found})))
        r_def = json.loads(run_cli("eval", RAMAN_CHART, str(b_def)).stdout)
        assert any("basis defaulted" in s["summary"] for s in r_def["trace"]), r_def["trace"]
        print("  OK  omitted dashaInput.basis defaults to gregorian and discloses it")

        # 5d. diff with dashaInput propagates L3_VIMSHOTTARI_DERIVED to all entries
        rep_d = json.loads(run_cli("diff", RAMAN_CHART, str(b_pd_off), "--lineages", "bphs_strict,kn_rao").stdout)
        for ent in rep_d["entries"]:
            assert any(s["ruleId"] == "L3_VIMSHOTTARI_DERIVED" for s in ent["trace"])
        print("  OK  diff with dashaInput propagates derived trace to every lineage entry")

        # 5e. usePratyantardasha=true with explicit dasha omitting PD emits L3_PD_REQUESTED_BUT_MISSING
        b_nopd = tdir / "b_nopd.json"
        b_nopd.write_text(json.dumps(make_bundle(dasha={"mahadasha": "sun", "antardasha": "sun"})))
        r_nopd = json.loads(run_cli("eval", str(fc_pd), str(b_nopd), "--lineage", "bphs_strict").stdout)
        assert any(s["ruleId"] == "L3_PD_REQUESTED_BUT_MISSING" for s in r_nopd["trace"])
        print("  OK  usePratyantardasha=true without PD emits L3_PD_REQUESTED_BUT_MISSING")

        # 5f. Strict XOR rejections: both dasha+dashaInput, neither, bad basis, negative elapsedSeconds
        for label, payload, err in [
            ("both dasha & dashaInput", make_bundle(dasha={"mahadasha": "sun", "antardasha": "sun"}, dashaInput={"elapsedSeconds": 0}), "not both"),
            ("neither dasha nor dashaInput", make_bundle(), "missing required"),
            ("bad dashaInput.basis", make_bundle(dashaInput={"elapsedSeconds": 0, "basis": "nope"}), "unknown dasha year basis"),
            ("negative dashaInput.elapsedSeconds", make_bundle(dashaInput={"elapsedSeconds": -1}), "non-negative integer"),
        ]:
            fp = tdir / "bad.json"
            fp.write_text(json.dumps(payload))
            p = run_cli("eval", RAMAN_CHART, str(fp))
            assert p.returncode != 0 and err in p.stderr.lower(), f"{label}: {p.stderr!r}"
            print(f"  OK  [rejects] {label}")

    print("\n==> ALL VIMSHOTTARI DIFFERENTIAL TESTS PASSED")


if __name__ == "__main__":
    main()
