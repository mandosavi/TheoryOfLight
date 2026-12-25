#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
cd "$repo_root"

echo "==> 1. Building project (lake build)"
lake build

echo "==> 2. Scanning for forbidden keywords in Lean code (ignoring comments)"
python3 - <<'PY'
import pathlib, re, sys

FORBIDDEN = re.compile(r'\b(sorry|admit|native_decide|unsafe|partial)\b|^\s*axiom\b', re.MULTILINE)

def strip_lean_comments(src: str) -> str:
    out = []
    i, n, depth = 0, len(src), 0
    while i < n:
        if depth == 0 and src[i:i+2] == '--':
            while i < n and src[i] != '\n':
                i += 1
        elif src[i:i+2] == '/-':
            depth += 1
            i += 2
        elif depth > 0 and src[i:i+2] == '-/':
            depth -= 1
            i += 2
        else:
            if depth == 0:
                out.append(src[i])
            elif src[i] == '\n':
                out.append('\n')
            i += 1
    return ''.join(out)

files = [pathlib.Path("TheoryOfLight.lean")] + sorted(pathlib.Path("TheoryOfLight").rglob("*.lean"))
bad = []
for f in files:
    cleaned = strip_lean_comments(f.read_text(encoding="utf-8"))
    for lineno, line in enumerate(cleaned.splitlines(), 1):
        if FORBIDDEN.search(line):
            bad.append(f"{f}:{lineno}: {line}")

if bad:
    print("ERROR: Forbidden keywords found in code:")
    for item in bad:
        print("  " + item)
    sys.exit(1)
print(f"CLEAN: scanned {len(files)} Lean files, zero forbidden keywords.")
PY

