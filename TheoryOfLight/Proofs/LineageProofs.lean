import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Chart
import TheoryOfLight.Rules.Ashtakavarga
import TheoryOfLight.Engine.Timing
import TheoryOfLight.Lineages.Spec
import TheoryOfLight.Lineages.Diff

/-!
# Universal Lineage & Conservation Proofs

Kernel-verified theorems (zero `sorry`, zero `native_decide`) guaranteeing:
1. **Parameterized `SAV = 337` conservation** for **ALL three** classical BAV recensions
   (`bavOffsetsBJ`, `bavOffsetsPhaladeepika`, `bavOffsetsBphs`) on **every** valid chart!
2. **Exact cell-diff counts** across the 56-cell matrix:
   - `BJ` vs `PD`: **exactly 2 cells** (`Moon←Jupiter`, `Venus←Mars`)
   - `PD` vs `BPHS`: **exactly 2 cells** (`Moon←Moon`, `Moon←Mars`)
   - `BJ` vs `BPHS`: **exactly 4 cells** (all 3 zero-sum swaps!)
3. **B.V. Raman worked-chart regression** across all 3 recensions (verifying exact ±1 shifts).
4. **Registry soundness:** `allLineages` has unique IDs and every pack resolves via `lookupLineage`.
5. **K.N. Rao invariants:** uses `doubleTransit`, `useFocalHouseForTiming`, `chara7`, and strict no-node-aspect policy.
6. **Diff reflexivity:** `diffLineages [spec, spec]` reports **zero divergences** on *every* chart, Dasha, transit, and query!
-/

namespace TheoryOfLight.Proofs.Lineage

open TheoryOfLight.Core
open TheoryOfLight.Rules.Ashtakavarga
open TheoryOfLight.Engine.Timing
open TheoryOfLight.Lineages
open TheoryOfLight.Lineages.Diff

private theorem sumMap_foldl_shift {α : Type} (xs : List α) (f : α → Nat) (init : Nat) :
    xs.foldl (fun acc x => acc + f x) init = init + sumMap xs f := by
  unfold sumMap
  induction xs generalizing init with
  | nil => simp
  | cons x xs ih =>
    simp [List.foldl]
    rw [ih (init + f x), ih (f x)]
    omega

private theorem sumMap_cons {α : Type} (x : α) (xs : List α) (f : α → Nat) :
    sumMap (x :: xs) f = f x + sumMap xs f := by
  unfold sumMap
  simp only [List.foldl, Nat.zero_add]
  exact sumMap_foldl_shift xs f (f x)

private theorem sumMap_zero {α : Type} (xs : List α) :
    sumMap xs (fun _ => 0) = 0 := by
  induction xs with
  | nil => rfl
  | cons x xs ih => rw [sumMap_cons, ih]

private theorem sumMap_add {α : Type} (xs : List α) (f g : α → Nat) :
    sumMap xs (fun x => f x + g x) = sumMap xs f + sumMap xs g := by
  induction xs with
  | nil => rfl
  | cons x xs ih => rw [sumMap_cons, sumMap_cons, sumMap_cons, ih]; omega

private theorem sumMap_comm {α β : Type} (xs : List α) (ys : List β) (f : α → β → Nat) :
    sumMap xs (fun x => sumMap ys (fun y => f x y)) =
    sumMap ys (fun y => sumMap xs (fun x => f x y)) := by
  induction xs with
  | nil =>
    change 0 = sumMap ys (fun _ => 0)
    exact (sumMap_zero ys).symm
  | cons x xs ih =>
    rw [sumMap_cons, ih, ← sumMap_add]
    congr 1; funext y
    exact (sumMap_cons x xs (fun a => f a y)).symm

/-- Universal BAV conservation theorem parameterized over *any* verified `BavTable`. -/
theorem chart_bav_total_exact_with (table : BavTable)
    (hRow : ∀ (origin : Rashi) (p : SaptaGraha) (c : Contributor),
      sumMap Rashi.all (fun r => if (table p c).contains (houseOffset origin r) then 1 else 0)
      = (table p c).length)
    (hTot : ∀ p : SaptaGraha, bavTableTotalWith table p = expectedBavTotal p)
    (chart : ChartSnapshot) (p : SaptaGraha) :
    bavChartTotalWith table chart p = expectedBavTotal p := by
  unfold bavChartTotalWith bavScoreWith
  rw [sumMap_comm]
  have heq : sumMap Contributor.all (fun c => sumMap Rashi.all (fun r => contributorBinduWith table chart p c r))
           = sumMap Contributor.all (fun c => (table p c).length) := by
    congr 1; funext c
    exact hRow (chart.contributorSign c) p c
  rw [heq]
  exact hTot p

