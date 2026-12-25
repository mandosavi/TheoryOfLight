import Lean.Data.Json
import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Philosophy
import TheoryOfLight.Core.Provenance
import TheoryOfLight.Core.Outcome
import TheoryOfLight.Core.Chart
import TheoryOfLight.Rules.Ashtakavarga
import TheoryOfLight.Rules.Vimshottari
import TheoryOfLight.Rules.Mechanisms
import TheoryOfLight.Rules.Degrees
import TheoryOfLight.Engine.Potential
import TheoryOfLight.Engine.Strength
import TheoryOfLight.Engine.Timing
import TheoryOfLight.Engine.Pipeline
import TheoryOfLight.Lineages.Spec
import TheoryOfLight.Lineages.Diff

/-!
# JSON Codecs for `lightctl`

Uses Lean 4's built-in `Lean.Data.Json` (zero external dependencies).
Longitude parser accepts **either**:
- Exact integer arcseconds: `487800`
- Friendly DMS object: `{"sign": "leo", "deg": 15, "min": 30, "sec": 0}`
  (strictly range-checked: `deg ∈ 0..29`, `min ∈ 0..59`, `sec ∈ 0..59`).
-/

namespace TheoryOfLight.IO.JsonCodec

open Lean (Json ToJson toJson FromJson fromJson?)
open TheoryOfLight.Core
open TheoryOfLight.Rules.Ashtakavarga
open TheoryOfLight.Rules.Mechanisms
open TheoryOfLight.Engine.Potential
open TheoryOfLight.Engine.Strength
open TheoryOfLight.Engine.Timing
open TheoryOfLight.Engine.Pipeline
open TheoryOfLight.Lineages
open TheoryOfLight.Lineages.Diff

/-! ## String Encoders / Decoders for Core Enums -/

def grahaToStr : Graha → String
  | .sun => "sun" | .moon => "moon" | .mars => "mars" | .mercury => "mercury"
  | .jupiter => "jupiter" | .venus => "venus" | .saturn => "saturn"
  | .rahu => "rahu" | .ketu => "ketu"

def grahaOfStr : String → Except String Graha
  | "sun" => .ok .sun | "moon" => .ok .moon | "mars" => .ok .mars
  | "mercury" => .ok .mercury | "jupiter" => .ok .jupiter | "venus" => .ok .venus
  | "saturn" => .ok .saturn | "rahu" => .ok .rahu | "ketu" => .ok .ketu
  | other => .error s!"Unknown graha '{other}'"

def saptaToStr : SaptaGraha → String
  | .sun => "sun" | .moon => "moon" | .mars => "mars" | .mercury => "mercury"
  | .jupiter => "jupiter" | .venus => "venus" | .saturn => "saturn"

def rashiToStr : Rashi → String
  | .aries => "aries" | .taurus => "taurus" | .gemini => "gemini" | .cancer => "cancer"
  | .leo => "leo" | .virgo => "virgo" | .libra => "libra" | .scorpio => "scorpio"
  | .sagittarius => "sagittarius" | .capricorn => "capricorn"
  | .aquarius => "aquarius" | .pisces => "pisces"

def rashiOfStr : String → Except String Rashi
  | "aries" => .ok .aries | "taurus" => .ok .taurus | "gemini" => .ok .gemini
  | "cancer" => .ok .cancer | "leo" => .ok .leo | "virgo" => .ok .virgo
  | "libra" => .ok .libra | "scorpio" => .ok .scorpio | "sagittarius" => .ok .sagittarius
  | "capricorn" => .ok .capricorn | "aquarius" => .ok .aquarius | "pisces" => .ok .pisces
  | other => .error s!"Unknown rashi '{other}'"

def gunaToStr : Guna → String
  | .sattva => "sattva" | .rajas => "rajas" | .tamas => "tamas"

def tattvaToStr : Tattva → String
  | .agni => "agni" | .prithvi => "prithvi" | .vayu => "vayu" | .jala => "jala" | .akasha => "akasha"

def modalityToStr : KarmaModality → String
  | .dormant => "dormant" | .adridha => "adridha" | .dridhaAdridha => "dridha_adridha" | .dridha => "dridha"

def strengthTierToStr : StrengthTier → String
  | .low => "low" | .moderate => "moderate" | .high => "high"

def effortOfStr : String → Except String EffortLevel
  | "low" => .ok .low | "moderate" => .ok .moderate | "high" => .ok .high
  | other => .error s!"Unknown effort level '{other}' (expected low|moderate|high)"

