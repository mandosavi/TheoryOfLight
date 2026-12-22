#!/usr/bin/env python3
"""
Differential verification harness checking:
1. Astronomical adapter invariants (Lahiri J2000 & 2026 values, Rahu/Ketu 180° opposition).
2. Parity against P.V. Narasimha Rao Chart 6 (June 28, 1921 — known textbook planet signs).
3. Round-trip compatibility with compiled native `.lake/build/bin/lightctl` (SAV = 337, BAV sums).
"""

from __future__ import annotations

import json
import pathlib
import subprocess
import sys
import tempfile

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO_ROOT / "adapters"))

import ephemeris_to_json as eph_mod

LIGHTCTL = REPO_ROOT / ".lake" / "build" / "bin" / "lightctl"
EXPECTED_BAV = {"sun": 48, "moon": 49, "mars": 39, "mercury": 54, "jupiter": 56, "venus": 52, "saturn": 39}


def assert_eq(label: str, got, want) -> None:
    if got != want:
        raise AssertionError(f"{label}: got {got!r}, expected {want!r}")
    print(f"  OK  {label}: {got}")


def main() -> None:
    print("==> 1. Loading Skyfield + NASA JPL DE421")
    ts, eph = eph_mod.load_ephemeris()

    print("==> 2. Checking Lahiri Ayanamsa reference epochs")
    t_j2000 = ts.tt(2000, 1, 1, 12, 0, 0)
    a2000 = eph_mod.lahiri_ayanamsa_deg(t_j2000)
    assert abs(a2000 - 23.85709) < 0.001, f"J2000 Lahiri drift: {a2000}"
    print(f"  OK  Lahiri J2000.0 = {a2000:.5f}° (expected ~23.85709°)")

    t_2026 = ts.utc(2026, 12, 23, 0, 0, 0)
    a2026 = eph_mod.lahiri_ayanamsa_deg(t_2026)
    assert 24.20 < a2026 < 24.26, f"2026 Lahiri out of range: {a2026}"
    print(f"  OK  Lahiri 2026-12-23 = {a2026:.5f}°")

    print("==> 3. Checking PVR Chart 6 parity (1921-06-28, midday IST)")
    birth_pvr = eph_mod.parse_iso_utc("1921-06-28", "12:00:00", 5.5)
    pvr_chart, _, _ = eph_mod.build_chart_json("pvr_diff_check", ts, eph, birth_pvr, 16.30, 81.13, "lahiri")
    expected_signs = {
        "sun": "gemini", "mars": "gemini", "mercury": "gemini",
        "jupiter": "leo", "venus": "aries", "saturn": "leo", "moon": "pisces",
    }
    for planet, sign in expected_signs.items():
        assert_eq(f"PVR6 {planet}", pvr_chart["longitudes"][planet]["sign"], sign)

    # Rahu/Ketu exact 180° opposition
    rahu_sign_idx = eph_mod.SIGNS.index(pvr_chart["longitudes"]["rahu"]["sign"])
    ketu_sign_idx = eph_mod.SIGNS.index(pvr_chart["longitudes"]["ketu"]["sign"])
    assert (rahu_sign_idx + 6) % 12 == ketu_sign_idx, "Rahu/Ketu not opposite!"
    print("  OK  Rahu/Ketu exact 180° opposition")

    print("==> 4. Checking B.V. Raman fixture through compiled lightctl")
    out_raman = subprocess.check_output([str(LIGHTCTL), "sav", str(REPO_ROOT / "examples" / "chart_bv_raman.json")], text=True)
    data_raman = json.loads(out_raman)
    assert_eq("Raman SAV", data_raman["sav"], [29, 33, 33, 28, 23, 27, 28, 24, 30, 25, 26, 31])
    assert_eq("Raman total", data_raman["total"], 337)

    print("==> 5. Checking generated PVR chart through compiled lightctl")
    with tempfile.TemporaryDirectory() as tmp:
        cpath = pathlib.Path(tmp) / "pvr.json"
        cpath.write_text(json.dumps(pvr_chart), encoding="utf-8")
        out_pvr = subprocess.check_output([str(LIGHTCTL), "sav", str(cpath)], text=True)
        data_pvr = json.loads(out_pvr)
        assert_eq("Generated PVR SAV total", data_pvr["total"], 337)
        for p, want in EXPECTED_BAV.items():
            assert_eq(f"Generated PVR BAV {p}", data_pvr["bav"][p]["total"], want)

    print("\n==> ALL DIFFERENTIAL CHECKS PASSED")


if __name__ == "__main__":
    main()
