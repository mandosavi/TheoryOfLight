import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Chart
import TheoryOfLight.Rules.Parashari
import TheoryOfLight.Rules.Ashtakavarga
import TheoryOfLight.Rules.Vimshottari

/-!
# End-to-End Verification & Regression Tests

Kernel-checked unit and textbook chart tests (zero `sorry`, zero `native_decide`):
1. **B.V. Raman, *Hindu Predictive Astrology*** — full 12-sign SAV + Taurus BAV breakdown + 7 planetary totals.
2. **P.V. Narasimha Rao, *Vedic Astrology: An Integrated Approach*, Chart 6** — full 12-sign Mercury BAV.
3. **Exact `Arcsec` ingress boundaries** (sign, nakshatra, pada wraparound).
4. **Vimshottari / *BPHS* Ch. 46 v. 12 equivalence** (`Kṛttikā = Sun` ↔ `Aśvinī = Ketu`).
5. **Strict BPHS Ch. 26 vs. modern node *Graha Drishti*** behavior.
-/

namespace TheoryOfLight.Proofs.VerificationTests

open TheoryOfLight.Core
open TheoryOfLight.Rules.Parashari
open TheoryOfLight.Rules.Ashtakavarga
open TheoryOfLight.Rules.Vimshottari

/-- Helper creating a longitude cleanly at `1°` inside a given `Rashi`. -/
private def midSign (r : Rashi) : Arcsec :=
  ⟨r.toFin.val * rashiArcsec + 3600, by
    have hr : r.toFin.val < 12 := r.toFin.isLt
    unfold rashiArcsec fullCircleArcsec
    omega⟩

/-! ## 1. B.V. Raman, *Hindu Predictive Astrology* Worked Chart -/

private def ramanChart : ChartSnapshot := {
  chartId  := "bv_raman_hpa_example"
  config   := { defaultSchoolConfig with ayanamsa := .raman }
  lagnaLon := midSign .aquarius
  longitudes := fun
    | .sun     => midSign .cancer
    | .moon    => midSign .taurus
    | .mars    => midSign .leo
    | .mercury => midSign .leo
    | .jupiter => midSign .scorpio
    | .venus   => midSign .leo
    | .saturn  => midSign .taurus
    | .rahu    => midSign .pisces
    | .ketu    => midSign .virgo
}

/-- Published SAV across Aries..Pisces matches exactly 12/12! -/
theorem raman_sav_all_12 :
    Rashi.all.map (savScore ramanChart) = [29, 33, 33, 28, 23, 27, 28, 24, 30, 25, 26, 31] := by
  decide

/-- Published Taurus BAV breakdown (Sun 5 + Moon 6 + Mars 3 + Merc 5 + Jup 6 + Ven 4 + Sat 4 = 33). -/
theorem raman_taurus_bav :
    SaptaGraha.all.map (fun p => bavScore ramanChart p .taurus) = [5, 6, 3, 5, 6, 4, 4] := by
  decide

/-- Every single planetary BAV matrix row matches the published chart totals. -/
theorem raman_bav_totals :
    SaptaGraha.all.map (bavChartTotal ramanChart) = [48, 49, 39, 54, 56, 52, 39] := by
  decide

theorem raman_sav_total : savChartTotal ramanChart = 337 := by
  decide

theorem raman_mars_bav :
    Rashi.all.map (bavScore ramanChart .mars) = [3, 3, 3, 3, 3, 3, 3, 4, 4, 3, 3, 4] := by
  decide

theorem raman_jupiter_bav :
    Rashi.all.map (bavScore ramanChart .jupiter) = [4, 6, 6, 3, 5, 7, 3, 5, 4, 5, 4, 4] := by
  decide

/-! ## 2. P.V. Narasimha Rao, *Vedic Astrology: An Integrated Approach*, Chart 6 -/