def schoolToStr : School → String
  | .parashari => "parashari" | .jaimini => "jaimini" | .kp => "kp"

def schoolOfStr : String → Except String School
  | "parashari" => .ok .parashari | "jaimini" => .ok .jaimini | "kp" => .ok .kp
  | other => .error s!"Unknown school '{other}'"

def editionToStr : Edition → String
  | .santhanam1984 => "santhanam1984" | .gcSharma => "gcSharma"
  | .subrahmanyaSastri => "subrahmanyaSastri"
  | .traditionalUpanishad => "traditionalUpanishad" | .unspecified => "unspecified"

def editionOfStr : String → Except String Edition
  | "santhanam1984" => .ok .santhanam1984 | "gcSharma" => .ok .gcSharma
  | "subrahmanyaSastri" => .ok .subrahmanyaSastri
  | "traditionalUpanishad" => .ok .traditionalUpanishad | "unspecified" => .ok .unspecified
  | other => .error s!"Unknown edition '{other}'"

def ayanamsaOfStr : String → Except String Ayanamsa
  | "lahiri" => .ok .lahiri | "trueCitra" => .ok .trueCitra | "kp" => .ok .kp
  | "raman" => .ok .raman | "faganBradley" => .ok .faganBradley
  | "pushyaPaksha" => .ok .pushyaPaksha
  | other => .error s!"Unknown ayanamsa '{other}'"

def karakaSchemeToStr : KarakaScheme → String
  | .sthira => "sthira" | .chara7 => "chara7" | .chara8 => "chara8"

def karakaSchemeOfStr : String → Except String KarakaScheme
  | "sthira" => .ok .sthira | "chara7" => .ok .chara7 | "chara8" => .ok .chara8
  | other => .error s!"Unknown karakaScheme '{other}'"

def drishtiModelOfStr : String → Except String DrishtiModel
  | "grahaDrishti" => .ok .grahaDrishti | "rashiDrishti" => .ok .rashiDrishti
  | other => .error s!"Unknown drishtiModel '{other}'"

def nodeTypeOfStr : String → Except String NodeType
  | "mean" => .ok .mean | "trueNode" => .ok .trueNode
  | other => .error s!"Unknown nodeType '{other}'"

def transitRuleToStr : TransitRule → String
  | .eitherSlowPlanet => "eitherSlowPlanet"
  | .doubleTransit    => "doubleTransit"

def transitRuleOfStr : String → Except String TransitRule
  | "eitherSlowPlanet" => .ok .eitherSlowPlanet
  | "doubleTransit"    => .ok .doubleTransit
  | other => .error s!"Unknown transitRule '{other}' (expected eitherSlowPlanet|doubleTransit)"

def dashaYearBasisOfStr (raw : String) : Except String TheoryOfLight.Rules.Vimshottari.DashaYearBasis :=
  match raw.toLower with
  | "gregorian" | "gregorian_365.2425" => .ok .gregorian365_2425
  | "julian"    | "julian_365.25"      => .ok .julian365_25
  | "sidereal"  | "sidereal_365.256363" => .ok .sidereal365_256363
  | "savana"    | "savana360" | "savana_360" => .ok .savana360
  | s => .error s!"Unknown dasha year basis '{s}'. Valid: gregorian (gregorian_365.2425), julian (julian_365.25), sidereal (sidereal_365.256363), savana / savana360 (savana_360)"

def textIdToStr : TextId → String
  | .bphs => "BPHS" | .brihatJataka => "BrihatJataka" | .phaladeepika => "Phaladeepika"
  | .jatakaParijata => "JatakaParijata" | .saravali => "Saravali"
  | .suryaSiddhanta => "SuryaSiddhanta"
  | .kathaUpanishad => "KathaUpanishad" | .svetasvataraUpanishad => "SvetasvataraUpanishad"
  | .maitriUpanishad => "MaitriUpanishad" | .chandogyaUpanishad => "ChandogyaUpanishad"

/-! ## Strict Longitude Parser (`arcsec` or `{sign, deg, min, sec}`) -/

private def parseOptionalNat (j : Json) (field : String) (defaultVal : Nat) : Except String Nat :=
  match j.getObjVal? field with
  | .error _ => .ok defaultVal
  | .ok (.num n) =>
    if n.exponent != 0 || n.mantissa < 0 then
      .error s!"{field} must be a non-negative integer"
    else
      .ok n.mantissa.toNat
  | .ok _ => .error s!"{field} must be a non-negative integer"

