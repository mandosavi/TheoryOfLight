import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Philosophy
import TheoryOfLight.Core.Outcome
import TheoryOfLight.Core.Chart
import TheoryOfLight.Rules.Ashtakavarga
import TheoryOfLight.Rules.Mechanisms
import TheoryOfLight.Engine.Potential
import TheoryOfLight.Engine.Strength
import TheoryOfLight.Engine.Timing
import TheoryOfLight.Engine.Pipeline

/-!
# Engine Safety, Monotonicity, Conflict & Trace Soundness Proofs

Kernel-verified meta-theorems guaranteeing properties for **all** charts, queries,
Dasha states, transits, and *Purushartha* inputs (zero `sorry`, zero `native_decide`):
1. `dormancy_without_timing` — inactive timing always yields `KarmaModality.dormant`.
2. `no_dridha_without_potential` — absent potential can never yield `Dridha`.
3. `no_dridha_even_with_purushartha_if_no_potential` — even aligned high effort cannot force `Dridha` without potential.
4. `purushartha_preserves_dridha` & `purushartha_preserves_dormant`.
5. `strength_monotonicity` & `tierOfAverage_monotone`.
6. `mechanism_completeness` — every resolved `Guna` yields a non-empty list of cited `MechanismPath`s.
7. `conflict_transparency_tie` — tied top *Gunas* always produce `Outcome.conflict`.
8. `node_aspects_ashtakavarga_isolation` — toggling `nodeAspects` cannot alter BAV/SAV scores.
9. `evaluate_dormant_when_timing_inactive` — full end-to-end pipeline dormancy guarantee.
10. `evaluate_trace_nonempty` — every pipeline evaluation emits a non-empty trace.
-/

namespace TheoryOfLight.Proofs.Engine

open TheoryOfLight.Core
open TheoryOfLight.Rules.Ashtakavarga
open TheoryOfLight.Rules.Mechanisms
open TheoryOfLight.Engine.Potential
open TheoryOfLight.Engine.Strength
open TheoryOfLight.Engine.Timing
open TheoryOfLight.Engine.Pipeline

theorem dormancy_without_timing (hasPot : Bool) (tier : StrengthTier)
    (p : PurusharthaInput) :
    baseModality hasPot tier false = .dormant ∧
    applyPurushartha p (baseModality hasPot tier false) = .dormant := by
  simp [baseModality, applyPurushartha]

theorem no_dridha_without_potential (tier : StrengthTier) (tim : Bool) :
    baseModality false tier tim ≠ .dridha := by
  cases tim <;> cases tier <;> decide

theorem purushartha_preserves_dridha (p : PurusharthaInput) :
    applyPurushartha p .dridha = .dridha := rfl

theorem purushartha_preserves_dormant (p : PurusharthaInput) :
    applyPurushartha p .dormant = .dormant := rfl

theorem no_dridha_even_with_purushartha_if_no_potential (tier : StrengthTier) (tim : Bool)
    (p : PurusharthaInput) :
    applyPurushartha p (baseModality false tier tim) ≠ .dridha := by
  cases tim <;> cases tier <;> cases hp : p.effort <;> cases ha : p.consciousAlignment <;>
    simp [baseModality, applyPurushartha, hp, ha] <;>
    split <;> decide

theorem strength_monotonicity (hasPot tim : Bool) (t1 t2 : StrengthTier)
    (hle : t1.rank ≤ t2.rank) :
    (baseModality hasPot t1 tim).rank ≤ (baseModality hasPot t2 tim).rank := by
  cases hasPot <;> cases tim <;> cases t1 <;> cases t2 <;>
    simp_all [StrengthTier.rank, baseModality, KarmaModality.rank]

theorem tierOfAverage_monotone (a b : Nat) (hle : a ≤ b) :
    (tierOfAverage a).rank ≤ (tierOfAverage b).rank := by
  unfold tierOfAverage
  by_cases ha28 : a ≥ 28
  · have hb28 : b ≥ 28 := by omega
    simp only [ha28, hb28, ↓reduceIte, StrengthTier.rank, Nat.le_refl]
  · by_cases ha25 : a ≥ 25
    · have hb25 : b ≥ 25 := by omega
      by_cases hb28 : b ≥ 28
      · simp only [ha28, ha25, hb28, ↓reduceIte, StrengthTier.rank]; omega
      · simp only [ha28, ha25, hb28, hb25, ↓reduceIte, StrengthTier.rank, Nat.le_refl]
    · by_cases hb28 : b ≥ 28
      · simp only [ha28, ha25, hb28, ↓reduceIte, StrengthTier.rank]; omega
      · by_cases hb25 : b ≥ 25
        · simp only [ha28, ha25, hb28, hb25, ↓reduceIte, StrengthTier.rank]; omega
        · simp only [ha28, ha25, hb28, hb25, ↓reduceIte, StrengthTier.rank, Nat.le_refl]

