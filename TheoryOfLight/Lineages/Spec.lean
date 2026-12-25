import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Provenance
import TheoryOfLight.Rules.Parashari
import TheoryOfLight.Rules.Ashtakavarga
import TheoryOfLight.Rules.Vimshottari
import TheoryOfLight.Rules.Mechanisms
import TheoryOfLight.Rules.Degrees
import TheoryOfLight.Engine.Timing

/-!
# Pluggable Lineage Packs (`LineageSpec`)

Each classical treatise or modern teacher lives in its own isolated, citable
`LineageSpec` implementing one shared interface. Adding a new school (e.g.,
Jaimini, KP, Sanjay Rath, or *Siddhanta Darpana*) requires adding one record
and proving its BAV table is `Nodup` and conserves `SAV = 337`.

Initial verified packs:
1. `bphs_strict` — *BPHS* Santhanam (1984) / P.V.R. Narasimha Rao Parashara recension
2. `kn_rao` — K.N. Rao Parashari synthesis (`doubleTransit`, `focalHouse`, `chara7`, `nodeAspects = false`)
3. `brihat_jataka` — *Varāhamihira*, *Brihat Jataka* Ch. 9 (matches B.V. Raman 12/12)
4. `phaladeepika` — *Mantreśvara*, *Phaladeepika* Ch. 23 (Katapayadi-verified 2-cell swap vs. BJ)
-/

namespace TheoryOfLight.Lineages

open TheoryOfLight.Core
open TheoryOfLight.Rules.Parashari
open TheoryOfLight.Rules.Ashtakavarga
open TheoryOfLight.Rules.Vimshottari
open TheoryOfLight.Rules.Mechanisms
open TheoryOfLight.Rules.Degrees
open TheoryOfLight.Engine.Timing

/-- Self-contained, citable specification of a Jyotish lineage/recension. -/
structure LineageSpec where
  id : String
  name : String
  description : String
  bavTableName : String
  bavTable : BavTable
  bavCitation : SaptaGraha → SourceCitation
  savCitation : SourceCitation
  transitCitation : SourceCitation
  useFocalHouseForTiming : Bool
  defaultSchool : School := .parashari
  defaultDrishtiModel : DrishtiModel := .grahaDrishti
  defaultKarakaScheme : KarakaScheme
  defaultNodeAspects : Bool
  defaultTransitRule : TransitRule
  citations : List SourceCitation
  divergences : List String

/-- Apply a lineage's school-level rule policies onto a chart's `SchoolConfig`
    while preserving chart-level astronomy (`ayanamsa`, `nodeType`, `bphsEdition`). -/
def LineageSpec.applyConfig (spec : LineageSpec) (cfg : SchoolConfig) : SchoolConfig :=
  { cfg with
    school       := spec.defaultSchool
    drishtiModel := spec.defaultDrishtiModel
    karakaScheme := spec.defaultKarakaScheme
    nodeAspects  := spec.defaultNodeAspects
    transitRule  := spec.defaultTransitRule }

/-- List human-readable flag overrides when `spec.applyConfig` alters a user-provided chart config. -/
def LineageSpec.configOverrides (spec : LineageSpec) (orig : SchoolConfig) : List String :=
  (if orig.school != spec.defaultSchool then [s!"school: {repr orig.school} → {repr spec.defaultSchool}"] else []) ++
  (if orig.drishtiModel != spec.defaultDrishtiModel then [s!"drishtiModel: {repr orig.drishtiModel} → {repr spec.defaultDrishtiModel}"] else []) ++
  (if orig.karakaScheme != spec.defaultKarakaScheme then [s!"karakaScheme: {repr orig.karakaScheme} → {repr spec.defaultKarakaScheme}"] else []) ++
  (if orig.nodeAspects != spec.defaultNodeAspects then [s!"nodeAspects: {orig.nodeAspects} → {spec.defaultNodeAspects}"] else []) ++
  (if orig.transitRule != spec.defaultTransitRule then [s!"transitRule: {repr orig.transitRule} → {repr spec.defaultTransitRule}"] else [])