private def parseOptionalBool (j : Json) (field : String) (defaultVal : Bool) : Except String Bool :=
  match j.getObjVal? field with
  | .error _      => .ok defaultVal
  | .ok (.bool b) => .ok b
  | .ok _         => .error s!"{field} must be a boolean"

private def parseOptionalString (j : Json) (field : String) (defaultVal : String) : Except String String :=
  match j.getObjVal? field with
  | .error _     => .ok defaultVal
  | .ok (.str s) => .ok s
  | .ok _        => .error s!"{field} must be a string"

def parseArcsec (j : Json) : Except String Arcsec := do
  match j with
  | .num n =>
    if n.exponent != 0 || n.mantissa < 0 then
      .error "arcsec must be a non-negative integer"
    else
      let v := n.mantissa.toNat
      if h : v < fullCircleArcsec then .ok ⟨v, h⟩
      else .error s!"arcsec {v} out of range [0, {fullCircleArcsec - 1}]"
  | .obj _ =>
    let signStr ← j.getObjValAs? String "sign"
    let r ← rashiOfStr signStr.toLower
    let deg ← j.getObjValAs? Nat "deg"
    let min ← parseOptionalNat j "min" 0
    let sec ← parseOptionalNat j "sec" 0
    if deg ≥ 30 then .error s!"deg {deg} out of range [0, 29]"
    else if min ≥ 60 then .error s!"min {min} out of range [0, 59]"
    else if sec ≥ 60 then .error s!"sec {sec} out of range [0, 59]"
    else
      let total := (r.toFin.val * 30 + deg) * 3600 + min * 60 + sec
      if h : total < fullCircleArcsec then .ok ⟨total, h⟩
      else .error s!"computed arcsec {total} out of range"
  | _ => .error "Expected integer arcsec or {sign, deg, min, sec} object"

/-! ## Input Decoders -/

def parseSchoolConfig (j : Json) : Except String SchoolConfig := do
  let school       ← schoolOfStr (← j.getObjValAs? String "school")
  let bphsEdition  ← editionOfStr (← j.getObjValAs? String "bphsEdition")
  let ayanamsa     ← ayanamsaOfStr (← j.getObjValAs? String "ayanamsa")
  let karakaScheme ← karakaSchemeOfStr (← j.getObjValAs? String "karakaScheme")
  let drishtiModel ← drishtiModelOfStr (← j.getObjValAs? String "drishtiModel")
  let nodeType     ← nodeTypeOfStr (← j.getObjValAs? String "nodeType")
  let nodeAspects  ← parseOptionalBool j "nodeAspects" false
  let transitRule  ← match j.getObjVal? "transitRule" with
    | .error _     => .ok .eitherSlowPlanet
    | .ok (.str s) => transitRuleOfStr s
    | .ok _        => .error "transitRule must be a string (eitherSlowPlanet|doubleTransit)"
  let usePratyantardasha ← parseOptionalBool j "usePratyantardasha" false
  .ok { school, bphsEdition, ayanamsa, karakaScheme, drishtiModel, nodeType, nodeAspects, transitRule, usePratyantardasha }

def parseLongitudes (j : Json) : Except String (Graha → Arcsec) := do
  let sun     ← parseArcsec (← j.getObjVal? "sun")
  let moon    ← parseArcsec (← j.getObjVal? "moon")
  let mars    ← parseArcsec (← j.getObjVal? "mars")
  let mercury ← parseArcsec (← j.getObjVal? "mercury")
  let jupiter ← parseArcsec (← j.getObjVal? "jupiter")
  let venus   ← parseArcsec (← j.getObjVal? "venus")
  let saturn  ← parseArcsec (← j.getObjVal? "saturn")
  let rahu    ← parseArcsec (← j.getObjVal? "rahu")
  let ketu    ← parseArcsec (← j.getObjVal? "ketu")
  .ok fun
    | .sun => sun | .moon => moon | .mars => mars | .mercury => mercury
    | .jupiter => jupiter | .venus => venus | .saturn => saturn
    | .rahu => rahu | .ketu => ketu

def parseChart (j : Json) : Except String ChartSnapshot := do
  let chartId    ← j.getObjValAs? String "chartId"
  let config     ← parseSchoolConfig (← j.getObjVal? "config")
  let lagnaLon   ← parseArcsec (← j.getObjVal? "lagna")
  let longitudes ← parseLongitudes (← j.getObjVal? "longitudes")
  .ok { chartId, config, lagnaLon, longitudes }

