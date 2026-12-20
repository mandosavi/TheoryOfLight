/-!
# Upanishadic & Philosophical Types

Encodes the Upanishadic foundation (Svetasvatara, Maitri, and Katha Upanishads)
and isolates free will (*Purushartha* / *Kriyamana Karma*) as an explicit
`FormalisationBoundary` input rather than a hidden axiom.
-/

namespace TheoryOfLight.Core

/-- The three Gunas (*Svetasvatara* & *Maitri* Upanishads). -/
inductive Guna where
  | sattva
  | rajas
  | tamas
  deriving Repr, DecidableEq, BEq, Inhabited

/-- The five elements (*Pancha Tattvas*). -/
inductive Tattva where
  | agni
  | prithvi
  | vayu
  | jala
  | akasha
  deriving Repr, DecidableEq, BEq, Inhabited

/-- The three classical strata of Karma. -/
inductive KarmaType where
  | sanchita
  | prarabdha
  | kriyamana
  deriving Repr, DecidableEq, BEq, Inhabited

/-- Manifestation / fixity tier derived by the 4-layer analytical engine. -/
inductive KarmaModality where
  | dormant
  | adridha
  | dridhaAdridha
  | dridha
  deriving Repr, DecidableEq, BEq, Inhabited

/-- Qualitative ordering on certainty/fixity tiers. -/
def KarmaModality.rank : KarmaModality → Nat
  | .dormant       => 0
  | .adridha       => 1
  | .dridhaAdridha => 2
  | .dridha        => 3

/-- Effort / alignment level of the charioteer (*Buddhi* / *Purushartha*). -/
inductive EffortLevel where
  | low
  | moderate
  | high
  deriving Repr, DecidableEq, BEq, Inhabited

/--
`FormalisationBoundary`: Free will (*Kriyamana* / *Purushartha*) and conscious
awareness (*Buddhi* in *Katha Upanishad* 1.3.3–4). Kept as an explicit typed
input parameter so contemplative/human factors never sneak in as axioms.
-/
structure PurusharthaInput where
  effort : EffortLevel
  consciousAlignment : Bool
  note : String := ""
  deriving Repr, DecidableEq, Inhabited

end TheoryOfLight.Core
