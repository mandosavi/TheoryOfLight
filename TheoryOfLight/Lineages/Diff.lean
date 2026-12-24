import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Chart
import TheoryOfLight.Core.Outcome
import TheoryOfLight.Rules.Parashari
import TheoryOfLight.Rules.Ashtakavarga
import TheoryOfLight.Engine.Pipeline
import TheoryOfLight.Lineages.Spec

/-!
# Cross-Lineage Evaluation & Diff Engine (`lightctl diff`)

Evaluates the **exact same** `(chart, dasha, transits, query)` across multiple
`LineageSpec` packs and emits a sound, auditable agreement/divergence report:
- Checks ALL structured fields (`potential`, `strength` incl. `houseScores`,
  `timing` incl. `transitActive`/`dashaActive`/`transitRule`/`usedFocalHouse`,
  `baselineModality`, `finalModality`, `dominantGuna`, `mechanisms`) so
  `allAgree = true` never masks a hidden difference.
- Uses clean lowercase identifiers (zero internal Lean `reprStr` leaks).
- Computes accurate per-dimension `causes` and deduplicated `citations`.
-/

namespace TheoryOfLight.Lineages.Diff

open TheoryOfLight.Core
open TheoryOfLight.Rules.Parashari
open TheoryOfLight.Rules.Ashtakavarga
open TheoryOfLight.Rules.Mechanisms
open TheoryOfLight.Engine.Strength
open TheoryOfLight.Engine.Pipeline
open TheoryOfLight.Lineages

/-- Evaluate a chart and query under an explicit `LineageSpec`, disclosing any config overrides. -/
def evaluateWithLineage (spec : LineageSpec) (chart : ChartSnapshot)
    (dasha : DashaState) (transits : TransitSnapshot) (query : Query) :
    EvaluationResult :=
  let overrides := spec.configOverrides chart.config
  let lineageChart : ChartSnapshot := { chart with config := spec.applyConfig chart.config }
  let res := evaluateWith
    spec.id
    spec.bavTable
    (spec.bavCitation .moon)
    spec.savCitation
    spec.useFocalHouseForTiming
    lineageChart
    dasha
    transits
    query
  if overrides.isEmpty then res
  else
    let noteStep : RuleStep := {
      ruleId   := "META_LINEAGE_CONFIG_OVERRIDE"
      layer    := "Meta"
      summary  := s!"Lineage '{spec.id}' overrode chart config fields: {overrides}"
      citation := spec.savCitation
    }
    { res with trace := ⟨noteStep :: res.trace.steps⟩ }

structure LineageEntry where
  spec : LineageSpec
  result : EvaluationResult

structure DivergenceItem where
  dimension : String
  values : List (String × String)
  causes : List String
  citations : List SourceCitation
  deriving Repr, DecidableEq

structure LineageDiffReport where
  lineageIds : List String
  entries : List LineageEntry
  allAgree : Bool
  divergences : List DivergenceItem

def allEqualStr : List String → Bool
  | []        => true
  | x :: rest => rest.all (· == x)

private def grahaName : Graha → String
  | .sun => "sun" | .moon => "moon" | .mars => "mars" | .mercury => "mercury"
  | .jupiter => "jupiter" | .venus => "venus" | .saturn => "saturn"
  | .rahu => "rahu" | .ketu => "ketu"

private def saptaName : SaptaGraha → String
  | .sun => "sun" | .moon => "moon" | .mars => "mars" | .mercury => "mercury"
  | .jupiter => "jupiter" | .venus => "venus" | .saturn => "saturn"

private def contribName : Contributor → String
  | .planet g => saptaName g
  | .lagna    => "lagna"

private def transitRuleName : TransitRule → String
  | .eitherSlowPlanet => "eitherSlowPlanet"
  | .doubleTransit    => "doubleTransit"

private def outcomeKey {α : Type} (showVal : α → String) : Outcome α → String
  | .value v       => s!"value:{showVal v}"
  | .undefined r   => s!"undefined:{r}"
  | .conflict s cs => s!"conflict:{s}:{cs}"

