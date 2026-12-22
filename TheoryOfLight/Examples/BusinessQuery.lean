import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Philosophy
import TheoryOfLight.Core.Chart
import TheoryOfLight.Rules.Parashari
import TheoryOfLight.Engine.Pipeline

/-!
# Worked Example: "Will I Start a Successful Business?" (`PLAN.md`)

Kernel-verified end-to-end evaluations covering all 5 key scenarios:
1. **Mercury / Rajas dominant** (active timing, strong promise)
2. **Saturn / Tamas dominant** (active timing, endurance/labor pathway)
3. **Jupiter / Sattva dominant** (active timing, consulting/ethics pathway)
4. **Dormant timing** (strong natal blueprint, inactive Dasha/Gochara → `.dormant`)
5. **Guna conflict** (Mercury [Rajas] + Saturn [Tamas] both active → `Outcome.conflict`)
-/

namespace TheoryOfLight.Examples.BusinessQuery

open TheoryOfLight.Core
open TheoryOfLight.Rules.Parashari
open TheoryOfLight.Engine.Pipeline

private def midSign (r : Rashi) : Arcsec :=
  ⟨r.toFin.val * rashiArcsec + 3600, by
    have hr : r.toFin.val < 12 := r.toFin.isLt
    unfold rashiArcsec fullCircleArcsec
    omega⟩

/-- Canonical B.V. Raman chart reused as a concrete fixture (Aq Lagna: H7=Le, H10=Sc, H11=Sg). -/
def businessChart : ChartSnapshot := {
  chartId  := "business_example_bv_raman"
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

def businessQuery (purushartha : PurusharthaInput := { effort := .moderate, consciousAlignment := true }) : Query := {
  id            := "business_launch"
  label         := "Will I start a successful business?"
  primaryHouses := [⟨6, by decide⟩, ⟨9, by decide⟩, ⟨10, by decide⟩] -- 7th, 10th, 11th houses
  karakas       := [.mercury, .jupiter, .saturn]
  purushartha   := purushartha
}

def transitsActive : TransitSnapshot := {
  saturn  := .aquarius   -- aspects Leo (7th house)
  jupiter := .taurus     -- aspects Scorpio (10th house)
  rahu    := .pisces
  ketu    := .virgo
}

/-- Scenario 1: Mercury / Rajas active (Mercury Mahadasha, Venus Antardasha — both Rajas). -/
theorem business_mercury_rajas :
    let res := evaluate businessChart { mahadasha := .mercury, antardasha := .venus } transitsActive (businessQuery)
    res.timing.isActive = true ∧
    res.potential.hasPotential = true ∧
    res.dominantGuna = .value .rajas := by
  decide

/-- Scenario 2: Saturn / Tamas active (Saturn Mahadasha, Mars Antardasha — both Tamas). -/
theorem business_saturn_tamas :
    let res := evaluate businessChart { mahadasha := .saturn, antardasha := .mars } transitsActive (businessQuery)
    res.timing.isActive = true ∧
    res.dominantGuna = .value .tamas := by
  decide

/-- Scenario 3: Jupiter / Sattva active (Jupiter Mahadasha, Sun Antardasha — both Sattva). -/
theorem business_jupiter_sattva :
    let res := evaluate businessChart { mahadasha := .jupiter, antardasha := .sun } transitsActive (businessQuery)
    res.timing.isActive = true ∧
    res.dominantGuna = .value .sattva := by
  decide

/-- Scenario 4: Inactive Dasha (Rahu/Ketu under strict BPHS: neither lord, karaka, occupant, nor aspecting!) → dormant regardless of high Purushartha! -/
theorem business_dormant_when_inactive :
    let q := businessQuery { effort := .high, consciousAlignment := true }
    let res := evaluate businessChart { mahadasha := .rahu, antardasha := .ketu } transitsActive q
    res.timing.dashaActive = false ∧
    res.timing.isActive = false ∧
    res.baselineModality = .value .dormant ∧
    res.finalModality = .value .dormant := by
  decide

/-- Scenario 5: Competing Gunas (Mercury [Rajas] + Saturn [Tamas]) → explicit `Outcome.conflict`! -/
theorem business_guna_conflict_transparent :
    let res := evaluate businessChart { mahadasha := .mercury, antardasha := .saturn } transitsActive (businessQuery)
    ∃ msg cs, res.dominantGuna = .conflict msg cs := by
  exact ⟨_, _, rfl⟩

end TheoryOfLight.Examples.BusinessQuery
