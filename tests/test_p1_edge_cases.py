#!/usr/bin/env python3
"""
Comprehensive end-to-end edge-case test suite for Priority 1:
- `lightctl lineages` registry shape & ID uniqueness
- `lightctl sav --lineage` across all 4 lineage packs (exact B.V. Raman recension shifts!)
- `lightctl eval --lineage` & `focalHouse` narrowing (present, null, omitted, outside primaryHouses)
- `lightctl diff` across all 4 lineages, pairwise diffs, reflexivity, and divergence detection
- Strict negative/error edge cases (unknown lineage, single lineage diff, bad focalHouse 0/13/float/string,
  empty primaryHouses, missing files, malformed JSON, bad DMS degrees/minutes/seconds)
- Full 2007 Bengaluru chart regression via focalHouse + doubleTransit under `kn_rao`
"""

from __future__ import annotations

import json
import pathlib
import subprocess
import sys
import tempfile

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
LIGHTCTL = str(REPO_ROOT / ".lake" / "build" / "bin" / "lightctl")
RAMAN_CHART = str(REPO_ROOT / "examples" / "chart_bv_raman.json")
FOCAL_QUERY = str(REPO_ROOT / "examples" / "query_business_focal.json")
MERCURY_QUERY = str(REPO_ROOT / "examples" / "query_business_mercury.json")


