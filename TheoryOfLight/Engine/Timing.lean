import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Chart
import TheoryOfLight.Core.Outcome
import TheoryOfLight.Rules.Parashari
import TheoryOfLight.Rules.Vimshottari
import TheoryOfLight.Engine.Potential

/-!
# Layer 3: Timing Evaluator (The Trigger)

Implements the 3-fold rule (**House + Dasha + Transit**) with explicit `TransitRule`:
- `dashaActive`: `dasha.mahadasha` OR `dasha.antardasha` is a primary house lord,
  a query karaka, occupies a primary house sign, or casts full *Graha Drishti*
  (respecting `chart.config.nodeAspects`) onto a primary house sign.
- `transitActive`: controlled explicitly by `chart.config.transitRule`:
  - `.eitherSlowPlanet`: Saturn **OR** Jupiter hits queried signs/lords (permissive baseline).
  - `.doubleTransit`: Saturn **AND** Jupiter simultaneously hit queried signs/lords
    (20th-century K.N. Rao synthesis of Parashari *Gochara*, explicitly flagged `disputed := true`).
- `isActive := dashaActive && transitActive`.
-/

namespace TheoryOfLight.Engine.Timing

open TheoryOfLight.Core
open TheoryOfLight.Rules.Parashari
open TheoryOfLight.Rules.Vimshottari
open TheoryOfLight.Engine.Potential

structure TimingResult where
  transitRule : TransitRule
  dashaActive : Bool
  transitActive : Bool
  isActive : Bool
  activeDashaDrivers : List Graha
  activeTransitTriggers : List Graha
  trace : DerivationTrace
  deriving Repr, DecidableEq, Inhabited

def citationGochara : SourceCitation := {
  text        := .bphs
  edition     := .santhanam1984
  chapter     := 66
  verse       := "36-40"
  sanskritKey := "gochara_phala"
  school      := .parashari
  disputed    := true
  note        := "Permissive baseline (either Saturn OR Jupiter over natal house/lord); modern synthesis convention"
}

def citationDoubleTransit : SourceCitation := {
  text        := .bphs
  edition     := .santhanam1984
  chapter     := 66
  verse       := "36-40"
  sanskritKey := "gochara_double_transit_synthesis"
  school      := .parashari
  disputed    := true
  note        := "Double Transit (both Saturn AND Jupiter simultaneously) is a 20th-century K.N. Rao synthesis of Parashari Gochara, not a literal single BPHS verse"
}

private def planetConnectsQuery (chart : ChartSnapshot) (query : Query)
    (houseSigns : List Rashi) (houseLords : List Graha) (g : Graha) : Bool :=
  let nodeAsp := chart.config.nodeAspects
  houseLords.contains g ||
  query.karakas.contains g ||
  houseSigns.contains (chart.positions g) ||
  houseSigns.any (fun s => castsGrahaDrishti g (chart.positions g) s nodeAsp)

private def slowTransitHits (chart : ChartSnapshot) (targetSigns : List Rashi)
    (planet : Graha) (transitSign : Rashi) : Bool :=
  let nodeAsp := chart.config.nodeAspects
  targetSigns.contains transitSign ||
  targetSigns.any (fun s => castsGrahaDrishti planet transitSign s nodeAsp)

/-- Evaluates Layer 3 (`Timing`) for active Dasha and slow-moving Gochara transits. -/
def evaluateTiming (chart : ChartSnapshot) (dasha : DashaState)
    (transits : TransitSnapshot) (query : Query) : TimingResult :=
  let houseSigns := query.primaryHouses.map (signOfHouse chart)
  let houseLords := query.primaryHouses.map (lordOfHouse chart)
  let lordNatalSigns := houseLords.map chart.positions
  let targetSigns := houseSigns ++ lordNatalSigns

  let dashaCandidates := [dasha.mahadasha, dasha.antardasha]
  let dashaDrivers := dashaCandidates.filter (planetConnectsQuery chart query houseSigns houseLords)
  let dashaActive := !dashaDrivers.isEmpty

  let satHits := slowTransitHits chart targetSigns .saturn transits.saturn
  let jupHits := slowTransitHits chart targetSigns .jupiter transits.jupiter
  let transitTriggers :=
    (if satHits then [.saturn] else []) ++ (if jupHits then [.jupiter] else [])
  let rule := chart.config.transitRule
  let transitActive := match rule with
    | .eitherSlowPlanet => satHits || jupHits
    | .doubleTransit    => satHits && jupHits

  let isActive := dashaActive && transitActive

  let dashaStep : RuleStep := {
    ruleId   := if dashaActive then "L3_DASHA_ACTIVE" else "L3_DASHA_INACTIVE"
    layer    := "Timing"
    summary  := if dashaActive
                then s!"Active Dasha {repr dasha.mahadasha}/{repr dasha.antardasha} connects via {repr dashaDrivers}"
                else s!"Active Dasha {repr dasha.mahadasha}/{repr dasha.antardasha} does not connect to queried houses/karakas"
    citation := citationVimshottari
  }
  let (tRuleId, tCite) := match rule with
    | .eitherSlowPlanet =>
      (if transitActive then "L3_GOCHARA_TRIGGERED" else "L3_GOCHARA_INACTIVE", citationGochara)
    | .doubleTransit =>
      (if transitActive then "L3_DOUBLE_TRANSIT_TRIGGERED" else "L3_DOUBLE_TRANSIT_INACTIVE", citationDoubleTransit)
  let transitStep : RuleStep := {
    ruleId   := tRuleId
    layer    := "Timing"
    summary  := s!"Rule={repr rule}; triggers={repr transitTriggers} (Saturn={repr transits.saturn} [hit={satHits}], Jupiter={repr transits.jupiter} [hit={jupHits}])"
    citation := tCite
  }
  {
    transitRule           := rule
    dashaActive           := dashaActive
    transitActive         := transitActive
    isActive              := isActive
    activeDashaDrivers    := dashaDrivers
    activeTransitTriggers := transitTriggers
    trace                 := ⟨[dashaStep, transitStep]⟩
  }

end TheoryOfLight.Engine.Timing
