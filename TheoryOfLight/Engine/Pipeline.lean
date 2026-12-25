import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Philosophy
import TheoryOfLight.Core.Outcome
import TheoryOfLight.Core.Chart
import TheoryOfLight.Rules.Ashtakavarga
import TheoryOfLight.Rules.Mechanisms
import TheoryOfLight.Rules.Degrees
import TheoryOfLight.Engine.Potential
import TheoryOfLight.Engine.Strength
import TheoryOfLight.Engine.Timing

/-!
# Full 4-Layer Analytical Pipeline (Lineage-Parameterized)

Synthesizes:
1. **Potential** (`Engine.Potential`)
2. **Strength** (`Engine.Strength` — accepts any verified `BavTable`)
3. **Timing** (`Engine.Timing` — accepts `useFocalHouse` + `config.transitRule`)
4. **Mechanism** (`Rules.Mechanisms`)
5. **Purushartha** (`FormalisationBoundary` adjustment citing *Katha Upanishad* 1.3.3–4)
-/

namespace TheoryOfLight.Engine.Pipeline

open TheoryOfLight.Core
open TheoryOfLight.Rules.Parashari
open TheoryOfLight.Rules.Ashtakavarga
open TheoryOfLight.Rules.Vimshottari
open TheoryOfLight.Rules.Mechanisms
open TheoryOfLight.Engine.Potential
open TheoryOfLight.Engine.Strength
open TheoryOfLight.Engine.Timing

/-- Baseline modality before applying `PurusharthaInput`. -/
def baseModality (hasPotential : Bool) (strengthTier : StrengthTier)
    (isTimingActive : Bool) : KarmaModality :=
  if !isTimingActive then
    .dormant
  else if !hasPotential then
    .adridha
  else
    match strengthTier with
    | .high     => .dridha
    | .moderate => .dridhaAdridha
    | .low      => .adridha

/--
Explicit *Purushartha* / *Kriyamana* boundary adjustment (*Katha Upanishad* 1.3.3–4):
- `dormant` stays `dormant` (free will cannot invent an inactive timing window).
- `dridha` stays `dridha` (firm karma resists alteration).
- `adridha` with `effort = .high` and `consciousAlignment = true` lifts to `dridhaAdridha`.
- `dridhaAdridha` lifts to `dridha` with aligned high effort, or softens to `adridha` with unaligned low effort.
-/
def applyPurushartha (p : PurusharthaInput) (m : KarmaModality) : KarmaModality :=
  match m with
  | .dormant => .dormant
  | .dridha  => .dridha
  | .adridha =>
    if p.effort == .high && p.consciousAlignment then .dridhaAdridha else .adridha
  | .dridhaAdridha =>
    if p.effort == .high && p.consciousAlignment then .dridha
    else if p.effort == .low && !p.consciousAlignment then .adridha
    else .dridhaAdridha

structure EvaluationResult where
  lineageId : String
  baselineModality : Outcome KarmaModality
  finalModality : Outcome KarmaModality
  dominantGuna : Outcome Guna
  mechanisms : Outcome (List MechanismPath)
  potential : PotentialResult
  strength : Outcome StrengthResult
  timing : TimingResult
  trace : DerivationTrace
  deriving Repr, DecidableEq

