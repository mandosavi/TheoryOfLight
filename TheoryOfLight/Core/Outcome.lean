import TheoryOfLight.Core.Provenance

/-!
# Outcomes & Proof-Carrying Derivation Traces (*Prakriyā*)

Borrows two proven patterns from formal legal/grammar systems:
1. Catala-style explicit three-way outcomes: `value | undefined | conflict`.
2. Vidyut-prakriya-style derivation traces listing every rule that fired,
   its textual provenance, and any cancellation/defeat notes.
-/

namespace TheoryOfLight.Core

/-- Three-way result ensuring overlapping or contradictory rules are never silently hidden. -/
inductive Outcome (α : Type) where
  | value (val : α)
  | undefined (reason : String)
  | conflict (summary : String) (candidates : List String)
  deriving Repr, DecidableEq

/-- A single cited inference step in a derivation trace. -/
structure RuleStep where
  ruleId : String
  layer : String
  summary : String
  citation : SourceCitation
  cancelled : Bool := false
  deriving Repr, DecidableEq, Inhabited

/-- Ordered, inspectable derivation trace (*prakriyā*). -/
structure DerivationTrace where
  steps : List RuleStep
  deriving Repr, DecidableEq, Inhabited

def DerivationTrace.empty : DerivationTrace := ⟨[]⟩

def DerivationTrace.append (a b : DerivationTrace) : DerivationTrace :=
  ⟨a.steps ++ b.steps⟩

/-- Bundles an explicit three-way outcome with the trace that justifies it. -/
structure TracedOutcome (α : Type) where
  outcome : Outcome α
  trace : DerivationTrace
  deriving Repr, DecidableEq

end TheoryOfLight.Core
