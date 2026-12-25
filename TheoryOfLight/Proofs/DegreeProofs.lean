import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Chart
import TheoryOfLight.Core.Outcome
import TheoryOfLight.Rules.Parashari
import TheoryOfLight.Rules.Degrees

/-!
# Degree-Dependent Classical Rule Proofs (*BPHS* Ch. 3, Ch. 6, Ch. 32 & *Surya Siddhanta*)

Kernel-verified universal invariants (zero `sorry`, zero `native_decide`):
1. `circularDistance_self`, `circularDistance_symm`, `circularDistance_le_half_circle`,
   and `circularDistance_eq_zero_iff`.
2. `navamsha_eq_pada_mod_12` — *BPHS* Ch. 6 v. 12 movable/fixed/dual rule equals continuous
   `Arcsec / 12000 mod 12` for **every** `Arcsec` longitude!
3. `dashamsha_odd_first_slice_self`, `dashamsha_even_first_slice_ninth`,
   `dashamsha_boundary_samples`, `dashamsha_taurus_17_is_gemini` & `navamsha_textbook_samples`.
4. `deep_exaltation_matches_parashari`, `deep_debilitation_is_opposite_exaltation`,
   and `distFromDeepExaltation_self_zero`.
5. `sun_never_combust`, `combustion_retro_tighter_mer_ven`, `isCombust_retro_implies_direct`,
   and `combustion_wraparound_aries_pisces`.
6. Universal sorting & tie-detection soundness/completeness: `sortDesc_length`, `sortDesc_mem`,
   `sortDesc_pairwise`, `findTieGroups_ne_nil_of_dup`, `findTieGroups_eq_nil_iff`,
   `chara7_value_degrees_nodup`, `chara8_value_degrees_nodup`, `chara7_length_7`,
   `chara8_length_8`, `chara_sthira_is_undefined`, `chara_rahu_bounds`,
   `chara7_tie_is_conflict`, and full 8-role `chara8_rahu_reversal_all_8`.
-/

namespace TheoryOfLight.Proofs.Degrees

open TheoryOfLight.Core
open TheoryOfLight.Rules.Parashari
open TheoryOfLight.Rules.Degrees

theorem circularDistance_self (a : Arcsec) :
    circularDistanceArcsec a a = 0 := by
  unfold circularDistanceArcsec fullCircleArcsec
  simp

theorem circularDistance_symm (a b : Arcsec) :
    circularDistanceArcsec a b = circularDistanceArcsec b a := by
  unfold circularDistanceArcsec
  by_cases hab : a.val ≥ b.val
  · by_cases hba : b.val ≥ a.val
    · have heq : a.val = b.val := by omega
      simp [heq]
    · simp [hab, hba]
  · have hba : b.val ≥ a.val := by omega
    simp [hab, hba]

theorem circularDistance_le_half_circle (a b : Arcsec) :
    circularDistanceArcsec a b ≤ 648000 := by
  unfold circularDistanceArcsec fullCircleArcsec
  have ha := a.lt_full
  have hb := b.lt_full
  unfold fullCircleArcsec at ha hb
  dsimp only
  split <;> split <;> omega

theorem circularDistance_eq_zero_iff (a b : Arcsec) :
    circularDistanceArcsec a b = 0 ↔ a = b := by
  constructor
  · intro h
    unfold circularDistanceArcsec fullCircleArcsec at h
    have ha := a.lt_full
    have hb := b.lt_full
    unfold fullCircleArcsec at ha hb
    dsimp only at h
    have hval : a.val = b.val := by
      split at h <;> split at h <;> omega
    cases a; cases b
    simp only at hval
    subst hval
    rfl
  · intro h; subst h; exact circularDistance_self a

private theorem rashi_toFin_val_ofFin (i : Fin 12) : (Rashi.ofFin i).toFin.val = i.val := by
  match i with
  | ⟨0, _⟩ | ⟨1, _⟩ | ⟨2, _⟩ | ⟨3, _⟩ | ⟨4, _⟩ | ⟨5, _⟩
  | ⟨6, _⟩ | ⟨7, _⟩ | ⟨8, _⟩ | ⟨9, _⟩ | ⟨10, _⟩ | ⟨11, _⟩ => rfl

/-- Universal equivalence: *BPHS* Ch. 6 v. 12 movable/fixed/dual **D-9 Navamsha** equals
    continuous `(a.val / 12000) % 12` for **every** valid `Arcsec` longitude. -/
