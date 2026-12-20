import TheoryOfLight.Core.Basic
import TheoryOfLight.Rules.Parashari

/-!
# Core Arithmetic & Modular Wraparound Proofs

Kernel-verified invariants for exact integer arcseconds, Rashis, Bhavas, and Nakshatras.
-/

namespace TheoryOfLight.Proofs.Core

open TheoryOfLight.Core
open TheoryOfLight.Rules.Parashari

theorem arcsec_add_lt (a b : Arcsec) : (a.add b).val < fullCircleArcsec :=
  (a.add b).lt_full

theorem circle_eq_12_rashis : 12 * rashiArcsec = fullCircleArcsec := rfl

theorem circle_eq_27_nakshatras : 27 * nakshatraArcsec = fullCircleArcsec := rfl

theorem nakshatra_eq_4_padas : 4 * padaArcsec = nakshatraArcsec := rfl

theorem circle_eq_108_padas : 108 * padaArcsec = fullCircleArcsec := rfl

theorem arcsec_add_zero (a : Arcsec) : a.add ⟨0, by decide⟩ = a := by
  cases a with
  | mk val lt_full =>
    simp only [Arcsec.add, Arcsec.mkMod, Nat.add_zero]
    congr 1
    exact Nat.mod_eq_of_lt lt_full

theorem arcsec_add_comm (a b : Arcsec) : a.add b = b.add a := by
  simp only [Arcsec.add, Arcsec.mkMod, Nat.add_comm]

theorem rashi_ofFin_toFin (r : Rashi) : Rashi.ofFin r.toFin = r := by
  cases r <;> rfl

theorem rashi_toFin_ofFin (i : Fin 12) : (Rashi.ofFin i).toFin = i := by
  match i with
  | ⟨0, _⟩ | ⟨1, _⟩ | ⟨2, _⟩ | ⟨3, _⟩ | ⟨4, _⟩ | ⟨5, _⟩
  | ⟨6, _⟩ | ⟨7, _⟩ | ⟨8, _⟩ | ⟨9, _⟩ | ⟨10, _⟩ | ⟨11, _⟩ => rfl

theorem rashi_all_length : Rashi.all.length = 12 := rfl

theorem sapta_all_length : SaptaGraha.all.length = 7 := rfl

theorem contributor_all_length : Contributor.all.length = 8 := rfl

theorem houseOffset_self (r : Rashi) : houseOffset r r = ⟨0, by decide⟩ := by
  cases r <;> decide

theorem advance_houseOffset (origin target : Rashi) :
    advanceRashi origin (houseOffset origin target) = target := by
  cases origin <;> cases target <;> decide

theorem houseOffset_advance (origin : Rashi) (offset : Bhava) :
    houseOffset origin (advanceRashi origin offset) = offset := by
  apply Fin.ext
  unfold houseOffset advanceRashi
  dsimp only
  rw [rashi_toFin_ofFin]
  have hlt : offset.val < 12 := offset.isLt
  have ho : origin.toFin.val < 12 := origin.toFin.isLt
  dsimp only
  omega

theorem houseOffset_antisymm (r1 r2 : Rashi) :
    ((houseOffset r1 r2).val + (houseOffset r2 r1).val) % 12 = 0 := by
  unfold houseOffset
  dsimp only
  have h1 : r1.toFin.val < 12 := r1.toFin.isLt
  have h2 : r2.toFin.val < 12 := r2.toFin.isLt
  omega

theorem debilitation_is_seventh_from_exaltation (g : Graha) :
    houseOffset (exaltationSign g) (debilitationSign g) = ⟨6, by decide⟩ := by
  cases g <;> decide

/-- Under both strict BPHS Ch. 26 and modern Parashari, every visible planet
    casts full *Graha Drishti* on the 7th house from itself. -/
theorem graha_drishti_includes_seventh (g : SaptaGraha) (r1 r2 : Rashi)
    (nodeAspects : Bool)
    (h : houseOffset r1 r2 = ⟨6, by decide⟩) :
    castsGrahaDrishti g.toGraha r1 r2 nodeAspects = true := by
  cases g <;> simp [SaptaGraha.toGraha, castsGrahaDrishti, grahaDrishtiOffsets, h]

/-- Under strict BPHS Ch. 26 (`nodeAspects = false`), Rahu and Ketu cast no Graha Drishti. -/
theorem nodes_no_drishti_strict (r1 r2 : Rashi) :
    castsGrahaDrishti .rahu r1 r2 false = false ∧
    castsGrahaDrishti .ketu r1 r2 false = false := by
  simp [castsGrahaDrishti, grahaDrishtiOffsets]

/-- BPHS Ch. 3 v. 20 assigns Pancha Mahabhutas to exactly the 5 non-luminary classical planets. -/
theorem strict_tattva_non_luminary (g : Graha) :
    (bphsStrictTattva g).isSome = true ↔
      g ∈ [.mars, .mercury, .jupiter, .venus, .saturn] := by
  cases g <;> simp [bphsStrictTattva]

end TheoryOfLight.Proofs.Core
