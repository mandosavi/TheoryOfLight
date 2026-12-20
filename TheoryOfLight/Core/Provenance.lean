/-!
# Provenance, Citations & School Configuration

Key lessons from classical textual criticism:
- *BPHS* editions (Santhanam 97-ch. vs. G.C. Sharma) shift by +1 to +2 chapters.
- Ayanamsa, Parashari vs. Jaimini, Karaka count (7 vs. 8), and node type
  (mean vs. true) must always be explicit metadata, never implicit defaults.
-/

namespace TheoryOfLight.Core

/-- Canonical source text identifier. -/
inductive TextId where
  | bphs
  | phaladeepika
  | jatakaParijata
  | saravali
  | kathaUpanishad
  | svetasvataraUpanishad
  | maitriUpanishad
  deriving Repr, DecidableEq, BEq, Inhabited

/-- Specific printed or digital edition to avoid chapter-offset confusion. -/
inductive Edition where
  | santhanam1984
  | gcSharma
  | subrahmanyaSastri
  | traditionalUpanishad
  | unspecified
  deriving Repr, DecidableEq, BEq, Inhabited

/-- Astrological school / rule namespace. -/
inductive School where
  | parashari
  | jaimini
  | kp
  deriving Repr, DecidableEq, BEq, Inhabited

/-- Explicit ayanamsa selection stored with every chart snapshot. -/
inductive Ayanamsa where
  | lahiri
  | trueCitra
  | kp
  | raman
  | faganBradley
  | pushyaPaksha
  deriving Repr, DecidableEq, BEq, Inhabited

inductive KarakaScheme where
  | sthira
  | chara7
  | chara8
  deriving Repr, DecidableEq, BEq, Inhabited

inductive DrishtiModel where
  | grahaDrishti
  | rashiDrishti
  deriving Repr, DecidableEq, BEq, Inhabited

inductive NodeType where
  | mean
  | trueNode
  deriving Repr, DecidableEq, BEq, Inhabited

/-- Explicit school & calculation configuration attached to every evaluation. -/
structure SchoolConfig where
  school : School
  bphsEdition : Edition
  ayanamsa : Ayanamsa
  karakaScheme : KarakaScheme
  drishtiModel : DrishtiModel
  nodeType : NodeType
  deriving Repr, DecidableEq, BEq, Inhabited

/-- Typed provenance citation attached to every classical rule and trace step. -/
structure SourceCitation where
  text : TextId
  edition : Edition
  chapter : Nat
  verse : String
  sanskritKey : String := ""
  school : School := .parashari
  disputed : Bool := false
  note : String := ""
  deriving Repr, DecidableEq, BEq, Inhabited

end TheoryOfLight.Core