def parseDasha (j : Json) : Except String DashaState := do
  let m ← grahaOfStr (← j.getObjValAs? String "mahadasha").toLower
  let a ← grahaOfStr (← j.getObjValAs? String "antardasha").toLower
  let p ← match j.getObjVal? "pratyantardasha" with
    | .error _     => .ok none
    | .ok .null    => .ok none
    | .ok (.str s) => .ok (some (← grahaOfStr s.toLower))
    | .ok _        => .error "pratyantardasha must be a graha string or null"
  .ok { mahadasha := m, antardasha := a, pratyantardasha := p }

def parseTransits (j : Json) : Except String TransitSnapshot := do
  let saturn  ← rashiOfStr (← j.getObjValAs? String "saturn").toLower
  let jupiter ← rashiOfStr (← j.getObjValAs? String "jupiter").toLower
  let rahu    ← rashiOfStr (← j.getObjValAs? String "rahu").toLower
  let ketu    ← rashiOfStr (← j.getObjValAs? String "ketu").toLower
  .ok { saturn, jupiter, rahu, ketu }

def parseBhava1Based (n : Nat) : Except String Bhava :=
  if h : 1 ≤ n ∧ n ≤ 12 then .ok ⟨n - 1, by omega⟩
  else .error s!"House number {n} out of range [1, 12]"

def parseQuery (j : Json) : Except String Query := do
  let id    ← j.getObjValAs? String "id"
  let label ← j.getObjValAs? String "label"
  let rawHouses ← j.getObjValAs? (List Nat) "primaryHouses"
  let primaryHouses ← rawHouses.mapM parseBhava1Based
  let focalHouse ← match j.getObjVal? "focalHouse" with
    | .ok (.num n) =>
      if n.exponent != 0 || n.mantissa < 0 then
        .error "focalHouse: must be an integer in [1, 12]"
      else
        match parseBhava1Based n.mantissa.toNat with
        | .ok bh   => .ok (some bh)
        | .error e => .error s!"focalHouse: {e}"
    | .ok .null => .ok none
    | .ok _     => .error "focalHouse: must be an integer in [1, 12] or null"
    | .error _  => .ok none
  let rawKarakas ← j.getObjValAs? (List String) "karakas"
  let karakas ← rawKarakas.mapM (fun s => grahaOfStr s.toLower)
  let pj ← j.getObjVal? "purushartha"
  let effort ← effortOfStr (← pj.getObjValAs? String "effort").toLower
  let consciousAlignment ← pj.getObjValAs? Bool "consciousAlignment"
  let note ← parseOptionalString pj "note" ""
  .ok { id, label, primaryHouses, karakas, purushartha := { effort, consciousAlignment, note }, focalHouse }

structure DashaInput where
  elapsedSeconds : Nat
  basis : TheoryOfLight.Rules.Vimshottari.DashaYearBasis := .gregorian365_2425
  basisDefaulted : Bool := false
  deriving Repr, DecidableEq

inductive DashaSource where
  | explicit (state : DashaState)
  | derived  (input : DashaInput)
  deriving Repr, DecidableEq

def parseDashaInput (j : Json) : Except String DashaInput := do
  let elapsedSeconds ← match j.getObjVal? "elapsedSeconds" with
    | .ok (.num n) =>
      if n.exponent != 0 || n.mantissa < 0 then
        .error "dashaInput.elapsedSeconds must be a non-negative integer"
      else
        .ok n.mantissa.toNat
    | .ok _    => .error "dashaInput.elapsedSeconds must be a non-negative integer"
    | .error _ => .error "dashaInput.elapsedSeconds is required"
  let (basis, basisDefaulted) ← match j.getObjVal? "basis" with
    | .error _     => .ok (.gregorian365_2425, true)
    | .ok .null    => .ok (.gregorian365_2425, true)
    | .ok (.str s) => do
      let b ← dashaYearBasisOfStr s
      pure (b, false)
    | .ok _        => .error "dashaInput.basis must be a string or null"
  .ok { elapsedSeconds, basis, basisDefaulted }

