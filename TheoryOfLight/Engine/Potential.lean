import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Chart
import TheoryOfLight.Core.Outcome
import TheoryOfLight.Rules.Parashari

/-!
# Layer 1: Potential Evaluator (The Seed)

Evaluates whether the natal chart contains the blueprint for `query` by checking:
1. A query `karaka` occupies one of `query.primaryHouses`.
2. A primary house lord (*Bhavesha*) occupies another primary house or sits with a `karaka`.
3. A primary house lord or `karaka` casts full *Graha Drishti* (respecting `config.nodeAspects`)
   onto a primary house sign.
-/

namespace TheoryOfLight.Engine.Potential

open TheoryOfLight.Core
open TheoryOfLight.Rules.Parashari

structure PotentialResult where
  hasPotential : Bool
  houseSigns : List Rashi
  houseLords : List Graha
  connectedPlanets : List Graha
  connectionCount : Nat
  trace : DerivationTrace
  deriving Repr, DecidableEq, Inhabited

private def dedupGrahas : List Graha → List Graha
  | []      => []
  | g :: gs =>
    let rest := dedupGrahas gs
    if rest.contains g then rest else g :: rest

private def dedupBhavas : List Bhava → List Bhava
  | []      => []
  | b :: bs =>
    let rest := dedupBhavas bs
    if rest.contains b then rest else b :: rest

private def dedupRashis : List Rashi → List Rashi
  | []      => []
  | r :: rs =>
    let rest := dedupRashis rs
    if rest.contains r then rest else r :: rest

/-- Sign belonging to a 0-based `Bhava` counted from `chart.lagna`. -/
def signOfHouse (chart : ChartSnapshot) (h : Bhava) : Rashi :=
  advanceRashi chart.lagna h

/-- Natural lord (*Bhavesha*) of a 0-based `Bhava` in `chart`. -/
def lordOfHouse (chart : ChartSnapshot) (h : Bhava) : Graha :=
  rashiLord (signOfHouse chart h)

/-- Evaluates Layer 1 (`Potential`) for a natal chart and query (inputs deduplicated). -/
def evaluatePotential (chart : ChartSnapshot) (query : Query) : PotentialResult :=
  let uniqueHouses := dedupBhavas query.primaryHouses
  let uniqueKarakas := dedupGrahas query.karakas
  let houseSigns := dedupRashis (uniqueHouses.map (signOfHouse chart))
  let houseLords := dedupGrahas (uniqueHouses.map (lordOfHouse chart))
  let nodeAsp := chart.config.nodeAspects

  -- 1. Karakas placed directly inside primary houses
  let karakasInHouses := uniqueKarakas.filter (fun k => houseSigns.contains (chart.positions k))
  let step1 : List RuleStep := karakasInHouses.map (fun k => {
    ruleId   := "L1_KARAKA_IN_HOUSE"
    layer    := "Potential"
    summary  := s!"Karaka {repr k} occupies a primary house sign ({repr (chart.positions k)})"
    citation := citationLordship
  })

  -- 2. House lords placed inside primary houses (lord-house connection)
  let lordsInHouses := houseLords.filter (fun l => houseSigns.contains (chart.positions l))
  let step2 : List RuleStep := lordsInHouses.map (fun l => {
    ruleId   := "L1_LORD_IN_PRIMARY_HOUSE"
    layer    := "Potential"
    summary  := s!"House lord {repr l} occupies a primary house sign ({repr (chart.positions l)})"
    citation := citationLordship
  })

  -- 3. House lords conjunct any karaka (same sign)
  let lordKarakaConj := houseLords.filter (fun l =>
    uniqueKarakas.any (fun k => chart.positions k == chart.positions l))
  let step3 : List RuleStep := lordKarakaConj.map (fun l => {
    ruleId   := "L1_LORD_KARAKA_CONJUNCTION"
    layer    := "Potential"
    summary  := s!"House lord {repr l} is conjunct a query karaka in {repr (chart.positions l)}"
    citation := citationLordship
  })

  -- 4. Full Graha Drishti from lords or karakas onto any primary house sign
  let drivers := dedupGrahas (houseLords ++ uniqueKarakas)
  let aspecting := drivers.filter (fun g =>
    houseSigns.any (fun s => castsGrahaDrishti g (chart.positions g) s nodeAsp))
  let step4 : List RuleStep := aspecting.map (fun g => {
    ruleId   := "L1_GRAHA_DRISHTI_CONNECTION"
    layer    := "Potential"
    summary  := s!"Planet {repr g} casts Graha Drishti onto a primary house (nodeAspects={nodeAsp})"
    citation := citationGrahaDrishti
  })

  let allConnected := dedupGrahas (karakasInHouses ++ lordsInHouses ++ lordKarakaConj ++ aspecting)
  let steps := step1 ++ step2 ++ step3 ++ step4
  let hasPot := !steps.isEmpty
  let finalStep : List RuleStep :=
    if hasPot then []
    else [{
      ruleId   := "L1_NO_CONNECTION"
      layer    := "Potential"
      summary  := "No primary house, lord, or karaka connection found in natal chart"
      citation := citationLordship
    }]
  {
    hasPotential     := hasPot
    houseSigns       := houseSigns
    houseLords       := houseLords
    connectedPlanets := allConnected
    connectionCount  := steps.length
    trace            := ⟨steps ++ finalStep⟩
  }

end TheoryOfLight.Engine.Potential
