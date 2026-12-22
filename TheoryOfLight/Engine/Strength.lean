import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Chart
import TheoryOfLight.Core.Outcome
import TheoryOfLight.Rules.Ashtakavarga

/-!
# Layer 2: Strength Evaluator (The Fuel)

Computes *Sarvashtakavarga* (SAV) Bindus across `query.primaryHouses` using the
verified *BPHS* Ch. 66 tables (`chart_sav_total_eq_337`).

Draft thresholds from `PLAN.md`:
- `avg ≥ 28` → `StrengthTier.high`
- `25 ≤ avg < 28` → `StrengthTier.moderate`
- `avg < 25` → `StrengthTier.low`

Records disputed recension caveats (Moon/Venus BAV) directly inside `DerivationTrace`.
-/

namespace TheoryOfLight.Engine.Strength

open TheoryOfLight.Core
open TheoryOfLight.Rules.Ashtakavarga

inductive StrengthTier where
  | low
  | moderate
  | high
  deriving Repr, DecidableEq, BEq, Inhabited

def StrengthTier.rank : StrengthTier → Nat
  | .low      => 0
  | .moderate => 1
  | .high     => 2

structure StrengthResult where
  houseScores : List (Bhava × Nat)
  totalBindus : Nat
  averageBindus : Nat
  tier : StrengthTier
  deriving Repr, DecidableEq, Inhabited

def tierOfAverage (avg : Nat) : StrengthTier :=
  if avg ≥ 28 then .high
  else if avg ≥ 25 then .moderate
  else .low

/-- Evaluates Layer 2 (`Strength`) via verified SAV Bindu totals over `query.primaryHouses`. -/
def evaluateStrength (chart : ChartSnapshot) (query : Query) : TracedOutcome StrengthResult :=
  if query.primaryHouses.isEmpty then
    {
      outcome := .undefined "Query specifies no primary houses for Ashtakavarga scoring"
      trace   := ⟨[{
        ruleId   := "L2_NO_HOUSES"
        layer    := "Strength"
        summary  := "Cannot compute SAV average without at least one primary house"
        citation := citationSav
      }]⟩
    }
  else
    let scores := query.primaryHouses.map (fun h => (h, savHouseScore chart h))
    let total := scores.foldl (fun acc pair => acc + pair.snd) 0
    let count := scores.length
    let avg := total / count
    let tier := tierOfAverage avg
    let breakdown := scores.map (fun p => s!"H{p.fst.val + 1}={p.snd}")
    let stepMain : RuleStep := {
      ruleId   := "L2_SAV_HOUSE_STRENGTH"
      layer    := "Strength"
      summary  := s!"SAV scores {breakdown}; total={total}, avg={avg} → {repr tier} (28+ high, 25–27 moderate, <25 low)"
      citation := citationSav
    }
    let stepCaveat : RuleStep := {
      ruleId   := "L2_BAV_RECENSION_NOTE"
      layer    := "Strength"
      summary  := "SAV incorporates Moon & Venus BAV tables which have minor Parashara–Varahamihira variants"
      citation := citationBav .moon
    }
    {
      outcome := .value {
        houseScores   := scores
        totalBindus   := total
        averageBindus := avg
        tier          := tier
      }
      trace := ⟨[stepMain, stepCaveat]⟩
    }

end TheoryOfLight.Engine.Strength