echo "==> 3. Auditing #print axioms for headline theorems"
lake env lean --stdin <<'EOF'
import TheoryOfLight
#print axioms TheoryOfLight.Proofs.Ashtakavarga.chart_sav_total_eq_337
#print axioms TheoryOfLight.Proofs.Ashtakavarga.chart_bav_total_exact
#print axioms TheoryOfLight.Proofs.Ashtakavarga.bav_score_le_8
#print axioms TheoryOfLight.Proofs.Ashtakavarga.sav_score_le_56
#print axioms TheoryOfLight.Proofs.Ashtakavarga.bav_table_sum_exact
#print axioms TheoryOfLight.Proofs.Ashtakavarga.sav_table_sum_eq_337
#print axioms TheoryOfLight.Proofs.Timing.vimshottari_sum_eq_120
#print axioms TheoryOfLight.Proofs.Timing.sumBaseYears_9_eq_120
#print axioms TheoryOfLight.Proofs.Timing.antardasha_scaled_sum_eq_md
#print axioms TheoryOfLight.Proofs.Timing.pratyantardasha_scaled_sum_eq_ad
#print axioms TheoryOfLight.Proofs.Timing.dashaYearBasis_pos
#print axioms TheoryOfLight.Proofs.Timing.exactRat_den_pos
#print axioms TheoryOfLight.Proofs.Timing.exactRat_reduce_equiv
#print axioms TheoryOfLight.Proofs.Timing.birthBalanceYears_bounded
#print axioms TheoryOfLight.Proofs.Timing.findDashaBucket_contains
#print axioms TheoryOfLight.Proofs.Timing.computeVimshottariAt_nesting
#print axioms TheoryOfLight.Proofs.Timing.computeVimshottariAt_birth_balance
#print axioms TheoryOfLight.Proofs.Timing.ashwini_zero_start_balance
#print axioms TheoryOfLight.Proofs.Timing.krittika_zero_start_balance
#print axioms TheoryOfLight.Proofs.Core.houseOffset_advance
#print axioms TheoryOfLight.Proofs.Core.houseOffset_antisymm
#print axioms TheoryOfLight.Proofs.Core.graha_drishti_includes_seventh
#print axioms TheoryOfLight.Proofs.Core.nodes_no_drishti_strict
#print axioms TheoryOfLight.Proofs.Core.strict_tattva_non_luminary
#print axioms TheoryOfLight.Proofs.Core.debilitation_is_seventh_from_exaltation
#print axioms TheoryOfLight.Proofs.VerificationTests.raman_sav_all_12
#print axioms TheoryOfLight.Proofs.VerificationTests.raman_taurus_bav
#print axioms TheoryOfLight.Proofs.VerificationTests.pvr_chart6_mercury_bav
#print axioms TheoryOfLight.Proofs.VerificationTests.boundary_nakshatra_ashwini_to_bharani
#print axioms TheoryOfLight.Proofs.VerificationTests.special_aspects_check
#print axioms TheoryOfLight.Proofs.Engine.dormancy_without_timing
#print axioms TheoryOfLight.Proofs.Engine.no_dridha_without_potential
#print axioms TheoryOfLight.Proofs.Engine.no_dridha_even_with_purushartha_if_no_potential
#print axioms TheoryOfLight.Proofs.Engine.purushartha_preserves_dridha
#print axioms TheoryOfLight.Proofs.Engine.purushartha_preserves_dormant
#print axioms TheoryOfLight.Proofs.Engine.strength_monotonicity
#print axioms TheoryOfLight.Proofs.Engine.tierOfAverage_monotone
#print axioms TheoryOfLight.Proofs.Engine.mechanism_completeness
#print axioms TheoryOfLight.Proofs.Engine.conflict_transparency_tie
#print axioms TheoryOfLight.Proofs.Engine.node_aspects_ashtakavarga_isolation_with
#print axioms TheoryOfLight.Proofs.Engine.node_aspects_ashtakavarga_isolation
#print axioms TheoryOfLight.Proofs.Engine.evaluateWith_dormant_when_timing_inactive
#print axioms TheoryOfLight.Proofs.Engine.evaluate_dormant_when_timing_inactive
#print axioms TheoryOfLight.Proofs.Engine.evaluateWith_trace_nonempty
#print axioms TheoryOfLight.Proofs.Engine.evaluate_trace_nonempty
#print axioms TheoryOfLight.Proofs.Engine.double_transit_implies_either_with
#print axioms TheoryOfLight.Proofs.Engine.double_transit_implies_either
#print axioms TheoryOfLight.Proofs.Engine.double_transit_requires_both_with
#print axioms TheoryOfLight.Proofs.Engine.double_transit_requires_both
#print axioms TheoryOfLight.Examples.BusinessQuery.business_mercury_rajas
#print axioms TheoryOfLight.Examples.BusinessQuery.business_saturn_tamas
#print axioms TheoryOfLight.Examples.BusinessQuery.business_jupiter_sattva
#print axioms TheoryOfLight.Examples.BusinessQuery.business_dormant_when_inactive
#print axioms TheoryOfLight.Examples.BusinessQuery.business_guna_conflict_transparent
#print axioms TheoryOfLight.Proofs.Lineage.chart_bav_total_exact_with
#print axioms TheoryOfLight.Proofs.Lineage.chart_sav_total_eq_337_with
#print axioms TheoryOfLight.Proofs.Lineage.pd_sav_total_eq_337
#print axioms TheoryOfLight.Proofs.Lineage.bphs_sav_total_eq_337
#print axioms TheoryOfLight.Proofs.Lineage.bj_bavOffsets_nodup
#print axioms TheoryOfLight.Proofs.Lineage.pd_bavOffsets_nodup
#print axioms TheoryOfLight.Proofs.Lineage.bphs_bavOffsets_nodup
#print axioms TheoryOfLight.Proofs.Lineage.bav_score_le_8_with
#print axioms TheoryOfLight.Proofs.Lineage.sav_score_le_56_with
#print axioms TheoryOfLight.Proofs.Lineage.all_lineages_conserve_337
#print axioms TheoryOfLight.Proofs.Lineage.bj_vs_pd_diff_exact_2
#print axioms TheoryOfLight.Proofs.Lineage.pd_vs_bphs_diff_exact_2
#print axioms TheoryOfLight.Proofs.Lineage.bj_vs_bphs_diff_exact_4
#print axioms TheoryOfLight.Proofs.Lineage.bj_raman_sav_all_12
#print axioms TheoryOfLight.Proofs.Lineage.pd_raman_sav_all_12
#print axioms TheoryOfLight.Proofs.Lineage.bphs_raman_sav_all_12
#print axioms TheoryOfLight.Proofs.Lineage.bj_raman_moon_bav_all_12
#print axioms TheoryOfLight.Proofs.Lineage.pd_raman_moon_bav_all_12
#print axioms TheoryOfLight.Proofs.Lineage.bphs_raman_moon_bav_all_12
#print axioms TheoryOfLight.Proofs.Lineage.bj_raman_venus_bav_all_12
#print axioms TheoryOfLight.Proofs.Lineage.pd_raman_venus_bav_all_12
#print axioms TheoryOfLight.Proofs.Lineage.bphs_raman_venus_bav_all_12
#print axioms TheoryOfLight.Proofs.Lineage.allLineages_ids_nodup
#print axioms TheoryOfLight.Proofs.Lineage.lookupLineage_finds_all
#print axioms TheoryOfLight.Proofs.Lineage.allUniqueCitations_nodup
#print axioms TheoryOfLight.Proofs.Lineage.allUniqueCitations_nonempty
#print axioms TheoryOfLight.Proofs.Lineage.kn_rao_policy_accurate
#print axioms TheoryOfLight.Proofs.Lineage.focal_house_narrows_timing
#print axioms TheoryOfLight.Proofs.Lineage.focal_house_fallback_when_none
#print axioms TheoryOfLight.Proofs.Lineage.evaluateTimingWith_uses_focal_house
#print axioms TheoryOfLight.Proofs.Lineage.evaluateWithLineage_lineageId
#print axioms TheoryOfLight.Proofs.Lineage.diffLineages_allAgree_iff_empty
#print axioms TheoryOfLight.Proofs.Lineage.diffLineages_self_no_divergence
#print axioms TheoryOfLight.Proofs.Degrees.circularDistance_self
#print axioms TheoryOfLight.Proofs.Degrees.circularDistance_symm
#print axioms TheoryOfLight.Proofs.Degrees.circularDistance_le_half_circle
#print axioms TheoryOfLight.Proofs.Degrees.circularDistance_eq_zero_iff
#print axioms TheoryOfLight.Proofs.Degrees.navamsha_eq_pada_mod_12
#print axioms TheoryOfLight.Proofs.Degrees.dashamsha_odd_first_slice_self
#print axioms TheoryOfLight.Proofs.Degrees.dashamsha_even_first_slice_ninth
#print axioms TheoryOfLight.Proofs.Degrees.dashamsha_boundary_samples
#print axioms TheoryOfLight.Proofs.Degrees.dashamsha_taurus_17_is_gemini
#print axioms TheoryOfLight.Proofs.Degrees.navamsha_textbook_samples
#print axioms TheoryOfLight.Proofs.Degrees.deep_exaltation_matches_parashari
#print axioms TheoryOfLight.Proofs.Degrees.deep_debilitation_is_opposite_exaltation
#print axioms TheoryOfLight.Proofs.Degrees.distFromDeepExaltation_self_zero
#print axioms TheoryOfLight.Proofs.Degrees.sun_never_combust
#print axioms TheoryOfLight.Proofs.Degrees.combustion_retro_tighter_mer_ven
#print axioms TheoryOfLight.Proofs.Degrees.isCombust_retro_implies_direct
#print axioms TheoryOfLight.Proofs.Degrees.combustion_wraparound_aries_pisces
#print axioms TheoryOfLight.Proofs.Degrees.sortDesc_length
#print axioms TheoryOfLight.Proofs.Degrees.sortDesc_mem
#print axioms TheoryOfLight.Proofs.Degrees.sortDesc_pairwise
#print axioms TheoryOfLight.Proofs.Degrees.findTieGroups_ne_nil_of_dup
#print axioms TheoryOfLight.Proofs.Degrees.findTieGroups_eq_nil_iff
#print axioms TheoryOfLight.Proofs.Degrees.chara7_value_degrees_nodup
#print axioms TheoryOfLight.Proofs.Degrees.chara8_value_degrees_nodup
#print axioms TheoryOfLight.Proofs.Degrees.chara7_length_7
#print axioms TheoryOfLight.Proofs.Degrees.chara8_length_8
#print axioms TheoryOfLight.Proofs.Degrees.chara_sthira_is_undefined
#print axioms TheoryOfLight.Proofs.Degrees.chara_rahu_bounds
#print axioms TheoryOfLight.Proofs.Degrees.chara7_tie_is_conflict
#print axioms TheoryOfLight.Proofs.Degrees.chara8_rahu_reversal_all_8
EOF

echo "==> AUDIT PASSED"