def resolveDashaSource (chart : ChartSnapshot) (src : DashaSource) :
    DashaState × List RuleStep :=
  match src with
  | .explicit ds => (ds, [])
  | .derived inp =>
    let r := TheoryOfLight.Rules.Vimshottari.computeVimshottariAt
               (chart.longitudes .moon) inp.elapsedSeconds inp.basis
    let ds : DashaState := {
      mahadasha       := r.mahadasha
      antardasha      := r.antardasha
      pratyantardasha := some r.pratyantardasha
    }
    let defaultNote := if inp.basisDefaulted then " (basis defaulted)" else ""
    let step : RuleStep := {
      ruleId   := "L3_VIMSHOTTARI_DERIVED"
      layer    := "Timing"
      summary  := s!"Derived exact Vimshottari at elapsedSeconds={inp.elapsedSeconds} using basis={inp.basis.label}{defaultNote}: nakshatra={r.birthNakshatra.val + 1}, pada={r.birthPada.val + 1}, birthBalance={r.birthBalanceYears.num}/{r.birthBalanceYears.den} yr -> {grahaToStr r.mahadasha}/{grahaToStr r.antardasha}/{grahaToStr r.pratyantardasha}"
      citation := TheoryOfLight.Rules.Vimshottari.citationVimshottari
    }
    let basisStep : RuleStep := {
      ruleId   := "L3_DASHA_YEAR_BASIS"
      layer    := "Meta"
      summary  := s!"Calendar conversion basis={inp.basis.label}{defaultNote} ({inp.basis.daysNum}/{inp.basis.daysDen} days/year)"
      citation := TheoryOfLight.Rules.Vimshottari.citationDashaYearBasis
    }
    (ds, [step, basisStep])

structure EvalBundle where
  dashaSource : DashaSource
  transits : TransitSnapshot
  query : Query

def parseEvalBundle (j : Json) : Except String EvalBundle := do
  let hasDasha      := (j.getObjVal? "dasha").isOk
  let hasDashaInput := (j.getObjVal? "dashaInput").isOk
  let dashaSource ←
    if hasDasha && hasDashaInput then
      .error "Specify either 'dasha' or 'dashaInput', not both"
    else if hasDasha then
      match j.getObjVal? "dasha" with
      | .ok dj   => do pure (.explicit (← parseDasha dj))
      | .error e => .error e
    else if hasDashaInput then
      match j.getObjVal? "dashaInput" with
      | .ok ij   => do pure (.derived (← parseDashaInput ij))
      | .error e => .error e
    else
      .error "Missing required 'dasha' or 'dashaInput' field"
  let transits ← parseTransits (← j.getObjVal? "transits")
  let query    ← parseQuery (← j.getObjVal? "query")
  .ok { dashaSource, transits, query }

/-! ## Output Encoders -/

def citationToJson (c : SourceCitation) : Json :=
  Json.mkObj [
    ("text",        toJson (textIdToStr c.text)),
    ("edition",     toJson (editionToStr c.edition)),
    ("chapter",     toJson c.chapter),
    ("verse",       toJson c.verse),
    ("sanskritKey", toJson c.sanskritKey),
    ("school",      toJson (schoolToStr c.school)),
    ("disputed",    toJson c.disputed),
    ("note",        toJson c.note)
  ]

def ruleStepToJson (s : RuleStep) : Json :=
  Json.mkObj [
    ("ruleId",    toJson s.ruleId),
    ("layer",     toJson s.layer),
    ("summary",   toJson s.summary),
    ("cancelled", toJson s.cancelled),
    ("citation",  citationToJson s.citation)
  ]

def outcomeToJson {α : Type} (enc : α → Json) : Outcome α → Json
  | .value v =>
    Json.mkObj [("status", toJson "value"), ("value", enc v)]
  | .undefined reason =>
    Json.mkObj [("status", toJson "undefined"), ("reason", toJson reason)]
  | .conflict summary cands =>
    Json.mkObj [("status", toJson "conflict"), ("summary", toJson summary), ("candidates", toJson cands)]

def mechanismToJson (m : MechanismPath) : Json :=
  Json.mkObj [
    ("graha",        toJson (grahaToStr m.graha)),
    ("guna",         toJson (gunaToStr m.guna)),
    ("tattva",       toJson (tattvaToStr m.tattva)),
    ("strictTattva", match m.strictTattva with | some t => toJson (tattvaToStr t) | none => Json.null),
    ("pathway",      toJson m.pathway),
    ("summary",      toJson m.summary),
    ("citations",    Json.arr (m.citations.map citationToJson).toArray)
  ]