theorem navamsha_eq_pada_mod_12 (a : Arcsec) :
    navamshaSign a = Rashi.ofFin ⟨(a.val / padaArcsec) % 12, Nat.mod_lt _ (by decide)⟩ := by
  unfold navamshaSign Arcsec.rashiOf degInSignArcsec signModality
  have ha := a.lt_full
  unfold fullCircleArcsec at ha
  unfold rashiArcsec padaArcsec
  have hr_eq : a.val / 108000 = (a.val / 12000) / 9 := by omega
  have hmod12 : a.val / 108000 < 12 := by omega
  have hslice_eq : (a.val % 108000) / 12000 = (a.val / 12000) % 9 := by omega
  have hrt : (Rashi.ofFin ⟨(a.val / 108000) % 12, Nat.mod_lt _ (by decide)⟩).toFin.val = a.val / 108000 := by
    rw [rashi_toFin_val_ofFin]
    exact Nat.mod_eq_of_lt hmod12
  dsimp only
  congr 1
  apply Fin.ext
  dsimp only
  rw [hrt, hr_eq, hslice_eq]
  have hlt3 : (a.val / 12000) / 9 % 3 < 3 := Nat.mod_lt _ (by decide)
  match h : (a.val / 12000) / 9 % 3 with
  | 0 => simp only; omega
  | 1 => simp only; omega
  | 2 => simp only; omega
  | _ + 3 => omega

/-- Universal D-10 Dashamsha (*BPHS* Ch. 6 v. 13): in an odd sign, slice 0 (`0"..10799"`) maps to the sign itself. -/
theorem dashamsha_odd_first_slice_self (a : Arcsec)
    (hodd : isOddSign a.rashiOf = true) (hslice : degInSignArcsec a < dashamshaArcsec) :
    dashamshaSign a = a.rashiOf := by
  unfold dashamshaSign
  simp only [hodd, ↓reduceIte, Nat.div_eq_of_lt hslice]
  have hr := a.rashiOf.toFin.isLt
  have hfin : (⟨(a.rashiOf.toFin.val + 0 + 0) % 12, Nat.mod_lt _ (by decide)⟩ : Fin 12) = a.rashiOf.toFin :=
    Fin.ext (by dsimp only; omega)
  rw [hfin]
  cases a.rashiOf <;> rfl

/-- Universal D-10 Dashamsha (*BPHS* Ch. 6 v. 13): in an even sign, slice 0 (`0"..10799"`) maps to the 9th sign. -/
theorem dashamsha_even_first_slice_ninth (a : Arcsec)
    (heven : isOddSign a.rashiOf = false) (hslice : degInSignArcsec a < dashamshaArcsec) :
    dashamshaSign a = Rashi.ofFin ⟨(a.rashiOf.toFin.val + 8) % 12, Nat.mod_lt _ (by decide)⟩ := by
  unfold dashamshaSign
  simp only [heven, Bool.false_eq_true, ↓reduceIte, Nat.div_eq_of_lt hslice, Nat.add_zero]

/-- Exact D-10 Dashamsha boundary checks: slice borders `0"/10799"/10800"/107999"` and Pisces→Aries wraparound. -/
theorem dashamsha_boundary_samples :
    dashamshaSign ⟨0, by decide⟩ = .aries ∧
    dashamshaSign ⟨10799, by decide⟩ = .aries ∧
    dashamshaSign ⟨10800, by decide⟩ = .taurus ∧
    dashamshaSign ⟨107999, by decide⟩ = .capricorn ∧
    dashamshaSign ⟨3 * 108000, by decide⟩ = .pisces ∧
    dashamshaSign ⟨3 * 108000 + 10800, by decide⟩ = .aries := by decide

/-- Textbook *BPHS* Ch. 6 vv. 13–14 regression: **Taurus 17°00'** (even sign, 6th 3° slice,
    counting from 9th sign Capricorn) → **D-10 Dashamsha = Gemini**. -/
theorem dashamsha_taurus_17_is_gemini :
    dashamshaSign ⟨108000 + 17 * 3600, by decide⟩ = .gemini := by decide

/-- Textbook *BPHS* Ch. 6 v. 12 regression: **Aries 0°00'** is Vargottama (D-1 = D-9 = Aries),
    while **Taurus 1°00'** (B.V. Raman's Moon) is in **Capricorn Navamsha**. -/