/-- 1. Strict Parashari (*BPHS* Santhanam 1984 / P.V.R. Narasimha Rao BAV recension). -/
def parashariStrictBphs : LineageSpec := {
  id                     := "bphs_strict"
  name                   := "Parashari (Strict BPHS)"
  description            := "BPHS Santhanam (1984): strict 7-planet aspects (no node 5/7/9), permissive OR slow-transit baseline, BPHS Ch. 66/PVR BAV table (4-cell diff vs. Brihat Jataka)."
  bavTableName           := "bphs_ch66_pvr"
  bavTable               := bavOffsetsBphs
  bavCitation            := citationBavBphs
  savCitation            := citationSav
  transitCitation        := citationGochara
  useFocalHouseForTiming := false
  defaultKarakaScheme    := .sthira
  defaultNodeAspects     := false
  defaultTransitRule     := .eitherSlowPlanet
  citations              := [citationLordship, citationDignitySapta, citationDignityNodes,
                             citationGrahaDrishti, citationVimshottari, citationBavBphs .moon,
                             citationBavBphs .venus, citationSav, citationGochara]
  divergences            := [
    "BAV: BPHS/PVR recension (Moon<-Jup [1,2,4,7,8,10,11], Moon<-Moon +9, Moon<-Mars -9, Venus<-Mars 4th)",
    "Aspects: strict BPHS Ch. 26 (no Rahu/Ketu 5/7/9)",
    "Timing: eitherSlowPlanet (OR) across all primaryHouses"
  ]
}

/-- 2. K.N. Rao Parashari Synthesis (`doubleTransit`, `focalHouse`, `chara7`). -/
def knRaoParashari : LineageSpec := {
  id                     := "kn_rao"
  name                   := "K.N. Rao (Parashari Synthesis)"
  description            := "Modern Bharatiya Vidya Bhavan synthesis: simultaneous Saturn+Jupiter Double Transit on focal house/lord, 7 Chara Karakas (chara7), no disputed Rahu/Ketu 5/7/9 aspects, BPHS/PVR BAV."
  bavTableName           := "bphs_ch66_pvr"
  bavTable               := bavOffsetsBphs
  bavCitation            := citationBavBphs
  savCitation            := citationSav
  transitCitation        := citationDoubleTransit
  useFocalHouseForTiming := true
  defaultKarakaScheme    := .chara7
  defaultNodeAspects     := false
  defaultTransitRule     := .doubleTransit
  citations              := [citationLordship, citationGrahaDrishti, citationVimshottari,
                             citationChara7, citationBavBphs .moon, citationBavBphs .venus, citationSav,
                             citationDoubleTransit]
  divergences            := [
    "Timing: doubleTransit (Saturn AND Jupiter simultaneously from Lagna)",
    "Timing houses: focalHouse narrowing when query specifies focalHouse",
    "Karakas: chara7 (K.N. Rao rejects 8-karaka Rahu; chara7 computed by 'lightctl details', Layer 1 Potential still evaluates query.karakas)",
    "BAV: BPHS/PVR recension (4-cell diff vs. Brihat Jataka)"
  ]
}

