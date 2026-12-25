/-!
# Provenance, Citations & School Configuration

Key lessons from classical textual criticism:
- *BPHS* editions (Santhanam 97-ch. vs. G.C. Sharma) shift by +1 to +2 chapters.
- Ayanamsa, Parashari vs. Jaimini, Karaka count (7 vs. 8), node type
  (mean vs. true), and disputed node aspects must always be explicit metadata.
-/

namespace TheoryOfLight.Core

/-- Canonical source text identifier. -/
inductive TextId where
  | bphs
  | brihatJataka
  | phaladeepika
  | jatakaParijata
  | saravali
  | suryaSiddhanta
  | kathaUpanishad
  | svetasvataraUpanishad
  | maitriUpanishad
  | chandogyaUpanishad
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

/-- Explicit Gochara transit triggering rule (never conflate loose OR with strict AND). -/
inductive TransitRule where
  /-- Permissive baseline: *either* transiting Saturn *or* Jupiter hits queried signs/lords. -/
  | eitherSlowPlanet
  /-- Strict classical synthesis (K.N. Rao Double Transit): *both* Saturn *and* Jupiter must hit simultaneously. -/
  | doubleTransit
  deriving Repr, DecidableEq, BEq, Inhabited

/-- Explicit school & calculation configuration attached to every evaluation. -/
structure SchoolConfig where
  school : School
  bphsEdition : Edition
  ayanamsa : Ayanamsa
  karakaScheme : KarakaScheme
  drishtiModel : DrishtiModel
  nodeType : NodeType
  /-- Strict BPHS Ch. 26 assigns special aspects only to Mars, Jupiter, Saturn (`false`).
      Modern North Indian Parashari lineages also assign 5/7/9 to Rahu/Ketu (`true`). -/
  nodeAspects : Bool := false
  /-- Explicit transit-triggering strictness policy (`eitherSlowPlanet` by default for JSON backward compatibility). -/
  transitRule : TransitRule := .eitherSlowPlanet
  /-- Opt-in flag to include *Pratyantardasha* in Layer 3 Dasha candidate matching (`false` by default). -/
  usePratyantardasha : Bool := false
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
