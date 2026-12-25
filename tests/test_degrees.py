#!/usr/bin/env python3
"""
End-to-end verification suite for Step 2 degree-dependent rules (`lightctl details`):
- D-9 Navamsha (BPHS Ch. 6 v. 12: movable/fixed/dual == continuous pada mod 12)
- D-10 Dashamsha (BPHS Ch. 6 vv. 13-14: odd from self, even from 9th)
- Vargottama detection
- Deep exaltation / debilitation distances (BPHS Ch. 3 vv. 49-50, ALL 7 visible planets + 180° opposite)
- Combustion orbs (Surya Siddhanta Ch. 9: all 6 orbs + 0°/360° wraparound + Sun never combust)
- Chara Karakas: chara7 (7 roles), chara8 (8 roles, Rahu reversal 0°00'00"/0°00'01"/29°59'59"),
  sthira (undefined), exact ties (stable order, 2-way, 3-way, multi-group, Rahu tie -> conflict)
- Exact PVR Chart 6 assertions (AK..DK + Mars/Mercury combustion)
- Strict CLI flag handling & negative cases (incl. validation before file I/O)
"""

from __future__ import annotations

import json
import pathlib
import subprocess
import tempfile

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
LIGHTCTL = str(REPO_ROOT / ".lake" / "build" / "bin" / "lightctl")
RAMAN_CHART = str(REPO_ROOT / "examples" / "chart_bv_raman.json")
PVR_CHART = str(REPO_ROOT / "examples" / "chart_pvr_chart6.json")