def strengthResultToJson (s : StrengthResult) : Json :=
  Json.mkObj [
    ("tier",          toJson (strengthTierToStr s.tier)),
    ("totalBindus",   toJson s.totalBindus),
    ("averageBindus", toJson s.averageBindus),
    ("houseScores",   Json.arr (s.houseScores.map (fun p =>
      Json.mkObj [("house", toJson (p.fst.val + 1)), ("bindus", toJson p.snd)])).toArray)
  ]

def ayanamsaToStr : Ayanamsa → String
  | .lahiri => "lahiri" | .trueCitra => "trueCitra" | .kp => "kp"
  | .raman => "raman" | .faganBradley => "faganBradley"
  | .pushyaPaksha => "pushyaPaksha"

def drishtiModelToStr : DrishtiModel → String
  | .grahaDrishti => "grahaDrishti" | .rashiDrishti => "rashiDrishti"

def nodeTypeToStr : NodeType → String
  | .mean => "mean" | .trueNode => "trueNode"

def schoolConfigToJson (c : SchoolConfig) : Json :=
  Json.mkObj [
    ("school",             toJson (schoolToStr c.school)),
    ("bphsEdition",        toJson (editionToStr c.bphsEdition)),
    ("ayanamsa",           toJson (ayanamsaToStr c.ayanamsa)),
    ("karakaScheme",       toJson (karakaSchemeToStr c.karakaScheme)),
    ("drishtiModel",       toJson (drishtiModelToStr c.drishtiModel)),
    ("nodeType",           toJson (nodeTypeToStr c.nodeType)),
    ("nodeAspects",        toJson c.nodeAspects),
    ("transitRule",        toJson (transitRuleToStr c.transitRule)),
    ("usePratyantardasha", toJson c.usePratyantardasha)
  ]

def evalResultToJson (chart : ChartSnapshot) (query : Query) (res : EvaluationResult) : Json :=
  Json.mkObj [
    ("lineageId",        toJson res.lineageId),
    ("chartId",          toJson chart.chartId),
    ("effectiveConfig",  schoolConfigToJson chart.config),
    ("queryId",          toJson query.id),
    ("queryLabel",       toJson query.label),
    ("primaryHouses",    toJson (query.primaryHouses.map (fun h => h.val + 1))),
    ("focalHouse",       match query.focalHouse with | some h => toJson (h.val + 1) | none => Json.null),
    ("lagna",            toJson (rashiToStr chart.lagna)),
    ("baselineModality", outcomeToJson (fun m => toJson (modalityToStr m)) res.baselineModality),
    ("finalModality",    outcomeToJson (fun m => toJson (modalityToStr m)) res.finalModality),
    ("dominantGuna",     outcomeToJson (fun g => toJson (gunaToStr g)) res.dominantGuna),
    ("mechanisms",       outcomeToJson (fun ms => Json.arr (ms.map mechanismToJson).toArray) res.mechanisms),
    ("potential",        Json.mkObj [
      ("hasPotential",     toJson res.potential.hasPotential),
      ("connectionCount",  toJson res.potential.connectionCount),
      ("houseSigns",       toJson (res.potential.houseSigns.map rashiToStr)),
      ("houseLords",       toJson (res.potential.houseLords.map grahaToStr)),
      ("connectedPlanets", toJson (res.potential.connectedPlanets.map grahaToStr))
    ]),
    ("strength",         outcomeToJson strengthResultToJson res.strength),
    ("timing",           Json.mkObj [
      ("transitRule",           toJson (transitRuleToStr res.timing.transitRule)),
      ("usedFocalHouse",        toJson res.timing.usedFocalHouse),
      ("timingHouses",          toJson (res.timing.timingHouses.map (fun h => h.val + 1))),
      ("isActive",              toJson res.timing.isActive),
      ("dashaActive",           toJson res.timing.dashaActive),
      ("transitActive",         toJson res.timing.transitActive),
      ("activeDashaDrivers",    toJson (res.timing.activeDashaDrivers.map grahaToStr)),
      ("activeTransitTriggers", toJson (res.timing.activeTransitTriggers.map grahaToStr))
    ]),
    ("trace",            Json.arr (res.trace.steps.map ruleStepToJson).toArray)
  ]

