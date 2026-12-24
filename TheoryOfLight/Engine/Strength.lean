import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Chart
import TheoryOfLight.Core.Outcome
import TheoryOfLight.Rules.Ashtakavarga

/-!
# Layer 2: Strength Evaluator (The Fuel)

Computes *Sarvashtakavarga* (SAV) Bindus across `query.primaryHouses` using a
pluggable `BavTable` (`bavOffsetsBJ`, `bavOffsetsPhaladeepika`, `bavOffsetsBphs`,
or any contributor-supplied table proved to conserve `337`).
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

private def dedupBhavas : List Bhava → List Bhava
  | []      => []
  | b :: bs =>
    let rest := dedupBhavas bs
    if rest.contains b then rest else b :: rest

/-- Parameterized Layer 2 evaluator accepting any `BavTable` and provenance citation.
    Deduplicates `query.primaryHouses` so repeated houses cannot skew `averageBindus`.
    Note: uses floor integer division (`total / count`) with draft thresholds `28+ / 25–27 / <25`. -/
def evaluateStrengthWith (table : BavTable) (moonCite : SourceCitation)
    (savCite : SourceCitation) (chart : ChartSnapshot) (query : Query) :
    TracedOutcome StrengthResult :=
  let uniqueHouses := dedupBhavas query.primaryHouses
  if uniqueHouses.isEmpty then
    {
      outcome := .undefined "Query specifies no primary houses for Ashtakavarga scoring"
      trace   := ⟨[{
        ruleId   := "L2_NO_HOUSES"
        layer    := "Strength"
        summary  := "Cannot compute SAV average without at least one primary house"
        citation := savCite
      }]⟩
    }
  else
    let scores := uniqueHouses.map (fun h => (h, savHouseScoreWith table chart h))
    let total := scores.foldl (fun acc pair => acc + pair.snd) 0
    let count := scores.length
    let avg := total / count
    let tier := tierOfAverage avg
    let breakdown := scores.map (fun p => s!"H{p.fst.val + 1}={p.snd}")
    let stepMain : RuleStep := {
      ruleId   := "L2_SAV_HOUSE_STRENGTH"
      layer    := "Strength"
      summary  := s!"SAV scores {breakdown}; total={total}, avg={avg} (floor) → {repr tier} (28+ high, 25–27 moderate, <25 low)"
      citation := savCite
    }
    let stepCaveat : RuleStep := {
      ruleId   := "L2_BAV_RECENSION_NOTE"
      layer    := "Strength"
      summary  := "SAV incorporates Moon & Venus BAV tables which differ on 4 cells across BPHS/BJ/PD recensions"
      citation := moonCite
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

/-- Default Layer 2 evaluator using `bavOffsets` (`bavOffsetsBJ`). -/
def evaluateStrength (chart : ChartSnapshot) (query : Query) : TracedOutcome StrengthResult :=
  evaluateStrengthWith bavOffsets (citationBavBJ .moon) citationSav chart query

end TheoryOfLight.Engine.Strength
