import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Philosophy
import TheoryOfLight.Core.Outcome
import TheoryOfLight.Core.Chart
import TheoryOfLight.Rules.Mechanisms
import TheoryOfLight.Engine.Potential
import TheoryOfLight.Engine.Strength
import TheoryOfLight.Engine.Timing

/-!
# Full 4-Layer Analytical Pipeline

Synthesizes:
1. **Potential** (`Engine.Potential`)
2. **Strength** (`Engine.Strength`)
3. **Timing** (`Engine.Timing`)
4. **Mechanism** (`Rules.Mechanisms`)
5. **Purushartha** (`FormalisationBoundary` adjustment citing *Katha Upanishad* 1.3.3–4)

Every call returns a complete, inspectable `EvaluationResult` with a full `DerivationTrace`.
-/

namespace TheoryOfLight.Engine.Pipeline

open TheoryOfLight.Core
open TheoryOfLight.Rules.Parashari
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
  baselineModality : Outcome KarmaModality
  finalModality : Outcome KarmaModality
  dominantGuna : Outcome Guna
  mechanisms : Outcome (List MechanismPath)
  potential : PotentialResult
  strength : Outcome StrengthResult
  timing : TimingResult
  trace : DerivationTrace
  deriving Repr, DecidableEq

/-- Full 4-layer deductive evaluation returning outcome + proof-carrying trace. -/
def evaluate (chart : ChartSnapshot) (dasha : DashaState)
    (transits : TransitSnapshot) (query : Query) : EvaluationResult :=
  let pot := evaluatePotential chart query
  let str := evaluateStrength chart query
  let tim := evaluateTiming chart dasha transits query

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

  let fullTrace :=
    pot.trace
    |>.append str.trace
    |>.append tim.trace
    |>.append ⟨mechSteps⟩
    |>.append ⟨purSteps⟩

  {
    baselineModality := baseOut
    finalModality    := finalOut
    dominantGuna     := domGunaOut
    mechanisms       := mechOut
    potential        := pot
    strength         := str.outcome
    timing           := tim
    trace            := fullTrace
  }

end TheoryOfLight.Engine.Pipeline