private def modalityKey : KarmaModality → String
  | .dormant       => "dormant"
  | .adridha       => "adridha"
  | .dridhaAdridha => "dridha_adridha"
  | .dridha        => "dridha"

private def gunaKey : Guna → String
  | .sattva => "sattva"
  | .rajas  => "rajas"
  | .tamas  => "tamas"

private def tierKey : StrengthTier → String
  | .low      => "low"
  | .moderate => "moderate"
  | .high     => "high"

private def tattvaKey : Tattva → String
  | .agni => "agni" | .prithvi => "prithvi" | .vayu => "vayu" | .jala => "jala" | .akasha => "akasha"

private def strengthFullKey (s : StrengthResult) : String :=
  let hs := ",".intercalate (s.houseScores.map (fun p => s!"H{p.fst.val + 1}={p.snd}"))
  s!"[{hs}];total={s.totalBindus};avg={s.averageBindus};tier={tierKey s.tier}"

private def timingFullKey (e : LineageEntry) : String :=
  let t := e.result.timing
  let hs := ",".intercalate (t.timingHouses.map (fun h => s!"H{h.val + 1}"))
  let dd := ",".intercalate (t.activeDashaDrivers.map grahaName)
  let tr := ",".intercalate (t.activeTransitTriggers.map grahaName)
  s!"rule={transitRuleName t.transitRule};focal={t.usedFocalHouse};houses=[{hs}];dashaActive={t.dashaActive};transitActive={t.transitActive};isActive={t.isActive};dashaDrivers=[{dd}];transitTriggers=[{tr}]"

private def potentialFullKey (e : LineageEntry) : String :=
  let p := e.result.potential
  let cp := ",".intercalate (p.connectedPlanets.map grahaName)
  s!"has={p.hasPotential};count={p.connectionCount};connected=[{cp}]"

private def mechanismsKey (ms : List MechanismPath) : String :=
  ",".intercalate (ms.map (fun m => s!"{grahaName m.graha}({gunaKey m.guna}/{tattvaKey m.tattva})"))

def checkDim (dim : String) (pairs : List (String × String))
    (causes : List String) (cites : List SourceCitation) : List DivergenceItem :=
  if allEqualStr (pairs.map Prod.snd) then []
  else [{ dimension := dim, values := pairs, causes := causes, citations := cites }]

private def dedupStrs : List String → List String
  | []      => []
  | s :: ss =>
    let rest := dedupStrs ss
    if rest.contains s then rest else s :: rest

private def dedupCitations : List SourceCitation → List SourceCitation
  | []      => []
  | c :: cs =>
    let rest := dedupCitations cs
    if rest.contains c then rest else c :: rest

/-- Compute the exact set of `(target<-contributor)` cells that differ across `entries`. -/
private def differingBavCells (entries : List LineageEntry) : List String :=
  match entries with
  | [] | [_] => []
  | first :: rest =>
    SaptaGraha.all.flatMap (fun p =>
      Contributor.all.filterMap (fun c =>
        let base := first.spec.bavTable p c
        if rest.any (fun e => e.spec.bavTable p c != base) then
          some s!"{saptaName p}<-{contribName c}"
        else none))