/-- Full lineage-parameterized 4-layer deductive evaluation. -/
def evaluateWith (lineageId : String) (table : BavTable)
    (moonCite : SourceCitation) (savCite : SourceCitation)
    (useFocalHouse : Bool) (chart : ChartSnapshot) (dasha : DashaState)
    (transits : TransitSnapshot) (query : Query) : EvaluationResult :=
  let pot := evaluatePotential chart query
  let str := evaluateStrengthWith table moonCite savCite chart query
  let tim := evaluateTimingWith useFocalHouse chart dasha transits query

  -- Mechanism candidates: prefer active Dasha drivers, then connected natal planets, then karakas
  let candidates :=
    if !tim.activeDashaDrivers.isEmpty then tim.activeDashaDrivers
    else if !pot.connectedPlanets.isEmpty then pot.connectedPlanets
    else query.karakas

  let (domGunaOut, mechOut, mechSteps) :
      Outcome Guna × Outcome (List MechanismPath) × List RuleStep :=
    match resolveDominantGuna candidates with
    | .value (w, winners) =>
      let paths := winners.map mechanismOfGraha
      let step : RuleStep := {
        ruleId   := "L4_MECHANISM_RESOLVED"
        layer    := "Mechanism"
        summary  := s!"Dominant Guna: {gunaLabel w} driven by {repr winners}"
        citation := citationGunaUpanishad
      }
      (.value w, .value paths, [step])
    | .undefined reason =>
      let step : RuleStep := {
        ruleId   := "L4_MECHANISM_UNDEFINED"
        layer    := "Mechanism"
        summary  := reason
        citation := citationGunaUpanishad
      }
      (.undefined reason, .undefined reason, [step])
    | .conflict summary cands =>
      let step : RuleStep := {
        ruleId   := "L4_MECHANISM_CONFLICT"
        layer    := "Mechanism"
        summary  := s!"{summary}: {cands}"
        citation := citationGunaUpanishad
      }
      (.conflict summary cands, .conflict summary cands, [step])

  let (baseOut, finalOut, purSteps) :
      Outcome KarmaModality × Outcome KarmaModality × List RuleStep :=
    match str.outcome with
    | .undefined reason =>
      (.undefined reason, .undefined reason, [{
        ruleId   := "P_SKIPPED_UNDEFINED_STRENGTH"
        layer    := "Synthesis"
        summary  := reason
        citation := citationKathaChariot
      }])
    | .conflict s cs =>
      (.conflict s cs, .conflict s cs, [{
        ruleId   := "P_SKIPPED_CONFLICT_STRENGTH"
        layer    := "Synthesis"
        summary  := s
        citation := citationKathaChariot
      }])
    | .value sRes =>
      let b := baseModality pot.hasPotential sRes.tier tim.isActive
      let f := applyPurushartha query.purushartha b
      let step : RuleStep := {
        ruleId   := if b == f then "P_PURUSHARTHA_UNCHANGED" else "P_PURUSHARTHA_ADJUSTED"
        layer    := "Purushartha"
        summary  := s!"Baseline={repr b}, effort={repr query.purushartha.effort}, conscious={query.purushartha.consciousAlignment} → Final={repr f}"
        citation := citationKathaChariot
      }
      (.value b, .value f, [step])

  let metaSteps : List RuleStep :=
    (if chart.config.school != .parashari then [{
      ruleId   := "META_UNIMPLEMENTED_SCHOOL"
      layer    := "Meta"
      summary  := s!"Note: school={repr chart.config.school} is recorded as metadata only; Parashari rules are currently executed"
      citation := citationLordship
    }] else []) ++
    (if chart.config.karakaScheme != .sthira then [{
      ruleId   := "META_UNIMPLEMENTED_KARAKA_SCHEME"
      layer    := "Meta"
      summary  := s!"Note: karakaScheme={repr chart.config.karakaScheme} is computed by 'lightctl details'; Layer 1 Potential still evaluates query.karakas"
      citation := if chart.config.karakaScheme == .chara8
                  then TheoryOfLight.Rules.Degrees.citationChara8
                  else TheoryOfLight.Rules.Degrees.citationChara7
    }] else []) ++
    (if chart.config.drishtiModel != .grahaDrishti then [{
      ruleId   := "META_UNIMPLEMENTED_DRISHTI_MODEL"
      layer    := "Meta"
      summary  := s!"Note: drishtiModel={repr chart.config.drishtiModel} is recorded as metadata only; Graha Drishti is currently executed"
      citation := citationGrahaDrishti
    }] else []) ++
    (if dasha.pratyantardasha.isSome && !chart.config.usePratyantardasha then [{
      ruleId   := "META_UNIMPLEMENTED_PRATYANTARDASHA"
      layer    := "Meta"
      summary  := "Note: pratyantardasha is recorded as metadata only (usePratyantardasha=false); Layer 3 evaluates mahadasha and antardasha"
      citation := citationVimshottari
    }] else [])

  let fullTrace :=
    (⟨metaSteps⟩ : DerivationTrace)
    |>.append pot.trace
    |>.append str.trace
    |>.append tim.trace
    |>.append ⟨mechSteps⟩
    |>.append ⟨purSteps⟩

  {
    lineageId        := lineageId
    baselineModality := baseOut
    finalModality    := finalOut
    dominantGuna     := domGunaOut
    mechanisms       := mechOut
    potential        := pot
    strength         := str.outcome
    timing           := tim
    trace            := fullTrace
  }

/-- Backward-compatible default evaluator (uses chart config + `bavOffsetsBJ`). -/
def evaluate (chart : ChartSnapshot) (dasha : DashaState)
    (transits : TransitSnapshot) (query : Query) : EvaluationResult :=
  evaluateWith "default" bavOffsets (citationBavBJ .moon) citationSav false chart dasha transits query

end TheoryOfLight.Engine.Pipeline