/-- Universal **SAV = 337** theorem parameterized over *any* verified `BavTable`. -/
theorem chart_sav_total_eq_337_with (table : BavTable)
    (hRow : ∀ (origin : Rashi) (p : SaptaGraha) (c : Contributor),
      sumMap Rashi.all (fun r => if (table p c).contains (houseOffset origin r) then 1 else 0)
      = (table p c).length)
    (hTot : ∀ p : SaptaGraha, bavTableTotalWith table p = expectedBavTotal p)
    (chart : ChartSnapshot) :
    savChartTotalWith table chart = 337 := by
  unfold savChartTotalWith savScoreWith
  rw [sumMap_comm]
  have heq : sumMap SaptaGraha.all (fun p => sumMap Rashi.all (fun r => bavScoreWith table chart p r))
           = sumMap SaptaGraha.all expectedBavTotal := by
    congr 1; funext p
    exact chart_bav_total_exact_with table hRow hTot chart p
  rw [heq]
  rfl

-- Helper: prove single-cell rotation sum once via `decide` on the 3 recensions.
private theorem row_sum_bj (origin : Rashi) (p : SaptaGraha) (c : Contributor) :
    sumMap Rashi.all (fun r => if (bavOffsetsBJ p c).contains (houseOffset origin r) then 1 else 0)
    = (bavOffsetsBJ p c).length := by
  cases origin <;> cases p <;> cases c with
  | lagna => decide
  | planet g => cases g <;> decide

private theorem row_sum_pd (origin : Rashi) (p : SaptaGraha) (c : Contributor) :
    sumMap Rashi.all (fun r => if (bavOffsetsPhaladeepika p c).contains (houseOffset origin r) then 1 else 0)
    = (bavOffsetsPhaladeepika p c).length := by
  cases origin <;> cases p <;> cases c with
  | lagna => decide
  | planet g => cases g <;> decide

private theorem row_sum_bphs (origin : Rashi) (p : SaptaGraha) (c : Contributor) :
    sumMap Rashi.all (fun r => if (bavOffsetsBphs p c).contains (houseOffset origin r) then 1 else 0)
    = (bavOffsetsBphs p c).length := by
  cases origin <;> cases p <;> cases c with
  | lagna => decide
  | planet g => cases g <;> decide

theorem pd_bav_totals_exact (p : SaptaGraha) :
    bavTableTotalWith bavOffsetsPhaladeepika p = expectedBavTotal p := by
  cases p <;> decide

theorem bphs_bav_totals_exact (p : SaptaGraha) :
    bavTableTotalWith bavOffsetsBphs p = expectedBavTotal p := by
  cases p <;> decide

theorem bj_bav_totals_exact (p : SaptaGraha) :
    bavTableTotalWith bavOffsetsBJ p = expectedBavTotal p := by
  cases p <;> decide

theorem pd_sav_total_eq_337 (chart : ChartSnapshot) :
    savChartTotalWith bavOffsetsPhaladeepika chart = 337 :=
  chart_sav_total_eq_337_with bavOffsetsPhaladeepika row_sum_pd pd_bav_totals_exact chart

theorem bphs_sav_total_eq_337 (chart : ChartSnapshot) :
    savChartTotalWith bavOffsetsBphs chart = 337 :=
  chart_sav_total_eq_337_with bavOffsetsBphs row_sum_bphs bphs_bav_totals_exact chart

theorem bj_bavOffsets_nodup (p : SaptaGraha) (c : Contributor) :
    (bavOffsetsBJ p c).Nodup := by
  cases p <;> cases c with
  | lagna => decide
  | planet g => cases g <;> decide

theorem pd_bavOffsets_nodup (p : SaptaGraha) (c : Contributor) :
    (bavOffsetsPhaladeepika p c).Nodup := by
  cases p <;> cases c with
  | lagna => decide
  | planet g => cases g <;> decide

theorem bphs_bavOffsets_nodup (p : SaptaGraha) (c : Contributor) :
    (bavOffsetsBphs p c).Nodup := by
  cases p <;> cases c with
  | lagna => decide
  | planet g => cases g <;> decide