/-- 3. *Brihat Jataka* (Varāhamihira Ch. 9 — matches B.V. Raman's published chart 12/12). -/
def brihatJataka : LineageSpec := {
  id                     := "brihat_jataka"
  name                   := "Brihat Jataka (Varahamihira Ch. 9)"
  description            := "Varahamihira's Brihat Jataka Ch. 9 vv. 1–7 BAV tables (matches B.V. Raman's Hindu Predictive Astrology 12/12), strict 7-planet aspects, permissive OR slow-transit baseline."
  bavTableName           := "brihat_jataka_ch9"
  bavTable               := bavOffsetsBJ
  bavCitation            := citationBavBJ
  savCitation            := citationSav
  transitCitation        := citationGochara
  useFocalHouseForTiming := false
  defaultKarakaScheme    := .sthira
  defaultNodeAspects     := false
  defaultTransitRule     := .eitherSlowPlanet
  citations              := [citationLordship, citationGrahaDrishti, citationVimshottari,
                             citationBavBJ .moon, citationBavBJ .venus, citationSav, citationGochara]
  divergences            := [
    "BAV: BJ Ch. 9 (Moon<-Jup [1,4,7,8,10,11,12], Moon<-Moon no 9, Moon<-Mars +9, Venus<-Mars 5th)",
    "Aspects: strict 7-planet Graha Drishti",
    "Timing: eitherSlowPlanet (OR) across all primaryHouses"
  ]
}

/-- 4. *Phaladeepika* (Mantreśvara Ch. 23 — Katapayadi-verified 2-cell swap vs. BJ Ch. 9). -/
def phaladeepika : LineageSpec := {
  id                     := "phaladeepika"
  name                   := "Phaladeepika (Mantreswara Ch. 23)"
  description            := "Mantreswara's Phaladeepika Ch. 23 vv. 3–9 BAV tables decoded from verbatim Katapayadi Sanskrit (differs from BJ on Moon<-Jup & Venus<-Mars; differs from BPHS on Moon 9th swap)."
  bavTableName           := "phaladeepika_ch23"
  bavTable               := bavOffsetsPhaladeepika
  bavCitation            := citationBavPD
  savCitation            := citationSav
  transitCitation        := citationGochara
  useFocalHouseForTiming := false
  defaultKarakaScheme    := .sthira
  defaultNodeAspects     := false
  defaultTransitRule     := .eitherSlowPlanet
  citations              := [citationLordship, citationGrahaDrishti, citationVimshottari,
                             citationBavPD .moon, citationBavPD .venus, citationSav, citationGochara]
  divergences            := [
    "BAV: PD Ch. 23 (Moon<-Jup [1,2,4,7,8,10,11], Venus<-Mars [3,4,6,9,11,12], Moon 9th matches BJ)",
    "Aspects: strict 7-planet Graha Drishti",
    "Timing: eitherSlowPlanet (OR) across all primaryHouses"
  ]
}

/-- All registered built-in lineage packs (order preserved for `lightctl lineages`). -/
def allLineages : List LineageSpec :=
  [parashariStrictBphs, knRaoParashari, brihatJataka, phaladeepika]

/-- Lookup a lineage pack by its exact string identifier. -/
def lookupLineage (id : String) : Option LineageSpec :=
  allLineages.find? (fun s => s.id == id)

def dedupCitations (xs : List SourceCitation) : List SourceCitation :=
  let rec go (seen acc : List SourceCitation) : List SourceCitation → List SourceCitation
    | []      => acc.reverse
    | c :: cs =>
      if seen.any (fun x => decide (x = c)) then go seen acc cs
      else go (c :: seen) (c :: acc) cs
  go [] [] xs

/-- Complete, deduplicated registry of all `SourceCitation` records across core rules,
    Upanishadic mappings, timing rules, and registered lineage packs (`lightctl citations`). -/
def allUniqueCitations : List SourceCitation :=
  dedupCitations (
    [ citationLordship
    , citationDignitySapta
    , citationDignityNodes
    , citationGrahaDrishti
    , citationGuna
    , citationGunaUpanishad
    , citationTattvaStrict
    , citationVimshottari
    , citationDashaYearBasis
    , citationNavamsha
    , citationDashamsha
    , citationDeepDignity
    , citationCombustion
    , citationCombustionMoon
    , citationChara7
    , citationChara8
    , citationKathaChariot
    , citationGochara
    , citationDoubleTransit
    , citationSav
    ]
    ++ SaptaGraha.all.map citationBavBphs
    ++ SaptaGraha.all.map citationBavBJ
    ++ SaptaGraha.all.map citationBavPD
    ++ allLineages.flatMap (·.citations)
  )

end TheoryOfLight.Lineages