theorem mechanism_citations_nonempty (g : Graha) :
    (mechanismOfGraha g).citations ≠ [] := by
  unfold mechanismOfGraha
  simp

private theorem countGuna_pos_of_mem (xs : List Graha) (x : Graha) (hx : x ∈ xs) :
    0 < countGuna xs (TheoryOfLight.Rules.Parashari.grahaGuna x) := by
  induction xs with
  | nil => cases hx
  | cons y ys ih =>
    cases hx with
    | head =>
      have hrefl : (TheoryOfLight.Rules.Parashari.grahaGuna x == TheoryOfLight.Rules.Parashari.grahaGuna x) = true := by
        cases TheoryOfLight.Rules.Parashari.grahaGuna x <;> rfl
      simp [countGuna, List.filter, hrefl]
    | tail _ hmem =>
      have hsub := ih hmem
      unfold countGuna at hsub ⊢
      rw [List.filter_cons]
      split
      · simp
      · exact hsub

private theorem mem_winners_count_eq (unique : List Graha) (w : Guna)
    (hmem : w ∈
      (if countGuna unique .sattva == Nat.max (countGuna unique .sattva) (Nat.max (countGuna unique .rajas) (countGuna unique .tamas)) then [Guna.sattva] else []) ++
      (if countGuna unique .rajas  == Nat.max (countGuna unique .sattva) (Nat.max (countGuna unique .rajas) (countGuna unique .tamas)) then [Guna.rajas]  else []) ++
      (if countGuna unique .tamas  == Nat.max (countGuna unique .sattva) (Nat.max (countGuna unique .rajas) (countGuna unique .tamas)) then [Guna.tamas]  else [])) :
    countGuna unique w = Nat.max (countGuna unique .sattva) (Nat.max (countGuna unique .rajas) (countGuna unique .tamas)) := by
  rw [List.mem_append, List.mem_append] at hmem
  rcases hmem with (h1 | h2) | h3
  · split at h1
    · simp at h1; subst h1; exact eq_of_beq (by assumption)
    · cases h1
  · split at h2
    · simp at h2; subst h2; exact eq_of_beq (by assumption)
    · cases h2
  · split at h3
    · simp at h3; subst h3; exact eq_of_beq (by assumption)
    · cases h3

theorem mechanism_completeness (candidates : List Graha) (w : Guna) (winners : List Graha)
    (h : resolveDominantGuna candidates = .value (w, winners)) :
    winners ≠ [] ∧ ∀ g ∈ winners, (mechanismOfGraha g).citations ≠ [] := by
  constructor
  · unfold resolveDominantGuna at h
    cases hdu : dedupGrahas candidates with
    | nil =>
      simp [hdu] at h
    | cons x xs =>
      simp only [hdu, List.isEmpty_cons, Bool.false_eq_true, ↓reduceIte] at h
      have hmax_pos :
          0 < Nat.max (countGuna (x :: xs) .sattva)
              (Nat.max (countGuna (x :: xs) .rajas) (countGuna (x :: xs) .tamas)) := by
        have hx := countGuna_pos_of_mem (x :: xs) x (by simp)
        cases hg : TheoryOfLight.Rules.Parashari.grahaGuna x <;> rw [hg] at hx
        · exact Nat.lt_of_lt_of_le hx (Nat.le_max_left _ _)
        · exact Nat.lt_of_lt_of_le hx (Nat.le_trans (Nat.le_max_left _ _) (Nat.le_max_right _ _))
        · exact Nat.lt_of_lt_of_le hx (Nat.le_trans (Nat.le_max_right _ _) (Nat.le_max_right _ _))
      generalize hws :
        ((if countGuna (x :: xs) .sattva == Nat.max (countGuna (x :: xs) .sattva) (Nat.max (countGuna (x :: xs) .rajas) (countGuna (x :: xs) .tamas)) then [Guna.sattva] else []) ++
         (if countGuna (x :: xs) .rajas  == Nat.max (countGuna (x :: xs) .sattva) (Nat.max (countGuna (x :: xs) .rajas) (countGuna (x :: xs) .tamas)) then [Guna.rajas]  else []) ++
         (if countGuna (x :: xs) .tamas  == Nat.max (countGuna (x :: xs) .sattva) (Nat.max (countGuna (x :: xs) .rajas) (countGuna (x :: xs) .tamas)) then [Guna.tamas]  else [])) = ws at h
      cases ws with
      | nil => simp at h
      | cons a rest =>
        cases rest with
        | cons b rest' => simp at h
        | nil =>
          simp only at h
          cases h
          have hmem : w ∈
              (if countGuna (x :: xs) .sattva == Nat.max (countGuna (x :: xs) .sattva) (Nat.max (countGuna (x :: xs) .rajas) (countGuna (x :: xs) .tamas)) then [Guna.sattva] else []) ++
              (if countGuna (x :: xs) .rajas  == Nat.max (countGuna (x :: xs) .sattva) (Nat.max (countGuna (x :: xs) .rajas) (countGuna (x :: xs) .tamas)) then [Guna.rajas]  else []) ++
              (if countGuna (x :: xs) .tamas  == Nat.max (countGuna (x :: xs) .sattva) (Nat.max (countGuna (x :: xs) .rajas) (countGuna (x :: xs) .tamas)) then [Guna.tamas]  else []) := by
            rw [hws]; simp
          have hcount_eq := mem_winners_count_eq (x :: xs) w hmem
          intro hnil
          have hzero : countGuna (x :: xs) w = 0 := by
            unfold countGuna; rw [hnil]; rfl
          omega
  · intro g _
    exact mechanism_citations_nonempty g