private theorem sumMap_le_mul {α : Type} (xs : List α) (f : α → Nat) (k : Nat)
    (h : ∀ x ∈ xs, f x ≤ k) :
    sumMap xs f ≤ xs.length * k := by
  induction xs with
  | nil => simp [sumMap]
  | cons x xs ih =>
    rw [sumMap_cons]
    have hx : f x ≤ k := h x (by simp)
    have hxs : sumMap xs f ≤ xs.length * k := ih (fun a ha => h a (by simp [ha]))
    simp only [List.length_cons]
    rw [Nat.add_mul, Nat.one_mul]
    omega

/-- Every sign receives between 0 and 8 Bindus for *any* `BavTable` (since `contributorBinduWith ≤ 1`). -/
theorem bav_score_le_8_with (table : BavTable) (chart : ChartSnapshot)
    (p : SaptaGraha) (sign : Rashi) :
    bavScoreWith table chart p sign ≤ 8 := by
  unfold bavScoreWith
  have hlen : Contributor.all.length * 1 = 8 := rfl
  rw [← hlen]
  exact sumMap_le_mul Contributor.all (fun c => contributorBinduWith table chart p c sign) 1 (by
    intro c _
    dsimp [contributorBinduWith]
    split <;> omega)

/-- Every sign receives between 0 and 56 Bindus in SAV for *any* `BavTable`. -/
theorem sav_score_le_56_with (table : BavTable) (chart : ChartSnapshot) (sign : Rashi) :
    savScoreWith table chart sign ≤ 56 := by
  unfold savScoreWith
  have hlen : SaptaGraha.all.length * 8 = 56 := rfl
  rw [← hlen]
  exact sumMap_le_mul SaptaGraha.all (fun p => bavScoreWith table chart p sign) 8 (by
    intro p _
    exact bav_score_le_8_with table chart p sign)

/-- Every lineage pack registered in `allLineages` conserves `SAV = 337` universally. -/
theorem all_lineages_conserve_337 (spec : LineageSpec) (hmem : spec ∈ allLineages)
    (chart : ChartSnapshot) :
    savChartTotalWith spec.bavTable chart = 337 := by
  simp [allLineages] at hmem
  rcases hmem with rfl | rfl | rfl | rfl
  · exact bphs_sav_total_eq_337 chart
  · exact bphs_sav_total_eq_337 chart
  · exact chart_sav_total_eq_337_with bavOffsetsBJ row_sum_bj bj_bav_totals_exact chart
  · exact pd_sav_total_eq_337 chart

/-! ## Exact 56-Cell Diff Counts Between Classical Recensions -/

private def countDiffCells (t1 t2 : BavTable) : Nat :=
  (SaptaGraha.all.flatMap (fun p =>
    Contributor.all.filter (fun c => t1 p c != t2 p c))).length

theorem bj_vs_pd_diff_exact_2 :
    countDiffCells bavOffsetsBJ bavOffsetsPhaladeepika = 2 := by decide

theorem pd_vs_bphs_diff_exact_2 :
    countDiffCells bavOffsetsPhaladeepika bavOffsetsBphs = 2 := by decide

theorem bj_vs_bphs_diff_exact_4 :
    countDiffCells bavOffsetsBJ bavOffsetsBphs = 4 := by decide

/-! ## B.V. Raman Chart Across All 3 Recensions -/

private def midSign (r : Rashi) : Arcsec :=
  ⟨r.toFin.val * rashiArcsec + 3600, by
    have hr : r.toFin.val < 12 := r.toFin.isLt
    unfold rashiArcsec fullCircleArcsec; omega⟩

private def ramanFixture : ChartSnapshot := {
  chartId  := "raman_lineage_check"
  config   := {
    school := .parashari, bphsEdition := .santhanam1984, ayanamsa := .raman,
    karakaScheme := .sthira, drishtiModel := .grahaDrishti, nodeType := .mean
  }
  lagnaLon := midSign .aquarius
  longitudes := fun
    | .sun => midSign .cancer | .moon => midSign .taurus | .mars => midSign .leo
    | .mercury => midSign .leo | .jupiter => midSign .scorpio | .venus => midSign .leo
    | .saturn => midSign .taurus | .rahu => midSign .pisces | .ketu => midSign .virgo
}

theorem bj_raman_sav_all_12 :
    Rashi.all.map (savScoreWith bavOffsetsBJ ramanFixture) =
      [29, 33, 33, 28, 23, 27, 28, 24, 30, 25, 26, 31] := by decide