def savReportToJsonWith (lineageId : String) (bavTableName : String)
    (table : BavTable) (chart : ChartSnapshot) : Json :=
  let bavObj := Json.mkObj (SaptaGraha.all.map (fun p =>
    let scores := Rashi.all.map (fun r => bavScoreWith table chart p r)
    (saptaToStr p, Json.mkObj [
      ("scores", toJson scores),
      ("total",  toJson (bavChartTotalWith table chart p))
    ])))
  let savList := Rashi.all.map (fun r => savScoreWith table chart r)
  Json.mkObj [
    ("lineageId",    toJson lineageId),
    ("bavTableName", toJson bavTableName),
    ("chartId",      toJson chart.chartId),
    ("lagna",        toJson (rashiToStr chart.lagna)),
    ("signs",        toJson (Rashi.all.map rashiToStr)),
    ("bav",          bavObj),
    ("sav",          toJson savList),
    ("total",        toJson (savChartTotalWith table chart))
  ]

def savReportToJson (chart : ChartSnapshot) : Json :=
  savReportToJsonWith "default" "brihat_jataka_ch9" bavOffsets chart

def lineageSpecToJson (spec : LineageSpec) : Json :=
  Json.mkObj [
    ("id",                     toJson spec.id),
    ("name",                   toJson spec.name),
    ("description",            toJson spec.description),
    ("bavTableName",           toJson spec.bavTableName),
    ("useFocalHouseForTiming", toJson spec.useFocalHouseForTiming),
    ("defaultKarakaScheme",    toJson (karakaSchemeToStr spec.defaultKarakaScheme)),
    ("defaultNodeAspects",     toJson spec.defaultNodeAspects),
    ("defaultTransitRule",     toJson (transitRuleToStr spec.defaultTransitRule)),
    ("divergences",            toJson spec.divergences),
    ("citations",              Json.arr (spec.citations.map citationToJson).toArray)
  ]

def divergenceItemToJson (d : DivergenceItem) : Json :=
  Json.mkObj [
    ("dimension", toJson d.dimension),
    ("values",    Json.mkObj (d.values.map (fun p => (p.fst, toJson p.snd)))),
    ("causes",    toJson d.causes),
    ("citations", Json.arr (d.citations.map citationToJson).toArray)
  ]

def diffReportToJson (chart : ChartSnapshot) (query : Query) (rep : LineageDiffReport) : Json :=
  Json.mkObj [
    ("chartId",     toJson chart.chartId),
    ("queryId",     toJson query.id),
    ("queryLabel",  toJson query.label),
    ("lineageIds",  toJson rep.lineageIds),
    ("allAgree",    toJson rep.allAgree),
    ("divergences", Json.arr (rep.divergences.map divergenceItemToJson).toArray),
    ("entries",     Json.arr (rep.entries.map (fun e =>
      evalResultToJson { chart with config := e.spec.applyConfig chart.config } query e.result)).toArray)
  ]

def citationsIndexToJson (cs : List SourceCitation) : Json :=
  let disputedCount := (cs.filter (·.disputed)).length
  Json.mkObj [
    ("total",         toJson cs.length),
    ("disputedCount", toJson disputedCount),
    ("citations",     Json.arr (cs.map citationToJson).toArray)
  ]

def exactRatToJson (r : TheoryOfLight.Rules.Vimshottari.ExactRat) : Json :=
  Json.mkObj [
    ("num", toJson r.num),
    ("den", toJson r.den)
  ]

def vimshottariResultToJson (chartId : String)
    (r : TheoryOfLight.Rules.Vimshottari.VimshottariResult) : Json :=
  Json.mkObj [
    ("chartId",             toJson chartId),
    ("birthNakshatra",      toJson (r.birthNakshatra.val + 1)),
    ("birthPada",           toJson (r.birthPada.val + 1)),
    ("birthLord",           toJson (grahaToStr r.birthLord)),
    ("basis",               toJson r.basis.label),
    ("elapsedSeconds",      toJson r.elapsedSeconds),
    ("birthBalanceYears",   exactRatToJson r.birthBalanceYears),
    ("mahadasha",           toJson (grahaToStr r.mahadasha)),
    ("antardasha",          toJson (grahaToStr r.antardasha)),
    ("pratyantardasha",     toJson (grahaToStr r.pratyantardasha)),
    ("mdEndAgeYears",       exactRatToJson r.mdEndAgeYears),
    ("adEndAgeYears",       exactRatToJson r.adEndAgeYears),
    ("pdEndAgeYears",       exactRatToJson r.pdEndAgeYears),
    ("mdEndElapsedSeconds", toJson r.mdEndElapsedSeconds),
    ("adEndElapsedSeconds", toJson r.adEndElapsedSeconds),
    ("pdEndElapsedSeconds", toJson r.pdEndElapsedSeconds)
  ]