/-- Concrete two-way Guna tie always surfaces `Outcome.conflict`, never silent order bias. -/
theorem conflict_transparency_tie (g1 g2 : Graha)
    (hne : TheoryOfLight.Rules.Parashari.grahaGuna g1 ≠ TheoryOfLight.Rules.Parashari.grahaGuna g2) :
    ∃ msg cs, resolveDominantGuna [g1, g2] = .conflict msg cs := by
  cases g1 <;> cases g2 <;>
    first
    | exact absurd rfl hne
    | exact ⟨_, _, rfl⟩

/-- Changing `SchoolConfig.nodeAspects` cannot alter any BAV or SAV Bindu score for any `BavTable`. -/
theorem node_aspects_ashtakavarga_isolation_with (table : BavTable) (chart : ChartSnapshot) (b : Bool)
    (p : SaptaGraha) (sign : Rashi) :
    let chart' : ChartSnapshot := { chart with config := { chart.config with nodeAspects := b } }
    bavScoreWith table chart' p sign = bavScoreWith table chart p sign ∧
    savScoreWith table chart' sign = savScoreWith table chart sign :=
  ⟨rfl, rfl⟩

/-- Changing `SchoolConfig.nodeAspects` cannot alter any default BAV or SAV Bindu score. -/
theorem node_aspects_ashtakavarga_isolation (chart : ChartSnapshot) (b : Bool)
    (p : SaptaGraha) (sign : Rashi) :
    let chart' : ChartSnapshot := { chart with config := { chart.config with nodeAspects := b } }
    bavScore chart' p sign = bavScore chart p sign ∧
    savScore chart' sign = savScore chart sign :=
  node_aspects_ashtakavarga_isolation_with bavOffsets chart b p sign

/-- End-to-end parameterized pipeline guarantee: if Layer 3 timing is inactive and strength is
    defined, both baseline and final (post-*Purushartha*) modalities are `.value .dormant`. -/
theorem evaluateWith_dormant_when_timing_inactive (lineageId : String) (table : BavTable)
    (moonCite savCite : SourceCitation) (useFocalHouse : Bool)
    (chart : ChartSnapshot) (dasha : DashaState)
    (transits : TransitSnapshot) (query : Query)
    (hTiming : (evaluateTimingWith useFocalHouse chart dasha transits query).isActive = false)
    (hStr : ∃ s, (evaluateStrengthWith table moonCite savCite chart query).outcome = .value s) :
    (evaluateWith lineageId table moonCite savCite useFocalHouse chart dasha transits query).baselineModality = .value .dormant ∧
    (evaluateWith lineageId table moonCite savCite useFocalHouse chart dasha transits query).finalModality = .value .dormant := by
  rcases hStr with ⟨s, hs⟩
  unfold evaluateWith
  simp [hs, hTiming, baseModality, applyPurushartha]

/-- Backward-compatible corollary for `evaluate`. -/
theorem evaluate_dormant_when_timing_inactive (chart : ChartSnapshot) (dasha : DashaState)
    (transits : TransitSnapshot) (query : Query)
    (hTiming : (evaluateTiming chart dasha transits query).isActive = false)
    (hStr : ∃ s, (evaluateStrength chart query).outcome = .value s) :
    (evaluate chart dasha transits query).baselineModality = .value .dormant ∧
    (evaluate chart dasha transits query).finalModality = .value .dormant :=
  evaluateWith_dormant_when_timing_inactive "default" bavOffsets (citationBavBJ .moon) citationSav
    false chart dasha transits query hTiming hStr