theorem pd_raman_sav_all_12 :
    Rashi.all.map (savScoreWith bavOffsetsPhaladeepika ramanFixture) =
      [29, 33, 33, 28, 23, 27, 27, 25, 30, 25, 26, 31] := by decide

theorem bphs_raman_sav_all_12 :
    Rashi.all.map (savScoreWith bavOffsetsBphs ramanFixture) =
      [28, 33, 33, 28, 23, 27, 27, 25, 30, 26, 26, 31] := by decide

-- Per-sign Moon & Venus BAV recension theorems (catch Sagittarius +1/-1 SAV cancellation!).
theorem bj_raman_moon_bav_all_12 :
    Rashi.all.map (bavScoreWith bavOffsetsBJ ramanFixture .moon) =
      [4, 6, 4, 3, 2, 4, 6, 5, 5, 2, 5, 3] := by decide

theorem pd_raman_moon_bav_all_12 :
    Rashi.all.map (bavScoreWith bavOffsetsPhaladeepika ramanFixture .moon) =
      [4, 6, 4, 3, 2, 4, 5, 5, 6, 2, 5, 3] := by decide

theorem bphs_raman_moon_bav_all_12 :
    Rashi.all.map (bavScoreWith bavOffsetsBphs ramanFixture .moon) =
      [3, 6, 4, 3, 2, 4, 5, 5, 6, 3, 5, 3] := by decide

theorem bj_raman_venus_bav_all_12 :
    Rashi.all.map (bavScoreWith bavOffsetsBJ ramanFixture .venus) =
      [5, 4, 7, 4, 4, 5, 4, 1, 6, 4, 3, 5] := by decide

theorem pd_raman_venus_bav_all_12 :
    Rashi.all.map (bavScoreWith bavOffsetsPhaladeepika ramanFixture .venus) =
      [5, 4, 7, 4, 4, 5, 4, 2, 5, 4, 3, 5] := by decide

theorem bphs_raman_venus_bav_all_12 :
    Rashi.all.map (bavScoreWith bavOffsetsBphs ramanFixture .venus) =
      [5, 4, 7, 4, 4, 5, 4, 2, 5, 4, 3, 5] := by decide

/-! ## Registry, K.N. Rao Policy, Focal House & Diff Reflexivity Theorems -/

theorem allLineages_ids_nodup :
    (allLineages.map (·.id)).Nodup := by decide

theorem lookupLineage_finds_all :
    allLineages.all (fun s => (lookupLineage s.id).isSome) = true := by decide

private theorem nodup_append_singleton {α : Type} (xs : List α) (x : α)
    (hxs : xs.Nodup) (hx : x ∉ xs) : (xs ++ [x]).Nodup := by
  induction xs with
  | nil => simp
  | cons y ys ih =>
    rw [List.cons_append, List.nodup_cons]
    simp only [List.nodup_cons, List.mem_cons] at hxs hx
    refine ⟨?_, ih hxs.2 (fun h => hx (Or.inr h))⟩
    intro hmem
    rcases List.mem_append.mp hmem with hy | hy
    · exact hxs.1 hy
    · simp only [List.mem_singleton] at hy
      exact hx (Or.inl hy.symm)

private theorem nodup_rev {α : Type} (xs : List α) (h : xs.Nodup) : xs.reverse.Nodup := by
  induction xs with
  | nil => simp
  | cons x xs ih =>
    simp only [List.nodup_cons] at h
    rw [List.reverse_cons]
    exact nodup_append_singleton xs.reverse x (ih h.2) (by simpa [List.mem_reverse] using h.1)