private def saptaOfGraha? : Graha → Option SaptaGraha
  | .sun => some .sun | .moon => some .moon | .mars => some .mars
  | .mercury => some .mercury | .jupiter => some .jupiter
  | .venus => some .venus | .saturn => some .saturn
  | .rahu | .ketu => none

private def pointDetailsToJson (sunPos : Arcsec) (lon : Arcsec) (g? : Option Graha) : Json :=
  let dInSign := TheoryOfLight.Rules.Degrees.degInSignArcsec lon
  let d9 := TheoryOfLight.Rules.Degrees.navamshaSign lon
  let d10 := TheoryOfLight.Rules.Degrees.dashamshaSign lon
  let vargottama := TheoryOfLight.Rules.Degrees.isVargottama lon
  let sapta? := g?.bind saptaOfGraha?
  let exaltDist := match sapta? with
    | some p => toJson (TheoryOfLight.Rules.Degrees.distFromDeepExaltation p lon)
    | none   => Json.null
  let combustDirect := match sapta? with
    | some .sun => Json.bool false
    | some p    => toJson (TheoryOfLight.Rules.Degrees.isCombust sunPos lon p false)
    | none      => Json.null
  Json.mkObj [
    ("arcsec",                    toJson lon.val),
    ("sign",                      toJson (rashiToStr lon.rashiOf)),
    ("degInSignArcsec",           toJson dInSign),
    ("nakshatra",                 toJson (lon.nakshatraOf.val + 1)),
    ("pada",                      toJson (lon.padaOf.val + 1)),
    ("d9",                        toJson (rashiToStr d9)),
    ("d10",                       toJson (rashiToStr d10)),
    ("vargottama",                toJson vargottama),
    ("distFromDeepExaltArcsec",   exaltDist),
    ("isCombustDirect",           combustDirect)
  ]

def chartDetailsToJson (chart : ChartSnapshot) (scheme : KarakaScheme) : Json :=
  let sunPos := chart.longitudes .sun
  let allGrahas : List Graha := [.sun, .moon, .mars, .mercury, .jupiter, .venus, .saturn, .rahu, .ketu]
  let planetsObj := Json.mkObj (allGrahas.map (fun g =>
    (grahaToStr g, pointDetailsToJson sunPos (chart.longitudes g) (some g))))
  let karakaOut := TheoryOfLight.Rules.Degrees.computeCharaKarakas scheme chart
  let karakaJson := outcomeToJson (fun xs =>
    Json.arr (xs.map (fun (role, g, deg) =>
      Json.mkObj [
        ("role",            toJson role.code),
        ("graha",           toJson (grahaToStr g)),
        ("effectiveArcsec", toJson deg)
      ])).toArray) karakaOut
  let karakaCite : List SourceCitation :=
    match scheme with
    | .sthira => []
    | .chara7 => [TheoryOfLight.Rules.Degrees.citationChara7]
    | .chara8 => [TheoryOfLight.Rules.Degrees.citationChara8]
  let cits : List SourceCitation :=
    [ TheoryOfLight.Rules.Degrees.citationNavamsha
    , TheoryOfLight.Rules.Degrees.citationDashamsha
    , TheoryOfLight.Rules.Degrees.citationDeepDignity
    , TheoryOfLight.Rules.Degrees.citationCombustion
    , TheoryOfLight.Rules.Degrees.citationCombustionMoon
    ] ++ karakaCite
  Json.mkObj [
    ("chartId",        toJson chart.chartId),
    ("ayanamsa",       toJson (ayanamsaToStr chart.config.ayanamsa)),
    ("nodeType",       toJson (nodeTypeToStr chart.config.nodeType)),
    ("karakaScheme",   toJson (karakaSchemeToStr scheme)),
    ("combustionNote", toJson "isCombustDirect uses Surya Siddhanta Ch. 9 (5 taragrahas) and Ch. 10 v. 2 (Moon 12°) direct-motion ecliptic-longitude orbs (approximating kalabhaga); retrograde motion is not yet stored in ChartSnapshot, so retrograde Mercury (12°-14°) and Venus (8°-10°, common near inferior conjunction) can report false-positive true; combustion is ayanamsa-invariant whereas D-9/D-10/Karakas depend on ayanamsa and nodeType"),
    ("lagna",          pointDetailsToJson sunPos chart.lagnaLon none),
    ("planets",        planetsObj),
    ("charaKarakas",   karakaJson),
    ("citations",      Json.arr (cits.map citationToJson).toArray)
  ]

end TheoryOfLight.IO.JsonCodec