private def pvrChart6 : ChartSnapshot := {
  chartId  := "pvr_integrated_chart6"
  config   := defaultSchoolConfig
  lagnaLon := midSign .virgo
  longitudes := fun
    | .sun     => midSign .gemini
    | .moon    => midSign .pisces
    | .mars    => midSign .gemini
    | .mercury => midSign .gemini
    | .jupiter => midSign .leo
    | .venus   => midSign .aries
    | .saturn  => midSign .leo
    | .rahu    => midSign .virgo
    | .ketu    => midSign .pisces
}

/-- Mercury BAV across Aries..Pisces matches textbook values (sum = 54). -/
theorem pvr_chart6_mercury_bav :
    Rashi.all.map (bavScore pvrChart6 .mercury) = [7, 4, 7, 4, 4, 3, 4, 4, 4, 3, 6, 4] := by
  decide

/-! ## 3. Exact `Arcsec` Ingress Boundary Tests -/

theorem boundary_zero_arcsec :
    let a : Arcsec := ⟨0, by decide⟩
    a.rashiOf = .aries ∧ a.nakshatraOf = ⟨0, by decide⟩ ∧ a.padaOf = ⟨0, by decide⟩ := by
  decide

theorem boundary_end_of_aries :
    let a : Arcsec := ⟨107999, by decide⟩
    let b : Arcsec := ⟨108000, by decide⟩
    a.rashiOf = .aries ∧ b.rashiOf = .taurus := by
  decide

theorem boundary_nakshatra_ashwini_to_bharani :
    let a : Arcsec := ⟨47999, by decide⟩
    let b : Arcsec := ⟨48000, by decide⟩
    a.nakshatraOf = ⟨0, by decide⟩ ∧ a.padaOf = ⟨3, by decide⟩ ∧
    b.nakshatraOf = ⟨1, by decide⟩ ∧ b.padaOf = ⟨0, by decide⟩ := by
  decide

theorem boundary_end_of_zodiac :
    let a : Arcsec := ⟨1295999, by decide⟩
    a.rashiOf = .pisces ∧ a.nakshatraOf = ⟨26, by decide⟩ ∧ a.padaOf = ⟨3, by decide⟩ := by
  decide

/-! ## 4. Vimshottari / BPHS Ch. 46 v. 12 Equivalence Tests -/

theorem vimshottari_key_nakshatras :
    nakshatraLord ⟨0, by decide⟩  = .ketu ∧    -- Ashwini
    nakshatraLord ⟨1, by decide⟩  = .venus ∧   -- Bharani
    nakshatraLord ⟨2, by decide⟩  = .sun ∧     -- Krittika (BPHS Ch. 46 v. 12 start)
    nakshatraLord ⟨9, by decide⟩  = .ketu ∧    -- Magha
    nakshatraLord ⟨18, by decide⟩ = .ketu ∧    -- Mula
    nakshatraLord ⟨26, by decide⟩ = .mercury   -- Revati
    := by decide

/-! ## 5. Strict BPHS Ch. 26 vs. Modern Node *Graha Drishti* Tests -/

theorem special_aspects_check :
    castsGrahaDrishti .mars    .aries .cancer   false = true ∧  -- 4th
    castsGrahaDrishti .mars    .aries .scorpio  false = true ∧  -- 8th
    castsGrahaDrishti .jupiter .aries .leo      false = true ∧  -- 5th
    castsGrahaDrishti .jupiter .aries .sagittarius false = true ∧ -- 9th
    castsGrahaDrishti .saturn  .aries .gemini   false = true ∧  -- 3rd
    castsGrahaDrishti .saturn  .aries .capricorn false = true ∧ -- 10th
    castsGrahaDrishti .rahu    .aries .leo      false = false ∧ -- strict BPHS: no Rahu 5th
    castsGrahaDrishti .rahu    .aries .leo      true  = true    -- modern: Rahu 5th enabled
    := by decide

end TheoryOfLight.Proofs.VerificationTests
