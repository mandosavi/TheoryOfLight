import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Chart
import TheoryOfLight.Core.Outcome
import TheoryOfLight.Rules.Parashari
import TheoryOfLight.Rules.Vimshottari
import TheoryOfLight.Engine.Potential

/-!
# Layer 3: Timing Evaluator (The Trigger)

Implements the 3-fold rule (**House + Dasha + Transit**) with explicit:
- `chart.config.transitRule`: `eitherSlowPlanet` (OR) vs `doubleTransit` (AND)
- `useFocalHouse`: when `true` and `query.focalHouse = some fh`, timing checks ONLY `[fh]`
  and its lord (matching sharp K.N. Rao Double Transit practice); otherwise checks `query.primaryHouses`.
- Deduplicates `dashaCandidates` so *svabhukti* (`mahadasha == antardasha`) is reported once.
- Explicitly notes that Gochara checks **Natal Lagna & house lord only** (*Chandra Lagna* not yet checked).
-/

namespace TheoryOfLight.Engine.Timing

open TheoryOfLight.Core
open TheoryOfLight.Rules.Parashari
open TheoryOfLight.Rules.Vimshottari
open TheoryOfLight.Engine.Potential

structure TimingResult where
  transitRule : TransitRule
  usedFocalHouse : Bool
  timingHouses : List Bhava
  dashaActive : Bool
  transitActive : Bool
  isActive : Bool
  activeDashaDrivers : List Graha
  activeTransitTriggers : List Graha
  trace : DerivationTrace
  deriving Repr, DecidableEq, Inhabited

def citationGochara : SourceCitation := {
  text        := .phaladeepika
  edition     := .subrahmanyaSastri
  chapter     := 26
  verse       := "1-30"
  sanskritKey := "gochara_phala"
  school      := .parashari
  disputed    := true
  note        := "Permissive OR baseline (Saturn OR Jupiter over natal house/lord from Lagna only; Chandra Lagna not yet checked)"
}

def citationDoubleTransit : SourceCitation := {
  text        := .bphs
  edition     := .unspecified
  chapter     := 0
  verse       := "synthesis"
  sanskritKey := "kn_rao_double_transit"
  school      := .parashari
  disputed    := true
  note        := "20th-century K.N. Rao synthesis (Saturn AND Jupiter simultaneously from Lagna; not a literal single BPHS verse; Chandra Lagna not yet checked)"
}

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

/-- Parameterized Layer 3 evaluator supporting explicit `useFocalHouse` narrowing. -/
def evaluateTimingWith (useFocalHouse : Bool) (chart : ChartSnapshot) (dasha : DashaState)
    (transits : TransitSnapshot) (query : Query) : TimingResult :=
  let tHouses := dedupBhavas (query.timingHouses useFocalHouse)
  let usedFocal := useFocalHouse && query.focalHouse.isSome
  let houseSigns := tHouses.map (signOfHouse chart)
  let houseLords := tHouses.map (lordOfHouse chart)
  let lordNatalSigns := houseLords.map chart.positions
  let targetSigns := houseSigns ++ lordNatalSigns

  let rawDasha :=
    if chart.config.usePratyantardasha then
      match dasha.pratyantardasha with
      | some pd => [dasha.mahadasha, dasha.antardasha, pd]
      | none    => [dasha.mahadasha, dasha.antardasha]
    else
      [dasha.mahadasha, dasha.antardasha]
  let dashaCandidates := dedupGrahas rawDasha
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

  let pdLabel :=
    if chart.config.usePratyantardasha then
      match dasha.pratyantardasha with
      | some pd => s!"/{repr pd}"
      | none    => ""
    else ""
  let pdMissingNote : List RuleStep :=
    if chart.config.usePratyantardasha && dasha.pratyantardasha.isNone then
      [{
        ruleId   := "L3_PD_REQUESTED_BUT_MISSING"
        layer    := "Timing"
        summary  := "Note: usePratyantardasha=true but no pratyantardasha was supplied (supply dashaInput or dasha.pratyantardasha); evaluated MD/AD only"
        citation := citationVimshottari
      }]
    else []
  let dashaStep : RuleStep := {
    ruleId   := if dashaActive then "L3_DASHA_ACTIVE" else "L3_DASHA_INACTIVE"
    layer    := "Timing"
    summary  := if dashaActive
                then s!"Active Dasha {repr dasha.mahadasha}/{repr dasha.antardasha}{pdLabel} connects via {repr dashaDrivers} (houses={tHouses.map (fun h => h.val + 1)})"
                else s!"Active Dasha {repr dasha.mahadasha}/{repr dasha.antardasha}{pdLabel} does not connect to timing houses {tHouses.map (fun h => h.val + 1)} or karakas"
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
    summary  := s!"Rule={repr rule}; usedFocal={usedFocal}; houses={tHouses.map (fun h => h.val + 1)}; triggers={repr transitTriggers} (Saturn={repr transits.saturn} [hit={satHits}], Jupiter={repr transits.jupiter} [hit={jupHits}]; Lagna-only, Chandra Lagna not yet checked)"
    citation := tCite
  }
  let warnStep : List RuleStep :=
    match query.focalHouse with
    | some fh =>
      if usedFocal && !query.primaryHouses.contains fh then
        [{
          ruleId   := "L3_FOCAL_OUTSIDE_PRIMARY_NOTE"
          layer    := "Timing"
          summary  := s!"Note: focalHouse H{fh.val + 1} is not listed in primaryHouses — Potential/Strength evaluate primaryHouses while Timing evaluates H{fh.val + 1}"
          citation := tCite
        }]
      else []
    | none => []
  {
    transitRule           := rule
    usedFocalHouse        := usedFocal
    timingHouses          := tHouses
    dashaActive           := dashaActive
    transitActive         := transitActive
    isActive              := isActive
    activeDashaDrivers    := dashaDrivers
    activeTransitTriggers := transitTriggers
    trace                 := ⟨[dashaStep, transitStep] ++ pdMissingNote ++ warnStep⟩
  }

/-- Backward-compatible default Layer 3 evaluator (uses `query.primaryHouses`). -/
def evaluateTiming (chart : ChartSnapshot) (dasha : DashaState)
    (transits : TransitSnapshot) (query : Query) : TimingResult :=
  evaluateTimingWith false chart dasha transits query

end TheoryOfLight.Engine.Timing