private theorem dedupCitations_go_nodup (seen acc xs : List SourceCitation)
    (hacc : acc.Nodup) (hsub : ∀ x ∈ acc, x ∈ seen) :
    (dedupCitations.go seen acc xs).Nodup := by
  induction xs generalizing seen acc with
  | nil =>
    unfold dedupCitations.go
    exact nodup_rev acc hacc
  | cons c cs ih =>
    unfold dedupCitations.go
    split
    · exact ih seen acc hacc hsub
    · next hnc =>
      have hnot_seen : c ∉ seen := by
        intro hc
        exact hnc (List.any_eq_true.mpr ⟨c, hc, decide_eq_true rfl⟩)
      have hnot_acc : c ∉ acc := fun ha => hnot_seen (hsub c ha)
      apply ih (c :: seen) (c :: acc) (List.nodup_cons.mpr ⟨hnot_acc, hacc⟩)
      intro x hx
      rcases List.mem_cons.mp hx with rfl | hx'
      · exact List.mem_cons_self
      · exact List.mem_cons_of_mem c (hsub x hx')

private theorem dedupCitations_go_nonempty (seen acc xs : List SourceCitation)
    (h : acc ≠ [] ∨ (∃ x ∈ xs, x ∉ seen)) :
    dedupCitations.go seen acc xs ≠ [] := by
  induction xs generalizing seen acc with
  | nil =>
    rcases h with hacc | ⟨_, hm, _⟩
    · simp [dedupCitations.go, hacc]
    · cases hm
  | cons c cs ih =>
    unfold dedupCitations.go
    split
    · next hany =>
      rcases List.any_eq_true.mp hany with ⟨y, hy, hyeq⟩
      have hc : c ∈ seen := of_decide_eq_true hyeq ▸ hy
      apply ih seen acc
      rcases h with hacc | ⟨x, hx, hxs⟩
      · left; exact hacc
      · rcases List.mem_cons.mp hx with rfl | hx'
        · exact absurd hc hxs
        · right; exact ⟨x, hx', hxs⟩
    · apply ih (c :: seen) (c :: acc)
      left; simp

theorem allUniqueCitations_nodup :
    allUniqueCitations.Nodup :=
  dedupCitations_go_nodup [] [] _ List.nodup_nil (fun _ h => by cases h)

theorem allUniqueCitations_nonempty :
    allUniqueCitations ≠ [] :=
  dedupCitations_go_nonempty [] [] _
    (Or.inr ⟨TheoryOfLight.Rules.Parashari.citationLordship, by simp, by simp⟩)

theorem kn_rao_policy_accurate :
    knRaoParashari.defaultTransitRule = .doubleTransit ∧
    knRaoParashari.useFocalHouseForTiming = true ∧
    knRaoParashari.defaultKarakaScheme = .chara7 ∧
    knRaoParashari.defaultNodeAspects = false := ⟨rfl, rfl, rfl, rfl⟩

theorem focal_house_narrows_timing (q : Query) (fh : Bhava) (h : q.focalHouse = some fh) :
    q.timingHouses true = [fh] := by
  simp [Query.timingHouses, h]

theorem focal_house_fallback_when_none (q : Query) (h : q.focalHouse = none) :
    q.timingHouses true = q.primaryHouses := by
  simp [Query.timingHouses, h]

/-- When `useFocalHouse = true` and `query.focalHouse = some fh`, `evaluateTimingWith` uses `[fh]`. -/
theorem evaluateTimingWith_uses_focal_house (chart : ChartSnapshot) (dasha : DashaState)
    (transits : TransitSnapshot) (query : Query) (fh : Bhava)
    (h : query.focalHouse = some fh) :
    (evaluateTimingWith true chart dasha transits query).usedFocalHouse = true ∧
    (evaluateTimingWith true chart dasha transits query).timingHouses = [fh] := by
  simp [evaluateTimingWith, Query.timingHouses, h]
  rfl

/-- `evaluateWithLineage` always preserves the lineage pack ID in its result. -/
theorem evaluateWithLineage_lineageId (spec : LineageSpec) (chart : ChartSnapshot)
    (dasha : DashaState) (transits : TransitSnapshot) (query : Query) :
    (evaluateWithLineage spec chart dasha transits query).lineageId = spec.id := by
  unfold evaluateWithLineage
  dsimp only
  split <;> rfl

/-- `allAgree = true` if and only if the `divergences` list is empty. -/
theorem diffLineages_allAgree_iff_empty (specs : List LineageSpec) (chart : ChartSnapshot)
    (dasha : DashaState) (transits : TransitSnapshot) (query : Query) :
    (diffLineages specs chart dasha transits query).allAgree = true ↔
    (diffLineages specs chart dasha transits query).divergences = [] := by
  simp [diffLineages]

/-- Diffing any lineage pack against itself produces zero divergences on *every* input. -/
theorem diffLineages_self_no_divergence (spec : LineageSpec) (chart : ChartSnapshot)
    (dasha : DashaState) (transits : TransitSnapshot) (query : Query) :
    (diffLineages [spec, spec] chart dasha transits query).allAgree = true ∧
    (diffLineages [spec, spec] chart dasha transits query).divergences = [] := by
  simp [diffLineages, TheoryOfLight.Lineages.Diff.checkDim,
        TheoryOfLight.Lineages.Diff.allEqualStr]

end TheoryOfLight.Proofs.Lineage