theorem navamsha_textbook_samples :
    isVargottama ⟨0, by decide⟩ = true ∧
    navamshaSign ⟨108000 + 3600, by decide⟩ = .capricorn := by decide

/-- Cross-module consistency: deep exaltation/debilitation degrees lie in `Parashari` exaltation/debilitation signs. -/
theorem deep_exaltation_matches_parashari (p : SaptaGraha) :
    (deepExaltationArcsec p).rashiOf = exaltationSign p.toGraha ∧
    (deepDebilitationArcsec p).rashiOf = debilitationSign p.toGraha := by
  cases p <;> decide

/-- Deep debilitation is **exact 180° (648,000")** opposite deep exaltation for all 7 visible planets. -/
theorem deep_debilitation_is_opposite_exaltation (p : SaptaGraha) :
    circularDistanceArcsec (deepExaltationArcsec p) (deepDebilitationArcsec p) = 648000 := by
  cases p <;> decide

/-- Distance from a planet's own deep exaltation degree is always zero. -/
theorem distFromDeepExaltation_self_zero (p : SaptaGraha) :
    distFromDeepExaltation p (deepExaltationArcsec p) = 0 :=
  circularDistance_self _

/-- The Sun can never be combust by itself. -/
theorem sun_never_combust (sunPos planetPos : Arcsec) (retro : Bool) :
    isCombust sunPos planetPos .sun retro = false := rfl

/-- Retrograde combustion orbs are strictly tighter than direct orbs for Mercury (12° < 14°) and Venus (8° < 10°). -/
theorem combustion_retro_tighter_mer_ven :
    (combustionOrbArcsec .mercury true = some (12 * 3600)) ∧
    (combustionOrbArcsec .mercury false = some (14 * 3600)) ∧
    (combustionOrbArcsec .venus true = some (8 * 3600)) ∧
    (combustionOrbArcsec .venus false = some (10 * 3600)) := ⟨rfl, rfl, rfl, rfl⟩

/-- Monotonicity: any planet combust under its retrograde orb is also combust under its direct orb. -/
theorem isCombust_retro_implies_direct (sunPos planetPos : Arcsec) (p : SaptaGraha)
    (h : isCombust sunPos planetPos p true = true) :
    isCombust sunPos planetPos p false = true := by
  cases p
  · cases h
  · exact h
  · exact h
  · simp only [isCombust, combustionOrbArcsec, decide_eq_true_eq] at h ⊢
    exact Nat.le_trans h (by decide)
  · exact h
  · simp only [isCombust, combustionOrbArcsec, decide_eq_true_eq] at h ⊢
    exact Nat.le_trans h (by decide)
  · exact h

/-- Wraparound regression across `0°/360°`: Sun `2° Aries` and Mercury `25° Pisces` are `7°` apart (combust). -/
theorem combustion_wraparound_aries_pisces :
    let sun : Arcsec := ⟨2 * 3600, by decide⟩
    let mer : Arcsec := ⟨11 * 108000 + 25 * 3600, by decide⟩
    circularDistanceArcsec sun mer = 7 * 3600 ∧
    isCombust sun mer .mercury false = true ∧
    isCombust sun mer .mercury true = true := by
  have hd : circularDistanceArcsec ⟨2 * 3600, by decide⟩ ⟨11 * 108000 + 25 * 3600, by decide⟩ = 7 * 3600 := by
    unfold circularDistanceArcsec fullCircleArcsec
    simp
  refine ⟨hd, ?_, ?_⟩
  · unfold isCombust combustionOrbArcsec
    dsimp only; rw [hd]; simp
  · unfold isCombust combustionOrbArcsec
    dsimp only; rw [hd]; simp

/-! ## Universal Sorting, Tie-Detection & Chara Karaka Bounds Proofs -/

private theorem insertDesc_length (e : Graha × Nat) (xs : List (Graha × Nat)) :
    (insertDesc e xs).length = xs.length + 1 := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    unfold insertDesc
    split
    · rfl
    · simp only [List.length_cons, ih]

theorem sortDesc_length (xs : List (Graha × Nat)) :
    (sortDesc xs).length = xs.length := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    simp only [sortDesc, insertDesc_length, List.length_cons, ih]

private theorem mem_insertDesc (e y : Graha × Nat) (xs : List (Graha × Nat)) :
    y ∈ insertDesc e xs ↔ y = e ∨ y ∈ xs := by
  induction xs with
  | nil => simp [insertDesc]
  | cons x xs ih =>
    unfold insertDesc
    split
    · simp [List.mem_cons]
    · simp only [List.mem_cons, ih]
      constructor
      · rintro (rfl | rfl | h) <;> simp [*]
      · rintro (rfl | rfl | h) <;> simp [*]

theorem sortDesc_mem (y : Graha × Nat) (xs : List (Graha × Nat)) :
    y ∈ sortDesc xs ↔ y ∈ xs := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    simp only [sortDesc, mem_insertDesc, ih, List.mem_cons]

private theorem insertDesc_pairwise (e : Graha × Nat) (xs : List (Graha × Nat))
    (hp : xs.Pairwise (fun a b => a.snd ≥ b.snd)) :
    (insertDesc e xs).Pairwise (fun a b => a.snd ≥ b.snd) := by
  induction xs with
  | nil => simp [insertDesc]
  | cons x xs ih =>
    unfold insertDesc
    by_cases hge : e.snd ≥ x.snd
    · simp only [hge, ↓reduceIte, List.pairwise_cons]
      have hx_all : ∀ b ∈ xs, x.snd ≥ b.snd := (List.pairwise_cons.mp hp).1
      refine ⟨?_, (List.pairwise_cons.mp hp).1, (List.pairwise_cons.mp hp).2⟩
      intro b hb
      rcases List.mem_cons.mp hb with rfl | hb'
      · exact hge
      · exact Nat.le_trans (hx_all b hb') hge
    · simp only [hge, ↓reduceIte, List.pairwise_cons]
      have ⟨hx_all, hp_xs⟩ := List.pairwise_cons.mp hp
      refine ⟨?_, ih hp_xs⟩
      intro b hb
      rw [mem_insertDesc] at hb
      rcases hb with rfl | hb'
      · omega
      · exact hx_all b hb'

/-- `sortDesc` always produces a descending-sorted list by effective degree. -/
theorem sortDesc_pairwise (xs : List (Graha × Nat)) :
    (sortDesc xs).Pairwise (fun a b => a.snd ≥ b.snd) := by
  induction xs with
  | nil => simp [sortDesc]
  | cons x xs ih => exact insertDesc_pairwise x (sortDesc xs) ih

/-- On any descending-sorted list, `findTieGroups.go` returns non-empty whenever a tie exists. -/
private theorem findTieGroups_go_ne_nil_of_dup (curDeg : Nat) (curGrp : List Graha)
    (acc : List (Nat × List Graha)) (rs : List (Graha × Nat))
    (hcur : curGrp ≠ [])
    (hhead : ∀ b ∈ rs, curDeg ≥ b.snd)
    (hsorted : rs.Pairwise (fun a b => a.snd ≥ b.snd))
    (hdup : curGrp.length > 1 ∨ acc ≠ [] ∨ (∃ x ∈ rs, x.snd = curDeg) ∨
            (∃ i j : Nat, ∃ hi : i < rs.length, ∃ hj : j < rs.length, i < j ∧ rs[i].snd = rs[j].snd)) :
    findTieGroups.go curDeg curGrp acc rs ≠ [] := by
  induction rs generalizing curDeg curGrp acc with
  | nil =>
    unfold findTieGroups.go
    simp only
    rcases hdup with hlen | hacc | ⟨_, hmem, _⟩ | ⟨_, _, hi, _, _, _⟩
    · simp [hlen]
    · split
      · simp
      · cases acc with
        | nil => exact absurd rfl hacc
        | cons _ _ => simp
    · cases hmem
    · simp at hi
  | cons hd tl ih =>
    unfold findTieGroups.go
    rcases hd with ⟨g, d⟩
    have ⟨hd_tl, hp_tl⟩ := List.pairwise_cons.mp hsorted
    by_cases hdeq : d = curDeg
    · simp only [hdeq, beq_self_eq_true, ↓reduceIte]
      apply ih curDeg (g :: curGrp) acc (by simp)
        (fun b hb => hhead b (List.mem_cons_of_mem _ hb)) hp_tl
      left
      cases curGrp with
      | nil => exact absurd rfl hcur
      | cons _ _ => simp
    · have hbeq : (d == curDeg) = false := by
        cases h : (d == curDeg)
        · rfl
        · exact absurd (eq_of_beq h) hdeq
      simp only [hbeq, Bool.false_eq_true, ↓reduceIte]
      have hd_le : d ≤ curDeg := hhead (g, d) (by simp)
      by_cases hlen : curGrp.length > 1
      · simp only [hlen, ↓reduceIte]
        apply ih d [g] ((curDeg, curGrp.reverse) :: acc) (by simp) hd_tl hp_tl
        right; left; simp
      · simp only [hlen, ↓reduceIte]
        rcases hdup with h1 | hacc | ⟨x, hx, hxd⟩ | ⟨i, j, hi, hj, hij, heq⟩
        · exact absurd h1 hlen
        · apply ih d [g] acc (by simp) hd_tl hp_tl
          right; left; exact hacc
        · rcases List.mem_cons.mp hx with rfl | hxtl
          · exact absurd hxd hdeq
          · have hx_le : x.snd ≤ d := hd_tl x hxtl
            omega
        · apply ih d [g] acc (by simp) hd_tl hp_tl
          cases i with
          | zero =>
            cases j with
            | zero => omega
            | succ j' =>
              have hj' : j' < tl.length := by simpa using hj
              right; right; left
              refine ⟨tl[j'], List.getElem_mem hj', ?_⟩
              simpa using heq.symm
          | succ i' =>
            cases j with
            | zero => omega
            | succ j' =>
              right; right; right
              exact ⟨i', j', by simpa using hi, by simpa using hj, by omega, by simpa using heq⟩

/-- Universal tie-detection soundness: on **any** descending-sorted list with duplicate degrees,
    `findTieGroups` is guaranteed non-empty (so `computeCharaKarakas` returns `.conflict`). -/
theorem findTieGroups_ne_nil_of_dup (sorted : List (Graha × Nat))
    (hsorted : sorted.Pairwise (fun a b => a.snd ≥ b.snd))
    (i j : Nat) (hi : i < sorted.length) (hj : j < sorted.length)
    (hij : i < j) (heq : sorted[i].snd = sorted[j].snd) :
    findTieGroups sorted ≠ [] := by
  cases sorted with
  | nil => simp at hi
  | cons hd tl =>
    rcases hd with ⟨g, d⟩
    have ⟨hd_tl, hp_tl⟩ := List.pairwise_cons.mp hsorted
    unfold findTieGroups
    apply findTieGroups_go_ne_nil_of_dup d [g] [] tl (by simp) hd_tl hp_tl
    cases i with
    | zero =>
      cases j with
      | zero => omega
      | succ j' =>
        have hj' : j' < tl.length := by simpa using hj
        right; right; left
        refine ⟨tl[j'], List.getElem_mem hj', ?_⟩
        simpa using heq.symm
    | succ i' =>
      cases j with
      | zero => omega
      | succ j' =>
        right; right; right
        exact ⟨i', j', by simpa using hi, by simpa using hj, by omega, by simpa using heq⟩

private theorem nodup_of_findTieGroups_nil (xs : List (Graha × Nat))
    (hsorted : xs.Pairwise (fun a b => a.snd ≥ b.snd))
    (hties : findTieGroups xs = []) :
    (xs.map Prod.snd).Nodup := by
  induction xs with
  | nil => simp
  | cons hd tl ih =>
    rcases hd with ⟨g, d⟩
    have ⟨hd_tl, hp_tl⟩ := List.pairwise_cons.mp hsorted
    simp only [List.map_cons, List.nodup_cons]
    refine ⟨?_, ?_⟩
    · intro hmem
      rcases List.mem_map.mp hmem with ⟨x, hx, hxd⟩
      exact absurd hties (by
        unfold findTieGroups
        exact findTieGroups_go_ne_nil_of_dup d [g] [] tl (by simp) hd_tl hp_tl
          (Or.inr (Or.inr (Or.inl ⟨x, hx, hxd⟩))))
    · -- No duplicate inside `tl` either
      have htl_nil : findTieGroups tl = [] := by
        cases htl : tl with
        | nil => rfl
        | cons hd2 tl2 =>
          have h2_tl2 := (List.pairwise_cons.mp (htl ▸ hp_tl)).1
          have hp_tl2 := (List.pairwise_cons.mp (htl ▸ hp_tl)).2
          rcases hd2 with ⟨g2, d2⟩
          by_cases hdeq : d2 = d
          · exfalso
            exact absurd hties (by
              unfold findTieGroups
              rw [htl]; unfold findTieGroups.go
              simp only [hdeq, beq_self_eq_true, ↓reduceIte]
              exact findTieGroups_go_ne_nil_of_dup d [g2, g] [] tl2 (by simp)
                (fun b hb => hdeq ▸ h2_tl2 b hb) hp_tl2 (Or.inl (by simp)))
          · have hbeq : (d2 == d) = false := by
              cases h : (d2 == d)
              · rfl
              · exact absurd (eq_of_beq h) hdeq
            have hstep : findTieGroups ((g, d) :: (g2, d2) :: tl2) = findTieGroups ((g2, d2) :: tl2) := by
              change (if (d2 == d) = true then findTieGroups.go d [g2, g] [] tl2
                      else findTieGroups.go d2 [g2] [] tl2) = findTieGroups.go d2 [g2] [] tl2
              simp [hbeq]
            rw [htl] at hties
            exact hstep ▸ hties
      exact ih hp_tl htl_nil

private theorem findTieGroups_go_eq_nil_of_nodup (curDeg : Nat) (curGrp : List Graha)
    (xs : List (Graha × Nat))
    (hlen : curGrp.length = 1)
    (hnodup : (curDeg :: xs.map Prod.snd).Nodup) :
    findTieGroups.go curDeg curGrp [] xs = [] := by
  induction xs generalizing curDeg curGrp with
  | nil =>
    unfold findTieGroups.go
    have hgt : ¬(curGrp.length > 1) := by omega
    simp [hgt]
  | cons hd tl ih =>
    rcases hd with ⟨g, d⟩
    simp only [List.map_cons, List.nodup_cons, List.mem_cons] at hnodup
    have hne : d ≠ curDeg := fun heq => hnodup.1 (Or.inl heq.symm)
    have hbeq : (d == curDeg) = false := by
      cases h : (d == curDeg)
      · rfl
      · exact absurd (eq_of_beq h) hne
    unfold findTieGroups.go
    have hgt : ¬(curGrp.length > 1) := by omega
    simp only [hbeq, Bool.false_eq_true, ↓reduceIte, hgt]
    exact ih d [g] rfl (List.nodup_cons.mpr ⟨hnodup.2.1, hnodup.2.2⟩)

/-- Complete soundness & completeness of `findTieGroups` on descending-sorted lists:
    no spurious `.conflict` on distinct degrees, and no missed ties on duplicates. -/
theorem findTieGroups_eq_nil_iff (xs : List (Graha × Nat))
    (hsorted : xs.Pairwise (fun a b => a.snd ≥ b.snd)) :
    findTieGroups xs = [] ↔ (xs.map Prod.snd).Nodup := by
  constructor
  · exact nodup_of_findTieGroups_nil xs hsorted
  · intro hnodup
    cases xs with
    | nil => rfl
    | cons hd tl =>
      rcases hd with ⟨g, d⟩
      unfold findTieGroups
      exact findTieGroups_go_eq_nil_of_nodup d [g] tl rfl hnodup

/-- Universal Chara Karaka tie guarantee: if `computeCharaKarakas .chara7` returns `.value xs`,
    then all 7 effective degrees are strictly distinct (`Nodup`). -/
theorem chara7_value_degrees_nodup (chart : ChartSnapshot)
    (xs : List (CharaKarakaRole × Graha × Nat))
    (h : computeCharaKarakas .chara7 chart = .value xs) :
    (xs.map (fun t => t.2.2)).Nodup := by
  unfold computeCharaKarakas at h
  dsimp only at h
  split at h
  · cases h
  · next hne =>
    have hties : findTieGroups
        (sortDesc ([.sun, .moon, .mars, .mercury, .jupiter, .venus, .saturn].map
          (fun g => (g, charaEffectiveDegArcsec chart g)))) = [] := by
      simpa using hne
    have hxs : xs = (charaRoles7.zip
        (sortDesc ([.sun, .moon, .mars, .mercury, .jupiter, .venus, .saturn].map
          (fun g => (g, charaEffectiveDegArcsec chart g))))).map
        (fun (role, (g, d)) => (role, g, d)) := by
      cases h; rfl
    rw [hxs]
    let sorted := sortDesc ([.sun, .moon, .mars, .mercury, .jupiter, .venus, .saturn].map
      (fun g => (g, charaEffectiveDegArcsec chart g)))
    have hlen : sorted.length = 7 := by
      simp [sorted, sortDesc_length]
    have hmap_eq :
        ((charaRoles7.zip sorted).map (fun (role, (g, d)) => (role, g, d))).map (fun t => t.2.2)
        = sorted.map Prod.snd := by
      rw [List.map_map]
      have hzip : ∀ (rs : List CharaKarakaRole) (ls : List (Graha × Nat)),
          rs.length = ls.length →
          (rs.zip ls).map (fun x => x.2.2) = ls.map Prod.snd := by
        intro rs
        induction rs with
        | nil => intro ls hl; cases ls <;> simp at hl ⊢
        | cons r rs ih =>
          intro ls hl
          cases ls with
          | nil => simp at hl
          | cons l ls' =>
            simp only [List.length_cons] at hl
            simp only [List.zip_cons_cons, List.map_cons, ih ls' (by omega)]
      exact hzip charaRoles7 sorted (by simp [charaRoles7, hlen])
    rw [hmap_eq]
    exact nodup_of_findTieGroups_nil sorted (sortDesc_pairwise _) hties

/-- Universal Chara Karaka tie guarantee: if `computeCharaKarakas .chara8` returns `.value xs`,
    then all 8 effective degrees (including reversed Rahu) are strictly distinct (`Nodup`). -/
theorem chara8_value_degrees_nodup (chart : ChartSnapshot)
    (xs : List (CharaKarakaRole × Graha × Nat))
    (h : computeCharaKarakas .chara8 chart = .value xs) :
    (xs.map (fun t => t.2.2)).Nodup := by
  unfold computeCharaKarakas at h
  dsimp only at h
  split at h
  · cases h
  · next hne =>
    have hties : findTieGroups
        (sortDesc ([.sun, .moon, .mars, .mercury, .jupiter, .venus, .saturn, .rahu].map
          (fun g => (g, charaEffectiveDegArcsec chart g)))) = [] := by
      simpa using hne
    have hxs : xs = (charaRoles8.zip
        (sortDesc ([.sun, .moon, .mars, .mercury, .jupiter, .venus, .saturn, .rahu].map
          (fun g => (g, charaEffectiveDegArcsec chart g))))).map
        (fun (role, (g, d)) => (role, g, d)) := by
      cases h; rfl
    rw [hxs]
    let sorted := sortDesc ([.sun, .moon, .mars, .mercury, .jupiter, .venus, .saturn, .rahu].map
      (fun g => (g, charaEffectiveDegArcsec chart g)))
    have hlen : sorted.length = 8 := by
      simp [sorted, sortDesc_length]
    have hmap_eq :
        ((charaRoles8.zip sorted).map (fun (role, (g, d)) => (role, g, d))).map (fun t => t.2.2)
        = sorted.map Prod.snd := by
      rw [List.map_map]
      have hzip : ∀ (rs : List CharaKarakaRole) (ls : List (Graha × Nat)),
          rs.length = ls.length →
          (rs.zip ls).map (fun x => x.2.2) = ls.map Prod.snd := by
        intro rs
        induction rs with
        | nil => intro ls hl; cases ls <;> simp at hl ⊢
        | cons r rs ih =>
          intro ls hl
          cases ls with
          | nil => simp at hl
          | cons l ls' =>
            simp only [List.length_cons] at hl
            simp only [List.zip_cons_cons, List.map_cons, ih ls' (by omega)]
      exact hzip charaRoles8 sorted (by simp [charaRoles8, hlen])
    rw [hmap_eq]
    exact nodup_of_findTieGroups_nil sorted (sortDesc_pairwise _) hties

/-- `chara7` always produces exactly 7 role assignments when untied. -/
theorem chara7_length_7 (chart : ChartSnapshot)
    (xs : List (CharaKarakaRole × Graha × Nat))
    (h : computeCharaKarakas .chara7 chart = .value xs) :
    xs.length = 7 := by
  unfold computeCharaKarakas at h
  dsimp only at h
  split at h
  · cases h
  · cases h
    simp only [List.length_map, List.length_zip, sortDesc_length, charaRoles7]
    rfl

/-- `chara8` always produces exactly 8 role assignments when untied. -/
theorem chara8_length_8 (chart : ChartSnapshot)
    (xs : List (CharaKarakaRole × Graha × Nat))
    (h : computeCharaKarakas .chara8 chart = .value xs) :
    xs.length = 8 := by
  unfold computeCharaKarakas at h
  dsimp only at h
  split at h
  · cases h
  · cases h
    simp only [List.length_map, List.length_zip, sortDesc_length, charaRoles8]
    rfl

/-- `sthira` is fixed natural signification, so `computeCharaKarakas .sthira` always returns `.undefined`. -/
theorem chara_sthira_is_undefined (chart : ChartSnapshot) :
    ∃ msg, computeCharaKarakas .sthira chart = .undefined msg :=
  ⟨_, rfl⟩

/-- Rahu's reversed Chara degree always lies in `[1, 108000]` (`108000"` = `30°00'00"` at exact `0°00'00"`). -/
theorem chara_rahu_bounds (chart : ChartSnapshot) :
    1 ≤ charaEffectiveDegArcsec chart .rahu ∧
    charaEffectiveDegArcsec chart .rahu ≤ rashiArcsec := by
  unfold charaEffectiveDegArcsec degInSignArcsec rashiArcsec
  have hlt : (chart.longitudes .rahu).val % 108000 < 108000 := Nat.mod_lt _ (by decide)
  dsimp only
  omega

private def mkChart (lagna : Arcsec) (f : Graha → Arcsec) : ChartSnapshot := {
  chartId    := "degree_proof_fixture"
  config     := {
    school := .parashari, bphsEdition := .santhanam1984, ayanamsa := .lahiri,
    karakaScheme := .chara7, drishtiModel := .grahaDrishti, nodeType := .mean
  }
  lagnaLon   := lagna
  longitudes := f
}

/-- Exact degree-in-sign tie between Sun (15° Ar) and Moon (15° Ta) surfaces `Outcome.conflict`. -/
theorem chara7_tie_is_conflict :
    let chart := mkChart ⟨0, by decide⟩ (fun
      | .sun     => ⟨15 * 3600, by decide⟩
      | .moon    => ⟨108000 + 15 * 3600, by decide⟩
      | .mars    => ⟨2 * 108000 + 10 * 3600, by decide⟩
      | .mercury => ⟨3 * 108000 + 11 * 3600, by decide⟩
      | .jupiter => ⟨4 * 108000 + 12 * 3600, by decide⟩
      | .venus   => ⟨5 * 108000 + 13 * 3600, by decide⟩
      | .saturn  => ⟨6 * 108000 + 14 * 3600, by decide⟩
      | .rahu    => ⟨7 * 108000 + 5 * 3600, by decide⟩
      | .ketu    => ⟨1 * 108000 + 5 * 3600, by decide⟩)
    ∃ msg cands, computeCharaKarakas .chara7 chart = .conflict msg cands :=
  ⟨_, _, by rfl⟩

/-- Rahu reversal (*BPHS* Ch. 32 alternate): verifies all 8 role assignments `AK..DK` with Rahu at `0°00'01"` (`107999"`). -/
theorem chara8_rahu_reversal_all_8 :
    let chart := mkChart ⟨0, by decide⟩ (fun
      | .sun     => ⟨25 * 3600, by decide⟩
      | .moon    => ⟨108000 + 20 * 3600, by decide⟩
      | .mars    => ⟨2 * 108000 + 18 * 3600, by decide⟩
      | .mercury => ⟨3 * 108000 + 15 * 3600, by decide⟩
      | .jupiter => ⟨4 * 108000 + 12 * 3600, by decide⟩
      | .venus   => ⟨5 * 108000 + 10 * 3600, by decide⟩
      | .saturn  => ⟨6 * 108000 + 5 * 3600, by decide⟩
      | .rahu    => ⟨7 * 108000 + 1, by decide⟩
      | .ketu    => ⟨1 * 108000 + 1, by decide⟩)
    computeCharaKarakas .chara8 chart = .value [
      (.ak,  .rahu,    107999),
      (.amk, .sun,     90000),
      (.bk,  .moon,    72000),
      (.mk,  .mars,    64800),
      (.pik, .mercury, 54000),
      (.pk,  .jupiter, 43200),
      (.gk,  .venus,   36000),
      (.dk,  .saturn,  18000)
    ] := rfl

end TheoryOfLight.Proofs.Degrees