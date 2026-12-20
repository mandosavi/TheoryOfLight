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

theorem rashi_ofFin_toFin (r : Rashi) : Rashi.ofFin r.toFin = r := by
  cases r <;> rfl

theorem rashi_toFin_ofFin (i : Fin 12) : (Rashi.ofFin i).toFin = i := by
  have hi : i.val < 12 := i.isLt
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

theorem debilitation_is_seventh_from_exaltation (g : Graha) :
    houseOffset (exaltationSign g) (debilitationSign g) = ⟨6, by decide⟩ := by
  cases g <;> decide

theorem rashi_drishti_symmetric_seventh (g : Graha) (r1 r2 : Rashi)
    (h : houseOffset r1 r2 = ⟨6, by decide⟩) :
    castsGrahaDrishti g r1 r2 = true := by
  cases g <;> simp [castsGrahaDrishti, grahaDrishtiOffsets, h]

end TheoryOfLight.Proofs.Core
