import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Philosophy
import TheoryOfLight.Core.Provenance
import TheoryOfLight.Core.Outcome
import TheoryOfLight.Rules.Parashari

/-!
# Mechanism Matrix (*Guna* & *Pancha Tattva* Pathways)

Maps dominant active planets to qualitative pathways of manifestation ("how it happens"),
citing *Maitri Upanishad* 3.5 & 5.2, *BPHS* Ch. 3 v. 20 & v. 22, and flagging
secondary extensions honestly (`Śvetāśvatara` 4.5 names colors only; Ch. 3 v. 20 covers
Mars–Saturn only; Ch. 3 v. 22 covers the 7 visible planets only).

Uses Catala-style conflict detection: if two distinct *Gunas* tie for top count
among dominant planets, returns `Outcome.conflict` instead of picking declaration order.
-/

namespace TheoryOfLight.Rules.Mechanisms

open TheoryOfLight.Core
open TheoryOfLight.Rules.Parashari

def citationKathaChariot : SourceCitation := {
  text        := .kathaUpanishad
  edition     := .traditionalUpanishad
  chapter     := 1
  verse       := "3.3-4"
  sanskritKey := "atmanam_rathinam_viddhi"
  school      := .parashari
  note        := "Chariot metaphor: senses=horses (tendencies), Buddhi=charioteer (Purushartha)"
}

/-- Qualitative pathway derived from a planet's *Guna*. -/
def gunaPathway : Guna → String
  | .sattva => "Grace & Dharma: wisdom, ethical effort, institutional support, mentorship, natural alignment"
  | .rajas  => "Desire & Strategy: networking, negotiation, skill acquisition, commerce, social ambition"
  | .tamas  => "Friction & Detachment: struggle, prolonged endurance, disruption, conflict, or letting go"

/-- Planet-specific nuance for the "how" description (from `PLAN.md`). -/
def grahaMechanismNuance : Graha → String
  | .sun     => "authority, leadership, visibility, institutional backing"
  | .moon    => "public connection, adaptability, intuition, nurturing support"
  | .jupiter => "consulting, teaching, finance, ethics, mentorship"
  | .mercury => "marketing, communication, trade, analysis, adaptability"
  | .venus   => "design, aesthetics, partnerships, diplomacy, negotiation"
  | .mars    => "bold initiative, competition, conflict, technical drive"
  | .saturn  => "slow build, heavy labor, endurance, service, initial delays"
  | .rahu    => "unconventional leaps, disruption, foreign/digital leverage"
  | .ketu    => "detachment, letting go, research, spiritual or niche focus"

/-- Elemental flavor associated with a *Pancha Tattva*. -/
def tattvaFlavor : Tattva → String
  | .agni    => "Agni (fire): decisive, catalytic, high-energy"
  | .prithvi => "Prithvi (earth): structured, practical, tangible"
  | .akasha  => "Akasha (space): expansive, conceptual, wide-reaching"
  | .jala    => "Jala (water): fluid, relational, intuitive"
  | .vayu    => "Vayu (air): mobile, variable, slow-building or shifting"

/-- Full cited mechanism pathway for a single dominant planet. -/
structure MechanismPath where
  graha : Graha
  guna : Guna
  tattva : Tattva
  strictTattva : Option Tattva
  pathway : String
  summary : String
  citations : List SourceCitation
  deriving Repr, DecidableEq, Inhabited

/-- Builds a fully cited `MechanismPath` for `g`. -/
def mechanismOfGraha (g : Graha) : MechanismPath :=
  let guna := grahaGuna g
  let tattva := grahaTattva g
  let strict := bphsStrictTattva g
  let nodeNote := match g with
    | .rahu | .ketu => " [note: Tamas/Tattva assignment is a secondary extension beyond BPHS Ch. 3 vv. 20 & 22]"
    | .sun  | .moon => " [note: Tattva assignment is a secondary extension beyond BPHS Ch. 3 v. 20]"
    | _             => ""
  {
    graha        := g
    guna         := guna
    tattva       := tattva
    strictTattva := strict
    pathway      := gunaPathway guna
    summary      := s!"{grahaMechanismNuance g}; element: {tattvaFlavor tattva}{nodeNote}"
    citations    := [citationGuna, citationGunaUpanishad, citationTattvaStrict]
  }

/-- Count how many planets in `gs` carry the given `Guna`. -/
def countGuna (gs : List Graha) (target : Guna) : Nat :=
  (gs.filter (fun g => grahaGuna g == target)).length

/-- Deduplicate a list of `Graha`s preserving first appearance order. -/
def dedupGrahas : List Graha → List Graha
  | []      => []
  | g :: gs =>
    let rest := dedupGrahas gs
    if rest.contains g then rest else g :: rest

/-- Ordered display label for a `Guna`. -/
def gunaLabel : Guna → String
  | .sattva => "Sattva"
  | .rajas  => "Rajas"
  | .tamas  => "Tamas"

/--
Resolves the dominant *Guna* among candidate planets:
- Empty list → `Outcome.undefined`
- Unique highest-count *Guna* → `Outcome.value` (all planets of that winning *Guna*)
- Two or three *Gunas* tied for highest count → **`Outcome.conflict`** (never silent order bias)
-/
def resolveDominantGuna (candidates : List Graha) : Outcome (Guna × List Graha) :=
  let unique := dedupGrahas candidates
  if unique.isEmpty then
    .undefined "No connected or active planets available to classify mechanism"
  else
    let cs := countGuna unique .sattva
    let cr := countGuna unique .rajas
    let ct := countGuna unique .tamas
    let maxC := Nat.max cs (Nat.max cr ct)
    let winners : List Guna :=
      (if cs == maxC then [.sattva] else []) ++
      (if cr == maxC then [.rajas]  else []) ++
      (if ct == maxC then [.tamas]  else [])
    match winners with
    | [w] =>
      .value (w, unique.filter (fun g => grahaGuna g == w))
    | ws  =>
      let names := ws.map (fun g => s!"{gunaLabel g} ({countGuna unique g})")
      .conflict "Tie between competing Gunas among dominant planets" names

end TheoryOfLight.Rules.Mechanisms