def run_cli(*args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run([LIGHTCTL, *args], text=True, capture_output=True)


def assert_eq(label: str, got, want) -> None:
    if got != want:
        raise AssertionError(f"{label}:\n  got:  {got!r}\n  want: {want!r}")
    print(f"  OK  {label}")


def assert_fails(label: str, *args: str, contains: str = "") -> None:
    proc = run_cli(*args)
    if proc.returncode == 0:
        raise AssertionError(f"{label}: expected non-zero exit, got 0 (stdout={proc.stdout[:200]})")
    if contains and contains.lower() not in proc.stderr.lower():
        raise AssertionError(f"{label}: stderr missing {contains!r}; got {proc.stderr!r}")
    print(f"  OK  [rejects] {label}")


def main() -> None:
    print("==> 1. Registry: lightctl lineages")
    p = run_cli("lineages")
    assert_eq("lineages exit", p.returncode, 0)
    lineages = json.loads(p.stdout)
    ids = [l["id"] for l in lineages]
    assert_eq("registered ids", ids, ["bphs_strict", "kn_rao", "brihat_jataka", "phaladeepika"])
    assert_eq("unique ids", len(ids), len(set(ids)))
    kn = next(l for l in lineages if l["id"] == "kn_rao")
    assert_eq("kn_rao chara7", kn["defaultKarakaScheme"], "chara7")
    assert_eq("kn_rao doubleTransit", kn["defaultTransitRule"], "doubleTransit")
    assert_eq("kn_rao focalHouse", kn["useFocalHouseForTiming"], True)
    assert_eq("kn_rao nodeAspects=false", kn["defaultNodeAspects"], False)

    print("==> 1b. Citations registry: lightctl citations")
    pc = run_cli("citations")
    assert_eq("citations exit", pc.returncode, 0)
    cit_idx = json.loads(pc.stdout)
    assert_eq("citations count matches total", len(cit_idx["citations"]), cit_idx["total"])
    assert cit_idx["total"] > 10, f"Expected >10 unique citations, got {cit_idx['total']}"
    cit_keys = [json.dumps(c, sort_keys=True) for c in cit_idx["citations"]]
    assert_eq("citations unique", len(cit_keys), len(set(cit_keys)))
    actual_disputed = sum(1 for c in cit_idx["citations"] if c["disputed"])
    assert_eq("disputedCount matches", cit_idx["disputedCount"], actual_disputed)
    assert cit_idx["disputedCount"] >= 1, "Expected at least one disputed citation"
    print(f"  OK  {cit_idx['total']} unique citations ({cit_idx['disputedCount']} disputed)")

    print("==> 2. SAV across all 4 lineages on B.V. Raman chart (exact recension shifts)")
    expected_sav = {
        "brihat_jataka": [29, 33, 33, 28, 23, 27, 28, 24, 30, 25, 26, 31],
        "phaladeepika":  [29, 33, 33, 28, 23, 27, 27, 25, 30, 25, 26, 31],
        "bphs_strict":   [28, 33, 33, 28, 23, 27, 27, 25, 30, 26, 26, 31],
        "kn_rao":        [28, 33, 33, 28, 23, 27, 27, 25, 30, 26, 26, 31],
    }
    for lid, want in expected_sav.items():
        proc = run_cli("sav", RAMAN_CHART, "--lineage", lid)
        assert_eq(f"sav {lid} exit", proc.returncode, 0)
        data = json.loads(proc.stdout)
        assert_eq(f"sav {lid} total", data["total"], 337)
        assert_eq(f"sav {lid} array", data["sav"], want)
        assert_eq(f"sav {lid} lineageId", data["lineageId"], lid)

    print("==> 3. Cross-lineage diff (all 4 packs on B.V. Raman focal H7 query)")
    proc = run_cli("diff", RAMAN_CHART, FOCAL_QUERY)
    assert_eq("diff all exit", proc.returncode, 0)
    rep = json.loads(proc.stdout)
    assert_eq("diff lineage count", len(rep["lineageIds"]), 4)
    assert_eq("diff detects disagreement", rep["allAgree"], False)
    dims = [d["dimension"] for d in rep["divergences"]]
    assert "strength" in dims, f"Expected strength divergence, got {dims}"
    assert "timing" in dims, f"Expected timing divergence, got {dims}"
    # Verify kn_rao used focalHouse [7] while bphs_strict used [7, 10, 11]
    by_id = {e["lineageId"]: e for e in rep["entries"]}
    assert_eq("kn_rao usedFocalHouse", by_id["kn_rao"]["timing"]["usedFocalHouse"], True)
    assert_eq("kn_rao timingHouses", by_id["kn_rao"]["timing"]["timingHouses"], [7])
    assert_eq("bphs_strict usedFocalHouse", by_id["bphs_strict"]["timing"]["usedFocalHouse"], False)
    assert_eq("bphs_strict timingHouses", by_id["bphs_strict"]["timing"]["timingHouses"], [7, 10, 11])
    print("  OK  diverging dimensions:", dims)

    print("==> 4. Duplicate ID rejection & whitespace CSV handling")
    assert_fails("duplicate ids kn_rao,kn_rao rejected", "diff", RAMAN_CHART, FOCAL_QUERY, "--lineages", " kn_rao , kn_rao ", contains="duplicate")
    assert_fails("duplicate ids kn_rao,bphs_strict,kn_rao rejected", "diff", RAMAN_CHART, FOCAL_QUERY, "--lineages", "kn_rao,bphs_strict,kn_rao", contains="duplicate")
    proc = run_cli("diff", RAMAN_CHART, FOCAL_QUERY, "--lineages", " kn_rao , bphs_strict ")
    assert_eq("whitespace CSV exit", proc.returncode, 0)
    ws_rep = json.loads(proc.stdout)
    assert_eq("whitespace CSV ids", ws_rep["lineageIds"], ["kn_rao", "bphs_strict"])

    print("==> 5. Pairwise diff: bphs_strict vs kn_rao (same BAV, timing diverges)")
    proc = run_cli("diff", RAMAN_CHART, FOCAL_QUERY, "--lineages", "bphs_strict,kn_rao")
    assert_eq("bphs vs kn_rao exit", proc.returncode, 0)
    pair = json.loads(proc.stdout)
    pdims = [d["dimension"] for d in pair["divergences"]]
    assert "strength" not in pdims, f"bphs_strict & kn_rao share BAV; unexpected strength diff: {pdims}"
    assert "timing" in pdims, f"expected timing diff between bphs_strict & kn_rao: {pdims}"
    for d in pair["divergences"]:
        if d["dimension"] == "dominantGuna":
            joined_causes = " ".join(d["causes"]).lower()
            assert "transitrule" not in joined_causes, f"dominantGuna must not blame transitRule: {d['causes']}"
        # Ensure clean lowercase strings (no Lean constructor/namespace leak)
        for v in d["values"].values():
            assert "TheoryOfLight." not in v, f"Leaked Lean namespace in diff value: {v}"
            assert "KarmaModality." not in v, f"Leaked Lean constructor in diff value: {v}"
        # Ensure citations are deduplicated
        cite_keys = [json.dumps(c, sort_keys=True) for c in d["citations"]]
        assert len(cite_keys) == len(set(cite_keys)), f"Duplicate citations in {d['dimension']}"
    print("  OK  bphs_strict vs kn_rao share SAV, clean keys, accurate causes, deduped citations:", pdims)

    print("==> 6. Edge-case JSON & regression tests (review findings)")
    with tempfile.TemporaryDirectory() as tmp:
        td = pathlib.Path(tmp)
        base_bundle = json.loads(pathlib.Path(MERCURY_QUERY).read_text())

        # 6a. H9/H10 opposite ±1 swap (brihat_jataka vs phaladeepika on Raman Lagna=Aquarius):
        #     H9 Libra (28 vs 27) + H10 Scorpio (24 vs 25) = 52 in BOTH, avg = 26 (moderate),
        #     so diff MUST still catch the houseScores divergence!
        b_swap = json.loads(json.dumps(base_bundle))
        b_swap["query"]["primaryHouses"] = [9, 10]
        b_swap["query"]["focalHouse"] = None
        f_swap = td / "swap_h9_h10.json"
        f_swap.write_text(json.dumps(b_swap))
        proc = run_cli("diff", RAMAN_CHART, str(f_swap), "--lineages", "brihat_jataka,phaladeepika")
        assert_eq("H9/H10 swap diff exit", proc.returncode, 0)
        swap_rep = json.loads(proc.stdout)
        swap_dims = [d["dimension"] for d in swap_rep["divergences"]]
        assert_eq("H9/H10 swap allAgree=false", swap_rep["allAgree"], False)
        assert "strength" in swap_dims, f"Expected strength divergence on H9/H10 swap, got {swap_dims}"
        str_div = next(d for d in swap_rep["divergences"] if d["dimension"] == "strength")
        assert "H9=28,H10=24" in str_div["values"]["brihat_jataka"], str_div["values"]
        assert "H9=27,H10=25" in str_div["values"]["phaladeepika"], str_div["values"]
        assert "baselineModality" not in swap_dims, f"Modalities should match when tier matches: {swap_dims}"
        print("  OK  H9/H10 opposite ±1 swap detected in strength.houseScores")

        # 6b. transitActive true vs false when isActive = false (rahu/ketu inactive Dasha)
        b_tr = json.loads(json.dumps(base_bundle))
        b_tr["dasha"] = {"mahadasha": "rahu", "antardasha": "ketu"}
        b_tr["query"]["primaryHouses"] = [7, 10, 11]
        b_tr["query"]["focalHouse"] = 7
        # Raman H7 = Leo (lord Sun in Cancer). Saturn in Leo hits H7; Jupiter in Taurus (5th=Virgo, 7th=Scorpio, 9th=Capricorn) misses Leo & Cancer.
        b_tr["transits"].update({"saturn": "leo", "jupiter": "taurus"})
        f_tr = td / "transit_only.json"
        f_tr.write_text(json.dumps(b_tr))
        proc = run_cli("diff", RAMAN_CHART, str(f_tr), "--lineages", "bphs_strict,kn_rao")
        assert_eq("transitActive-only diff exit", proc.returncode, 0)
        tr_rep = json.loads(proc.stdout)
        tr_by_id = {e["lineageId"]: e for e in tr_rep["entries"]}
        assert_eq("bphs_strict isActive=false", tr_by_id["bphs_strict"]["timing"]["isActive"], False)
        assert_eq("kn_rao isActive=false", tr_by_id["kn_rao"]["timing"]["isActive"], False)
        assert_eq("bphs_strict transitActive=true", tr_by_id["bphs_strict"]["timing"]["transitActive"], True)
        assert_eq("kn_rao transitActive=false", tr_by_id["kn_rao"]["timing"]["transitActive"], False)
        assert_eq("transitActive-only allAgree=false", tr_rep["allAgree"], False)
        tr_dims = [d["dimension"] for d in tr_rep["divergences"]]
        assert "timing" in tr_dims, f"Expected timing divergence when transitActive differs: {tr_dims}"
        print("  OK  transitActive divergence caught even when isActive=false")

        # 6c. Duplicate primaryHouses [7, 7, 11] matches [7, 11]
        b_dup = json.loads(json.dumps(base_bundle))
        b_dup["query"]["primaryHouses"] = [7, 7, 11]
        b_ref = json.loads(json.dumps(base_bundle))
        b_ref["query"]["primaryHouses"] = [7, 11]
        f_dup, f_ref = td / "dup_h.json", td / "ref_h.json"
        f_dup.write_text(json.dumps(b_dup))
        f_ref.write_text(json.dumps(b_ref))
        r_dup = json.loads(run_cli("eval", RAMAN_CHART, str(f_dup), "--lineage", "bphs_strict").stdout)
        r_ref = json.loads(run_cli("eval", RAMAN_CHART, str(f_ref), "--lineage", "bphs_strict").stdout)
        assert_eq("dedup primaryHouses totalBindus", r_dup["strength"]["value"]["totalBindus"], r_ref["strength"]["value"]["totalBindus"])
        assert_eq("dedup primaryHouses averageBindus", r_dup["strength"]["value"]["averageBindus"], r_ref["strength"]["value"]["averageBindus"])
        assert_eq("dedup primaryHouses houseScores", r_dup["strength"]["value"]["houseScores"], r_ref["strength"]["value"]["houseScores"])
        assert_eq("dedup primaryHouses connectionCount", r_dup["potential"]["connectionCount"], r_ref["potential"]["connectionCount"])
        assert_eq("dedup primaryHouses houseSigns", r_dup["potential"]["houseSigns"], r_ref["potential"]["houseSigns"])

        # 6d. Svabhukti (mercury/mercury) emits ["mercury"] once, not duplicated
        b_sva = json.loads(json.dumps(base_bundle))
        b_sva["dasha"] = {"mahadasha": "mercury", "antardasha": "mercury", "pratyantardasha": "venus"}
        b_sva["query"]["primaryHouses"] = [7, 10, 11]
        b_sva["query"]["karakas"] = ["mercury"]
        f_sva = td / "svabhukti.json"
        f_sva.write_text(json.dumps(b_sva))
        r_sva = json.loads(run_cli("eval", RAMAN_CHART, str(f_sva), "--lineage", "bphs_strict").stdout)
        assert_eq("svabhukti deduped drivers", r_sva["timing"]["activeDashaDrivers"], ["mercury"])
        sva_rules = [s["ruleId"] for s in r_sva["trace"]]
        assert "META_UNIMPLEMENTED_PRATYANTARDASHA" in sva_rules, f"Missing pratyantardasha note: {sva_rules}"
        print("  OK  svabhukti deduped & pratyantardasha disclosed")

        # 6e. effectiveConfig, META_UNIMPLEMENTED_KARAKA_SCHEME, and META_LINEAGE_CONFIG_OVERRIDE
        r_kn = json.loads(run_cli("eval", RAMAN_CHART, FOCAL_QUERY, "--lineage", "kn_rao").stdout)
        assert_eq("effectiveConfig karakaScheme", r_kn["effectiveConfig"]["karakaScheme"], "chara7")
        assert_eq("effectiveConfig transitRule", r_kn["effectiveConfig"]["transitRule"], "doubleTransit")
        assert_eq("effectiveConfig nodeAspects", r_kn["effectiveConfig"]["nodeAspects"], False)
        kn_rules = [s["ruleId"] for s in r_kn["trace"]]
        assert "META_UNIMPLEMENTED_KARAKA_SCHEME" in kn_rules, f"Missing karakaScheme meta note: {kn_rules}"
        assert "META_LINEAGE_CONFIG_OVERRIDE" in kn_rules, f"Missing lineage override meta note: {kn_rules}"

        # Chart with nodeAspects=true, school=jaimini, drishtiModel=rashiDrishti:
        # - under `--lineage kn_rao`, kn_rao overrides them and emits META_LINEAGE_CONFIG_OVERRIDE
        # - under default `eval` (no `--lineage`), Pipeline keeps them and emits META_UNIMPLEMENTED_*
        c_ov = json.loads(pathlib.Path(RAMAN_CHART).read_text())
        c_ov["config"]["nodeAspects"] = True
        c_ov["config"]["school"] = "jaimini"
        c_ov["config"]["drishtiModel"] = "rashiDrishti"
        f_ov = td / "chart_ov.json"
        f_ov.write_text(json.dumps(c_ov))
        r_ov = json.loads(run_cli("eval", str(f_ov), FOCAL_QUERY, "--lineage", "kn_rao").stdout)
        ov_rules = [s["ruleId"] for s in r_ov["trace"]]
        assert "META_LINEAGE_CONFIG_OVERRIDE" in ov_rules, ov_rules
        assert_eq("kn_rao overrides school to parashari", r_ov["effectiveConfig"]["school"], "parashari")
        assert_eq("kn_rao overrides drishtiModel to grahaDrishti", r_ov["effectiveConfig"]["drishtiModel"], "grahaDrishti")

        r_def = json.loads(run_cli("eval", str(f_ov), FOCAL_QUERY).stdout)
        def_rules = [s["ruleId"] for s in r_def["trace"]]
        assert "META_UNIMPLEMENTED_SCHOOL" in def_rules, def_rules
        assert "META_UNIMPLEMENTED_DRISHTI_MODEL" in def_rules, def_rules
        print("  OK  effectiveConfig & META_* disclosure steps present")

        # 6f. focalHouse = null -> falls back to primaryHouses
        b_null = json.loads(json.dumps(base_bundle))
        b_null["query"]["focalHouse"] = None
        f_null = td / "null_focal.json"
        f_null.write_text(json.dumps(b_null))
        proc = run_cli("eval", RAMAN_CHART, str(f_null), "--lineage", "kn_rao")
        assert_eq("focalHouse null exit", proc.returncode, 0)
        r_null = json.loads(proc.stdout)
        assert_eq("focalHouse null usedFocalHouse", r_null["timing"]["usedFocalHouse"], False)
        assert_eq("focalHouse null timingHouses", r_null["timing"]["timingHouses"], [7, 10, 11])

        # 6g. focalHouse outside primaryHouses -> works AND emits L3_FOCAL_OUTSIDE_PRIMARY_NOTE trace step
        b_out = json.loads(json.dumps(base_bundle))
        b_out["query"]["primaryHouses"] = [10, 11]
        b_out["query"]["focalHouse"] = 7
        f_out = td / "outside_focal.json"
        f_out.write_text(json.dumps(b_out))
        proc = run_cli("eval", RAMAN_CHART, str(f_out), "--lineage", "kn_rao")
        assert_eq("focalHouse outside exit", proc.returncode, 0)
        r_out = json.loads(proc.stdout)
        rule_ids = [s["ruleId"] for s in r_out["trace"]]
        assert "L3_FOCAL_OUTSIDE_PRIMARY_NOTE" in rule_ids, f"Missing warning step in {rule_ids}"
        print("  OK  focalHouse outside primaryHouses emits warning trace step")

        # 6h. Empty primaryHouses -> honest Outcome.undefined (never crash / div-by-zero!)
        b_empty = json.loads(json.dumps(base_bundle))
        b_empty["query"]["primaryHouses"] = []
        f_empty = td / "empty_houses.json"
        f_empty.write_text(json.dumps(b_empty))
        proc = run_cli("eval", RAMAN_CHART, str(f_empty), "--lineage", "bphs_strict")
        assert_eq("empty primaryHouses exit", proc.returncode, 0)
        r_empty = json.loads(proc.stdout)
        assert_eq("empty primaryHouses strength undefined", r_empty["strength"]["status"], "undefined")
        assert_eq("empty primaryHouses finalModality undefined", r_empty["finalModality"]["status"], "undefined")

        # 6i. Negative cases: bad focalHouse values
        for label, bad_val in [("focalHouse=0", 0), ("focalHouse=13", 13), ("focalHouse=-1", -1), ("focalHouse=float", 7.5), ("focalHouse=str", "7")]:
            b_bad = json.loads(json.dumps(base_bundle))
            b_bad["query"]["focalHouse"] = bad_val
            fp = td / "bad.json"
            fp.write_text(json.dumps(b_bad))
            assert_fails(label, "eval", RAMAN_CHART, str(fp), contains="focalhouse")

        # 6j. Negative cases: malformed optional JSON field types (no silent fallback!)
        for label, mutate in [
            ("nodeAspects='true'", lambda c: c["config"].update({"nodeAspects": "true"})),
            ("transitRule=123", lambda c: c["config"].update({"transitRule": 123})),
            ("min=-5", lambda c: c["longitudes"]["sun"].update({"min": -5})),
            ("sec=60", lambda c: c["longitudes"]["sun"].update({"sec": 60})),
        ]:
            bc = json.loads(pathlib.Path(RAMAN_CHART).read_text())
            mutate(bc)
            fc = td / "bad_chart_type.json"
            fc.write_text(json.dumps(bc))
            assert_fails(label, "sav", str(fc))

        for label, mutate in [
            ("pratyantardasha=123", lambda b: b["dasha"].update({"pratyantardasha": 123})),
            ("note=123", lambda b: b["query"]["purushartha"].update({"note": 123})),
        ]:
            bb = json.loads(json.dumps(base_bundle))
            mutate(bb)
            fb = td / "bad_bundle_type.json"
            fb.write_text(json.dumps(bb))
            assert_fails(label, "eval", RAMAN_CHART, str(fb))

        # Bad DMS longitude
        bad_chart = json.loads(pathlib.Path(RAMAN_CHART).read_text())
        bad_chart["longitudes"]["sun"] = {"sign": "aries", "deg": 30, "min": 0, "sec": 0}
        fc = td / "bad_chart.json"
        fc.write_text(json.dumps(bad_chart))
        assert_fails("deg=30 rejected", "sav", str(fc), contains="deg 30")

    print("==> 7. CLI flag parsing & negative cases")
    p_before = run_cli("eval", "--lineage", "kn_rao", RAMAN_CHART, FOCAL_QUERY)
    assert_eq("flag before positionals exit", p_before.returncode, 0)
    assert_eq("flag before positionals lineageId", json.loads(p_before.stdout)["lineageId"], "kn_rao")
    p_eq = run_cli("eval", RAMAN_CHART, FOCAL_QUERY, "--lineage=phaladeepika")
    assert_eq("--lineage=val exit", p_eq.returncode, 0)
    assert_eq("--lineage=val lineageId", json.loads(p_eq.stdout)["lineageId"], "phaladeepika")
    p_deq = run_cli("diff", "--lineages=bphs_strict,kn_rao", RAMAN_CHART, FOCAL_QUERY)
    assert_eq("--lineages=val exit", p_deq.returncode, 0)
    assert_eq("--lineages=val ids", json.loads(p_deq.stdout)["lineageIds"], ["bphs_strict", "kn_rao"])

    assert_fails("unknown flag --foo", "eval", RAMAN_CHART, FOCAL_QUERY, "--foo", contains="unknown flag")
    assert_fails("wrong flag --lineages on eval", "eval", RAMAN_CHART, FOCAL_QUERY, "--lineages", "kn_rao,bphs_strict", contains="not valid")
    assert_fails("wrong flag --lineage on diff", "diff", RAMAN_CHART, FOCAL_QUERY, "--lineage", "kn_rao", contains="not valid")
    assert_fails("duplicate flag --lineage", "eval", RAMAN_CHART, FOCAL_QUERY, "--lineage", "kn_rao", "--lineage", "bphs_strict", contains="more than once")
    assert_fails("missing arg for --lineage", "eval", RAMAN_CHART, FOCAL_QUERY, "--lineage", contains="missing argument")
    assert_fails("unknown lineage on eval", "eval", RAMAN_CHART, FOCAL_QUERY, "--lineage", "nope", contains="unknown lineage")
    assert_fails("unknown lineage on sav", "sav", RAMAN_CHART, "--lineage", "nope", contains="unknown lineage")
    assert_fails("unknown lineage on diff", "diff", RAMAN_CHART, FOCAL_QUERY, "--lineages", "kn_rao,nope", contains="unknown lineage")
    assert_fails("single lineage on diff", "diff", RAMAN_CHART, FOCAL_QUERY, "--lineages", "kn_rao", contains="at least 2")
    assert_fails("empty lineage list on diff", "diff", RAMAN_CHART, FOCAL_QUERY, "--lineages", ",,,", contains="at least 2")
    assert_fails("missing chart file", "sav", "/nonexistent/chart.json", contains="failed to read")

    print("\n==> 8. Double-transit + focalHouse integration on 2007 Bengaluru chart (sample 10:30 IST)")
    sys.path.insert(0, str(REPO_ROOT / "adapters"))
    import ephemeris_to_json as eph_mod
    ts, eph = eph_mod.load_ephemeris()
    birth = eph_mod.parse_iso_utc("2007-07-07", "10:30:00", 5.5)
    c2007, moon_as, _ = eph_mod.build_chart_json("blr_2007_p1", ts, eph, birth, 12.9784, 77.6408, "lahiri")
    with tempfile.TemporaryDirectory() as tmp:
        cp = pathlib.Path(tmp) / "c2007.json"
        bp = pathlib.Path(tmp) / "b.json"
        cp.write_text(json.dumps(c2007))
        for age, want_mod in [(20, "dormant"), (25, "dormant"), (30, "dridha_adridha"), (35, "dridha_adridha"), (40, "dormant")]:
            t_utc = eph_mod.parse_iso_utc(f"{2007+age}-07-07", "12:00:00", 5.5)
            bundle = eph_mod.build_bundle_json(
                ts, eph, birth, moon_as, t_utc, "lahiri",
                f"mar_{age}", f"Marriage age {age}", [7, 2, 11], ["venus", "jupiter"], "moderate", True, focal_house=7
            )
            bp.write_text(json.dumps(bundle))
            proc = run_cli("eval", str(cp), str(bp), "--lineage", "kn_rao")
            assert_eq(f"2007 kn_rao marriage age {age} exit", proc.returncode, 0)
            res = json.loads(proc.stdout)
            assert_eq(f"2007 kn_rao marriage age {age} focal used", res["timing"]["usedFocalHouse"], True)
            assert_eq(f"2007 kn_rao marriage age {age} modality", res["finalModality"]["value"], want_mod)

    print("\n==> ALL P1 END-TO-END & EDGE-CASE TESTS PASSED")


if __name__ == "__main__":
    main()