/-- Run cross-lineage comparison across `specs` on identical inputs. -/
def diffLineages (specs : List LineageSpec) (chart : ChartSnapshot)
    (dasha : DashaState) (transits : TransitSnapshot) (query : Query) :
    LineageDiffReport :=
  let entries : List LineageEntry :=
    specs.map (fun s => { spec := s, result := evaluateWithLineage s chart dasha transits query })

  let bavTables    := dedupStrs (entries.map (fun e => e.spec.bavTableName))
  let transitRules := dedupStrs (entries.map (fun e => transitRuleName e.spec.defaultTransitRule))
  let focalFlags   := dedupStrs (entries.map (fun e => toString e.spec.useFocalHouseForTiming))
  let nodeAspFlags := dedupStrs (entries.map (fun e => toString e.spec.defaultNodeAspects))

  let diffCells := differingBavCells entries
  let bavDiffers := !diffCells.isEmpty
  let transitRuleDiffers := transitRules.length > 1
  let focalEffectiveDiffers := focalFlags.length > 1 && query.focalHouse.isSome
  let nodeAspDiffers := nodeAspFlags.length > 1

  let bavCauses :=
    if bavDiffers then
      [s!"BAV recensions differ ({bavTables}) on cells: {diffCells}"]
    else []
  let timingCauses :=
    (if transitRuleDiffers then [s!"transitRule differs: {transitRules}"] else []) ++
    (if focalEffectiveDiffers then [s!"useFocalHouseForTiming differs (focalHouse provided): {focalFlags}"] else []) ++
    (if nodeAspDiffers then [s!"nodeAspects differs: {nodeAspFlags}"] else [])
  let potentialCauses :=
    if nodeAspDiffers then [s!"nodeAspects differs: {nodeAspFlags}"] else []
  -- dominantGuna/mechanisms depend on activeDashaDrivers/connectedPlanets/karakas, NOT TransitRule!
  let gunaCauses :=
    (if focalEffectiveDiffers then [s!"useFocalHouseForTiming changes activeDashaDrivers: {focalFlags}"] else []) ++
    (if nodeAspDiffers then [s!"nodeAspects changes connected planets/drivers: {nodeAspFlags}"] else [])

  let bavCites := dedupCitations (entries.flatMap (fun e => [e.spec.bavCitation .moon, e.spec.bavCitation .venus]))
  let timCites := dedupCitations (
    (if transitRuleDiffers || focalEffectiveDiffers then entries.map (fun e => e.spec.transitCitation) else []) ++
    (if nodeAspDiffers then [citationGrahaDrishti] else []))
  let potCites := if nodeAspDiffers then [citationGrahaDrishti] else []

  let potPairs  := entries.map (fun e => (e.spec.id, potentialFullKey e))
  let savPairs  := entries.map (fun e => (e.spec.id, outcomeKey strengthFullKey e.result.strength))
  let timPairs  := entries.map (fun e => (e.spec.id, timingFullKey e))
  let basePairs := entries.map (fun e => (e.spec.id, outcomeKey modalityKey e.result.baselineModality))
  let finPairs  := entries.map (fun e => (e.spec.id, outcomeKey modalityKey e.result.finalModality))
  let gunaPairs := entries.map (fun e => (e.spec.id, outcomeKey gunaKey e.result.dominantGuna))
  let mechPairs := entries.map (fun e => (e.spec.id, outcomeKey mechanismsKey e.result.mechanisms))

  let strTierDiffers := !allEqualStr (entries.map (fun e => outcomeKey (fun s => tierKey s.tier) e.result.strength))
  let timActiveDiffers := !allEqualStr (entries.map (fun e => toString e.result.timing.isActive))
  let potHasDiffers := !allEqualStr (entries.map (fun e => toString e.result.potential.hasPotential))
  let modCauses :=
    (if strTierDiffers then bavCauses else []) ++
    (if timActiveDiffers then timingCauses else []) ++
    (if potHasDiffers then potentialCauses else [])
  let modCites := dedupCitations (
    (if strTierDiffers then bavCites else []) ++
    (if timActiveDiffers then timCites else []) ++
    (if potHasDiffers then potCites else []))

  let divs :=
    checkDim "potential"        potPairs  potentialCauses potCites ++
    checkDim "strength"         savPairs  bavCauses       bavCites ++
    checkDim "timing"           timPairs  timingCauses    timCites ++
    checkDim "baselineModality" basePairs modCauses       modCites ++
    checkDim "finalModality"    finPairs  modCauses       modCites ++
    checkDim "dominantGuna"     gunaPairs gunaCauses      (if nodeAspDiffers then [citationGrahaDrishti] else []) ++
    checkDim "mechanisms"       mechPairs gunaCauses      (if nodeAspDiffers then [citationGrahaDrishti] else [])

  {
    lineageIds  := specs.map (·.id)
    entries     := entries
    allAgree    := divs.isEmpty
    divergences := divs
  }

end TheoryOfLight.Lineages.Diff
