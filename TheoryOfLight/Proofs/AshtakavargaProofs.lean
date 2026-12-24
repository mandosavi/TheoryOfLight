import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Chart
import TheoryOfLight.Rules.Ashtakavarga

/-!
# Ashtakavarga Conservation Proofs (*BPHS*, Santhanam 1984)

Kernel-verified theorems (zero `sorry`, zero `native_decide`):
1. Every planet's static BAV table has exact classical Bindu sum
   (Sun=48, Moon=49, Mars=39, Mercury=54, Jupiter=56, Venus=52, Saturn=39).
2. The static SAV grand total equals **337**.
3. Every BAV offset list is duplicate-free (`Nodup`), and every sign receives `0..8` Bindus.
4. **Universal Chart Conservation Theorem:**
   For *every* valid `ChartSnapshot`, `bavChartTotal chart p = expectedBavTotal p`
   and **`savChartTotal chart = 337`**.
-/

namespace TheoryOfLight.Proofs.Ashtakavarga

open TheoryOfLight.Core
open TheoryOfLight.Rules.Ashtakavarga

theorem bav_table_sum_exact (p : SaptaGraha) :
    bavTableTotal p = expectedBavTotal p := by
  cases p <;> rfl

theorem sav_table_sum_eq_337 : savTableTotal = 337 := rfl

theorem bavOffsets_nodup (p : SaptaGraha) (c : Contributor) :
    (bavOffsets p c).Nodup := by
  cases p <;> cases c with
  | lagna => decide
  | planet g => cases g <;> decide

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
  | cons x xs ih =>
    rw [sumMap_cons, ih]

private theorem sumMap_add {α : Type} (xs : List α) (f g : α → Nat) :
    sumMap xs (fun x => f x + g x) = sumMap xs f + sumMap xs g := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    rw [sumMap_cons, sumMap_cons, sumMap_cons, ih]
    omega

private theorem sumMap_comm {α β : Type} (xs : List α) (ys : List β) (f : α → β → Nat) :
    sumMap xs (fun x => sumMap ys (fun y => f x y)) =
    sumMap ys (fun y => sumMap xs (fun x => f x y)) := by
  induction xs with
  | nil =>
    change 0 = sumMap ys (fun _ => 0)
    exact (sumMap_zero ys).symm
  | cons x xs ih =>
    rw [sumMap_cons, ih, ← sumMap_add]
    congr 1
    funext y
    exact (sumMap_cons x xs (fun a => f a y)).symm

private theorem sumMap_contributor_le_len (xs : List Contributor) (f : Contributor → Nat)
    (h : ∀ c ∈ xs, f c ≤ 1) :
    sumMap xs f ≤ xs.length := by
  induction xs with
  | nil => simp [sumMap]
  | cons x xs ih =>
    have hstep : sumMap (x :: xs) f = f x + sumMap xs f := by
      simp [sumMap, List.foldl]
      exact sumMap_foldl_shift xs f (f x)
    rw [hstep]
    have hx : f x ≤ 1 := h x (by simp)
    have hxs : sumMap xs f ≤ xs.length := ih (fun c hc => h c (by simp [hc]))
    simp
    omega

/-- Every sign receives between 0 and 8 Bindus in any planet's Bhinnashtakavarga. -/
theorem bav_score_le_8 (chart : ChartSnapshot) (p : SaptaGraha) (sign : Rashi) :
    bavScore chart p sign ≤ 8 := by
  unfold bavScore
  have h := sumMap_contributor_le_len Contributor.all
    (fun c => contributorBindu chart p c sign)
    (by
      intro c _
      dsimp [contributorBindu, contributorBinduWith]
      split <;> omega)
  exact h

/-- For a fixed origin sign, the Bindus contributed across all 12 signs equal the offset list length. -/
private theorem sum_contains_eq_length (origin : Rashi) (p : SaptaGraha) (c : Contributor) :
    sumMap Rashi.all (fun r => if (bavOffsets p c).contains (houseOffset origin r) then 1 else 0)
    = (bavOffsets p c).length := by
  cases origin <;> cases p <;> cases c with
  | lagna => decide
  | planet g => cases g <;> decide

/-- Universal per-planet BAV conservation theorem for *every* valid chart snapshot. -/
theorem chart_bav_total_exact (chart : ChartSnapshot) (p : SaptaGraha) :
    bavChartTotal chart p = expectedBavTotal p := by
  unfold bavChartTotal bavChartTotalWith bavScoreWith
  rw [sumMap_comm]
  have heq : sumMap Contributor.all (fun c => sumMap Rashi.all (fun r => contributorBinduWith bavOffsets chart p c r))
           = sumMap Contributor.all (fun c => (bavOffsets p c).length) := by
    congr 1
    funext c
    unfold contributorBinduWith
    exact sum_contains_eq_length (chart.contributorSign c) p c
  rw [heq]
  exact bav_table_sum_exact p

/-- Every sign receives between 0 and 56 Bindus in any chart's Sarvashtakavarga. -/
theorem sav_score_le_56 (chart : ChartSnapshot) (sign : Rashi) :
    savScore chart sign ≤ 56 := by
  unfold savScore
  have hle : ∀ (xs : List SaptaGraha),
      sumMap xs (fun p => bavScore chart p sign) ≤ xs.length * 8 := by
    intro xs
    induction xs with
    | nil => simp [sumMap]
    | cons p ps ih =>
      rw [sumMap_cons]
      have hp := bav_score_le_8 chart p sign
      simp [Nat.succ_mul]
      omega
  have h56 : SaptaGraha.all.length * 8 = 56 := rfl
  rw [← h56]
  exact hle SaptaGraha.all

/-- Universal Sarvashtakavarga conservation theorem: **SAV always sums to 337** for every chart! -/
theorem chart_sav_total_eq_337 (chart : ChartSnapshot) :
    savChartTotal chart = 337 := by
  unfold savChartTotal savChartTotalWith savScoreWith
  rw [sumMap_comm]
  have heq : sumMap SaptaGraha.all (fun p => sumMap Rashi.all (fun r => bavScoreWith bavOffsets chart p r))
           = sumMap SaptaGraha.all expectedBavTotal := by
    congr 1
    funext p
    exact chart_bav_total_exact chart p
  rw [heq]
  rfl

end TheoryOfLight.Proofs.Ashtakavarga