/-- Every parameterized pipeline evaluation emits a non-empty `DerivationTrace`. -/
theorem evaluateWith_trace_nonempty (lineageId : String) (table : BavTable)
    (moonCite savCite : SourceCitation) (useFocalHouse : Bool)
    (chart : ChartSnapshot) (dasha : DashaState)
    (transits : TransitSnapshot) (query : Query) :
    (evaluateWith lineageId table moonCite savCite useFocalHouse chart dasha transits query).trace.steps ≠ [] := by
  intro hEq
  have hlen : (evaluateWith lineageId table moonCite savCite useFocalHouse chart dasha transits query).trace.steps.length = 0 := by
    rw [hEq]; rfl
  have hge :
      (evaluateTimingWith useFocalHouse chart dasha transits query).trace.steps.length ≤
      (evaluateWith lineageId table moonCite savCite useFocalHouse chart dasha transits query).trace.steps.length := by
    unfold evaluateWith
    simp only [DerivationTrace.append, List.length_append]
    omega
  have htim : 2 ≤ (evaluateTimingWith useFocalHouse chart dasha transits query).trace.steps.length := by
    unfold evaluateTimingWith
    simp only [List.length_append, List.length_cons, List.length_nil]
    omega
  omega

/-- Every default pipeline evaluation emits a non-empty `DerivationTrace`. -/
theorem evaluate_trace_nonempty (chart : ChartSnapshot) (dasha : DashaState)
    (transits : TransitSnapshot) (query : Query) :
    (evaluate chart dasha transits query).trace.steps ≠ [] :=
  evaluateWith_trace_nonempty "default" bavOffsets (citationBavBJ .moon) citationSav
    false chart dasha transits query

/-- Strictness monotonicity (parameterized over `useFocalHouse`): whenever `doubleTransit` triggers,
    `eitherSlowPlanet` also triggers. -/
theorem double_transit_implies_either_with (useFocalHouse : Bool)
    (chart : ChartSnapshot) (dasha : DashaState)
    (transits : TransitSnapshot) (query : Query)
    (hDouble : (evaluateTimingWith useFocalHouse
                  { chart with config := { chart.config with transitRule := .doubleTransit } }
                  dasha transits query).isActive = true) :
    (evaluateTimingWith useFocalHouse
      { chart with config := { chart.config with transitRule := .eitherSlowPlanet } }
      dasha transits query).isActive = true := by
  unfold evaluateTimingWith at hDouble ⊢
  simp only [Bool.and_eq_true] at hDouble ⊢
  exact ⟨hDouble.1, by simp only [Bool.or_eq_true]; exact Or.inl hDouble.2.1⟩

/-- Backward-compatible corollary for `evaluateTiming`. -/
theorem double_transit_implies_either (chart : ChartSnapshot) (dasha : DashaState)
    (transits : TransitSnapshot) (query : Query)
    (hDouble : (evaluateTiming { chart with config := { chart.config with transitRule := .doubleTransit } }
                  dasha transits query).isActive = true) :
    (evaluateTiming { chart with config := { chart.config with transitRule := .eitherSlowPlanet } }
      dasha transits query).isActive = true :=
  double_transit_implies_either_with false chart dasha transits query hDouble

/-- Under `doubleTransit` (for any `useFocalHouse`), `transitActive = true` requires BOTH Saturn
    and Jupiter to trigger. -/
theorem double_transit_requires_both_with (useFocalHouse : Bool)
    (chart : ChartSnapshot) (dasha : DashaState)
    (transits : TransitSnapshot) (query : Query)
    (hDouble : (evaluateTimingWith useFocalHouse
                  { chart with config := { chart.config with transitRule := .doubleTransit } }
                  dasha transits query).transitActive = true) :
    let res := evaluateTimingWith useFocalHouse
                 { chart with config := { chart.config with transitRule := .doubleTransit } }
                 dasha transits query
    .saturn ∈ res.activeTransitTriggers ∧ .jupiter ∈ res.activeTransitTriggers := by
  unfold evaluateTimingWith at hDouble ⊢
  simp only [Bool.and_eq_true] at hDouble
  rw [List.map_map] at hDouble
  exact ⟨by simp [hDouble.1], by simp [hDouble.2]⟩

/-- Backward-compatible corollary for `evaluateTiming`. -/
theorem double_transit_requires_both (chart : ChartSnapshot) (dasha : DashaState)
    (transits : TransitSnapshot) (query : Query)
    (hDouble : (evaluateTiming { chart with config := { chart.config with transitRule := .doubleTransit } }
                  dasha transits query).transitActive = true) :
    let res := evaluateTiming { chart with config := { chart.config with transitRule := .doubleTransit } }
                 dasha transits query
    .saturn ∈ res.activeTransitTriggers ∧ .jupiter ∈ res.activeTransitTriggers :=
  double_transit_requires_both_with false chart dasha transits query hDouble

end TheoryOfLight.Proofs.Engine
