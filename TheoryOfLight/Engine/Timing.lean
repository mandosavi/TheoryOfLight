import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Chart
import TheoryOfLight.Core.Outcome
import TheoryOfLight.Rules.Parashari
import TheoryOfLight.Rules.Vimshottari
import TheoryOfLight.Engine.Potential

/-!
# Layer 3: Timing Evaluator (The Trigger)

Implements the 3-fold rule (**House + Dasha + Transit**):
- `dashaActive`: `dasha.mahadasha` OR `dasha.antardasha` is a primary house lord,
  a query karaka, occupies a primary house sign, or casts full *Graha Drishti*
  (respecting `chart.config.nodeAspects`) onto a primary house sign.
- `transitActive`: slow-moving transiting **Saturn** OR **Jupiter** currently
  occupies or casts full *Graha Drishti* onto a primary house sign or its lord's natal sign.
- `isActive := dashaActive && transitActive`.
-/

namespace TheoryOfLight.Engine.Timing

open TheoryOfLight.Core
open TheoryOfLight.Rules.Parashari
open TheoryOfLight.Rules.Vimshottari
open TheoryOfLight.Engine.Potential

structure TimingResult where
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
  note        := "Slow-transit double-trigger (Saturn/Jupiter) over natal house/lord is a classical Parashari synthesis convention"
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
  let transitActive := !transitTriggers.isEmpty

  let isActive := dashaActive && transitActive

  let dashaStep : RuleStep := {
    ruleId   := if dashaActive then "L3_DASHA_ACTIVE" else "L3_DASHA_INACTIVE"
    layer    := "Timing"
    summary  := if dashaActive
                then s!"Active Dasha {repr dasha.mahadasha}/{repr dasha.antardasha} connects via {repr dashaDrivers}"
                else s!"Active Dasha {repr dasha.mahadasha}/{repr dasha.antardasha} does not connect to queried houses/karakas"
    citation := citationVimshottari
  }
  let transitStep : RuleStep := {
    ruleId   := if transitActive then "L3_GOCHARA_TRIGGERED" else "L3_GOCHARA_INACTIVE"
    layer    := "Timing"
    summary  := if transitActive
                then s!"Slow transit trigger active from {repr transitTriggers} (Saturn={repr transits.saturn}, Jupiter={repr transits.jupiter})"
                else s!"Neither transiting Saturn ({repr transits.saturn}) nor Jupiter ({repr transits.jupiter}) triggers queried signs"
    citation := citationGochara
  }
  {
    dashaActive           := dashaActive
    transitActive         := transitActive
    isActive              := isActive
    activeDashaDrivers    := dashaDrivers
    activeTransitTriggers := transitTriggers
    trace                 := ⟨[dashaStep, transitStep]⟩
  }

end TheoryOfLight.Engine.Timing