def run_cli(*args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run([LIGHTCTL, *args], text=True, capture_output=True)


def dms(sign: str, deg: int, m: int = 0, s: int = 0) -> dict:
    return {"sign": sign, "deg": deg, "min": m, "sec": s}


def main() -> None:
    print("==> 1. B.V. Raman chart details (sthira default, D-9, D-10, stable tie order, citations)")
    p = run_cli("details", RAMAN_CHART)
    assert p.returncode == 0, p.stderr
    r = json.loads(p.stdout)
    assert r["karakaScheme"] == "sthira"
    assert r["ayanamsa"] == "raman"
    assert r["nodeType"] == "mean"
    assert "false-positive" in r["combustionNote"].lower()
    assert "kalabhaga" in r["combustionNote"].lower()
    assert r["charaKarakas"]["status"] == "undefined"
    assert r["planets"]["moon"]["nakshatra"] == 3 and r["planets"]["moon"]["pada"] == 2
    assert r["planets"]["moon"]["d9"] == "capricorn", r["planets"]["moon"]
    assert r["planets"]["rahu"]["distFromDeepExaltArcsec"] is None
    assert r["planets"]["rahu"]["isCombustDirect"] is None
    assert r["planets"]["sun"]["isCombustDirect"] is False
    assert len(r["citations"]) == 5
    assert any(c["text"] == "SuryaSiddhanta" and c["chapter"] == 10 and c["verse"] == "2" for c in r["citations"])

    r7 = json.loads(run_cli("details", RAMAN_CHART, "--karaka", "chara7").stdout)
    assert r7["charaKarakas"]["status"] == "conflict"
    assert r7["charaKarakas"]["candidates"] == ["sun", "moon", "mars", "mercury", "jupiter", "venus", "saturn"], r7["charaKarakas"]
    assert len(r7["citations"]) == 6
    print("  OK  Raman Moon=Krittika Pada 2, D9=Capricorn, sthira=undefined, ayanamsa/nodeType/notes, Ch.10 v.2 citation verified")

    with tempfile.TemporaryDirectory() as td:
        tdir = pathlib.Path(td)
        base = json.loads(pathlib.Path(RAMAN_CHART).read_text())

        print("==> 2. Deep exaltation (all 7 planets), deep debilitation (648000\"), D-10, Vargottama")
        c = json.loads(json.dumps(base))
        c["chartId"] = "degree_edge"
        c["lagna"] = dms("aries", 0, 0, 0)  # Vargottama Aries 0°
        c["longitudes"] = {
            "sun":     dms("aries", 10, 0, 0),    # deep exaltation (dist 0)
            "moon":    dms("taurus", 3, 0, 0),    # deep exaltation (dist 0)
            "mars":    dms("capricorn", 28, 0, 0),
            "mercury": dms("virgo", 15, 0, 0),
            "jupiter": dms("cancer", 5, 0, 0),
            "venus":   dms("pisces", 27, 0, 0),
            "saturn":  dms("libra", 20, 0, 0),
            "rahu":    dms("scorpio", 0, 0, 1),   # reversed = 29°59'59" (107999") -> AK in chara8!
            "ketu":    dms("taurus", 0, 0, 1),
        }
        cp = tdir / "edge.json"
        cp.write_text(json.dumps(c))
        d = json.loads(run_cli("details", str(cp), "--karaka", "CHARA8").stdout)
        assert d["lagna"]["vargottama"] is True and d["lagna"]["d9"] == "aries"
        for p_name in ("sun", "moon", "mars", "mercury", "jupiter", "venus", "saturn"):
            assert d["planets"][p_name]["distFromDeepExaltArcsec"] == 0, (p_name, d["planets"][p_name])
        roles8 = d["charaKarakas"]["value"]
        assert [(x["role"], x["graha"]) for x in roles8] == [
            ("AK", "rahu"), ("AmK", "mars"), ("BK", "venus"), ("MK", "saturn"),
            ("PiK", "mercury"), ("PK", "sun"), ("GK", "jupiter"), ("DK", "moon"),
        ], roles8

        # chara7 excludes Rahu -> Mars (28° Cp) becomes AK, length 7, no PiK!
        d7 = json.loads(run_cli("details", "--karaka=chara7", str(cp)).stdout)
        roles7 = d7["charaKarakas"]["value"]
        assert len(roles7) == 7 and roles7[0]["graha"] == "mars" and all(x["role"] != "PiK" for x in roles7)

        # Deep debilitation (exact 180° = 648000"), exaltation wraparound, & D-10 odd/even boundaries
        cd = json.loads(json.dumps(c))
        cd["longitudes"]["sun"]     = dms("libra", 10, 0, 0)      # exact 180° opposite 10° Ar = 648000"
        cd["longitudes"]["moon"]    = dms("pisces", 25, 0, 0)     # 38° = 136800" from 3° Ta across 0°/360°
        cd["longitudes"]["jupiter"] = dms("taurus", 17, 0, 0)     # even sign D-10 = Gemini
        cd["longitudes"]["mars"]    = dms("aries", 2, 59, 59)     # odd sign slice 0 end = Aries
        cd["longitudes"]["mercury"] = dms("aries", 3, 0, 0)       # odd sign slice 1 start = Taurus
        cd["longitudes"]["venus"]   = dms("aries", 29, 59, 59)    # odd sign slice 9 end = Capricorn
        cd["longitudes"]["saturn"]  = dms("cancer", 3, 0, 0)      # even sign wraparound (9th=Pisces, +1=Aries)
        cpd = tdir / "deb.json"
        cpd.write_text(json.dumps(cd))
        dd = json.loads(run_cli("details", str(cpd)).stdout)
        assert dd["planets"]["sun"]["distFromDeepExaltArcsec"] == 648000
        assert dd["planets"]["moon"]["distFromDeepExaltArcsec"] == 136800
        assert dd["planets"]["jupiter"]["d10"] == "gemini"
        assert dd["planets"]["mars"]["d10"] == "aries"
        assert dd["planets"]["mercury"]["d10"] == "taurus"
        assert dd["planets"]["venus"]["d10"] == "capricorn"
        assert dd["planets"]["saturn"]["d10"] == "aries"
        # Also verify Sun exaltation wraparound across 0°/360° (25° Pisces -> 15° = 54000" from 10° Aries)
        cw = json.loads(json.dumps(c))
        cw["longitudes"]["sun"] = dms("pisces", 25, 0, 0)
        cpw = tdir / "exalt_wrap.json"
        cpw.write_text(json.dumps(cw))
        dw = json.loads(run_cli("details", str(cpw)).stdout)
        assert dw["planets"]["sun"]["distFromDeepExaltArcsec"] == 54000
        print("  OK  All 7 exaltations=0, Sun debil=648000\", 0°/360° wraparound, Vargottama, D-10 odd/even boundaries verified")

        print("==> 3. Combustion orbs (all 6 planets tested on BOTH sides: orb=true, orb+1\"=false)")
        cc_in = json.loads(json.dumps(c))
        cc_in["longitudes"]["sun"]     = dms("aries", 2, 0, 0)
        cc_in["longitudes"]["moon"]    = dms("aries", 14, 0, 0)    # 12°00'00" -> combust
        cc_in["longitudes"]["mars"]    = dms("aries", 19, 0, 0)    # 17°00'00" -> combust
        cc_in["longitudes"]["mercury"] = dms("pisces", 18, 0, 0)   # 14°00'00" across 0°/360° -> combust
        cc_in["longitudes"]["jupiter"] = dms("aries", 13, 0, 0)    # 11°00'00" -> combust
        cc_in["longitudes"]["venus"]   = dms("pisces", 22, 0, 0)   # 10°00'00" across 0°/360° -> combust
        cc_in["longitudes"]["saturn"]  = dms("aries", 17, 0, 0)    # 15°00'00" -> combust
        cpc_in = tdir / "comb_in.json"
        cpc_in.write_text(json.dumps(cc_in))
        dc_in = json.loads(run_cli("details", str(cpc_in)).stdout)
        assert dc_in["planets"]["sun"]["isCombustDirect"] is False
        for pn in ("moon", "mars", "mercury", "jupiter", "venus", "saturn"):
            assert dc_in["planets"][pn]["isCombustDirect"] is True, (pn, dc_in["planets"][pn])

        cc_out = json.loads(json.dumps(cc_in))
        cc_out["longitudes"]["moon"]    = dms("aries", 14, 0, 1)   # 12°00'01" -> NOT combust
        cc_out["longitudes"]["mars"]    = dms("aries", 19, 0, 1)   # 17°00'01" -> NOT combust
        cc_out["longitudes"]["mercury"] = dms("pisces", 17, 59, 59) # 14°00'01" across 0°/360° -> NOT combust
        cc_out["longitudes"]["jupiter"] = dms("aries", 13, 0, 1)   # 11°00'01" -> NOT combust
        cc_out["longitudes"]["venus"]   = dms("pisces", 21, 59, 59) # 10°00'01" across 0°/360° -> NOT combust
        cc_out["longitudes"]["saturn"]  = dms("aries", 17, 0, 1)   # 15°00'01" -> NOT combust
        cpc_out = tdir / "comb_out.json"
        cpc_out.write_text(json.dumps(cc_out))
        dc_out = json.loads(run_cli("details", str(cpc_out)).stdout)
        assert dc_out["planets"]["sun"]["isCombustDirect"] is False
        for pn in ("moon", "mars", "mercury", "jupiter", "venus", "saturn"):
            assert dc_out["planets"][pn]["isCombustDirect"] is False, (pn, dc_out["planets"][pn])
        print("  OK  All 6 combustion orbs verified on BOTH sides (orb=true, orb+1\"=false) incl. Aries/Pisces wraparound")

        print("==> 4. Rahu 0°00'00\" (108000\") / 29°59'59\" (1\"), 3-way tie, & multi-group tie summary")
        cr0 = json.loads(json.dumps(c))
        cr0["longitudes"]["rahu"] = dms("scorpio", 0, 0, 0)  # 108000"
        cpr0 = tdir / "r0.json"
        cpr0.write_text(json.dumps(cr0))
        dr0 = json.loads(run_cli("details", str(cpr0), "--karaka", "chara8").stdout)
        assert dr0["charaKarakas"]["value"][0] == {"role": "AK", "graha": "rahu", "effectiveArcsec": 108000}

        cr29 = json.loads(json.dumps(c))
        cr29["longitudes"]["rahu"] = dms("scorpio", 29, 59, 59)  # 1" -> DK
        cpr29 = tdir / "r29.json"
        cpr29.write_text(json.dumps(cr29))
        dr29 = json.loads(run_cli("details", str(cpr29), "--karaka", "chara8").stdout)
        assert dr29["charaKarakas"]["value"][-1] == {"role": "DK", "graha": "rahu", "effectiveArcsec": 1}

        # Multi-group tie: 3-way tie at 15° (sun, moon, mars) + 2-way tie with Rahu reversed at 10° (venus=10°, rahu=20°->10°)
        cm = json.loads(json.dumps(c))
        cm["longitudes"].update({
            "sun": dms("aries", 15), "moon": dms("taurus", 15), "mars": dms("gemini", 15),
            "mercury": dms("cancer", 20), "jupiter": dms("leo", 12),
            "venus": dms("virgo", 10), "saturn": dms("libra", 5),
            "rahu": dms("scorpio", 20),  # reversed -> 10°, ties Venus!
        })
        cpm = tdir / "multi_tie.json"
        cpm.write_text(json.dumps(cm))
        dm = json.loads(run_cli("details", str(cpm), "--karaka", "chara8").stdout)
        assert dm["charaKarakas"]["status"] == "conflict"
        assert "54000" in dm["charaKarakas"]["summary"] and "36000" in dm["charaKarakas"]["summary"], dm["charaKarakas"]
        assert dm["charaKarakas"]["candidates"] == ["sun", "moon", "mars", "venus", "rahu"], dm["charaKarakas"]
        # Minute/second tie-breaking: same deg & min (15°20'), 1" apart -> strictly ranked (NO conflict!)
        cs = json.loads(json.dumps(c))
        cs["longitudes"].update({
            "sun": dms("aries", 15, 20, 10), "moon": dms("taurus", 15, 20, 9),
            "mars": dms("gemini", 10), "mercury": dms("cancer", 9),
            "jupiter": dms("leo", 8), "venus": dms("virgo", 7), "saturn": dms("libra", 6),
        })
        cps = tdir / "sec_tie.json"
        cps.write_text(json.dumps(cs))
        ds = json.loads(run_cli("details", str(cps), "--karaka", "chara7").stdout)
        assert ds["charaKarakas"]["status"] == "value"
        assert ds["charaKarakas"]["value"][0]["graha"] == "sun"
        assert ds["charaKarakas"]["value"][1]["graha"] == "moon"
        print("  OK  Rahu 0°=108000\", 29°59'59\"=1\", 3-way tie + Rahu tie group + 1\" distinct ranking verified")

        print("==> 5. Exact PVR Chart 6 roles & combustion")
        dpvr7 = json.loads(run_cli("details", PVR_CHART, "--karaka", "chara7").stdout)
        assert [(x["role"], x["graha"]) for x in dpvr7["charaKarakas"]["value"]] == [
            ("AK", "venus"), ("AmK", "saturn"), ("BK", "mercury"),
            ("MK", "jupiter"), ("PK", "mars"), ("GK", "sun"), ("DK", "moon"),
        ], dpvr7["charaKarakas"]
        assert dpvr7["planets"]["mars"]["isCombustDirect"] is True
        assert dpvr7["planets"]["mercury"]["isCombustDirect"] is True
        assert dpvr7["planets"]["moon"]["isCombustDirect"] is False
        dpvr8 = json.loads(run_cli("details", PVR_CHART, "--karaka", "chara8").stdout)
        assert dpvr8["charaKarakas"]["value"][-1] == {"role": "DK", "graha": "rahu", "effectiveArcsec": 3600}
        print("  OK  PVR Chart 6 chara7/chara8 exact roles & Mars/Mercury combustion verified")

    print("==> 6. CLI negative cases & validation order for details")
    for label, args, substr in [
        ("unknown --karaka (before file I/O)", ("details", "/nonexistent.json", "--karaka", "bogus"), "unknown karakascheme"),
        ("empty --karaka=", ("details", RAMAN_CHART, "--karaka="), "unknown karakascheme"),
        ("duplicate --karaka", ("details", RAMAN_CHART, "--karaka", "chara7", "--karaka", "chara8"), "more than once"),
        ("flag swallowing", ("details", RAMAN_CHART, "--karaka", "--lineage"), "missing argument"),
        ("wrong flag --lineage", ("details", RAMAN_CHART, "--lineage", "kn_rao"), "not valid"),
        ("missing positional", ("details",), "expects"),
        ("extra positional", ("details", RAMAN_CHART, PVR_CHART), "expects"),
        ("missing chart", ("details", "/nonexistent.json"), "failed to read"),
    ]:
        proc = run_cli(*args)
        assert proc.returncode != 0 and substr in proc.stderr.lower(), f"{label}: {proc.stderr!r}"
        print(f"  OK  [rejects] {label}")

    print("\n==> ALL STEP 2 DEGREE TESTS PASSED")


if __name__ == "__main__":
    main()
