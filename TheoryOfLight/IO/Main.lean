import Lean.Data.Json
import TheoryOfLight.Core.Chart
import TheoryOfLight.Rules.Vimshottari
import TheoryOfLight.Engine.Pipeline
import TheoryOfLight.Lineages.Spec
import TheoryOfLight.Lineages.Diff
import TheoryOfLight.IO.JsonCodec

/-!
# `lightctl` — Verified Jyotish CLI

Commands:
- `lightctl lineages`
- `lightctl citations`
- `lightctl eval <chart.json> <query_bundle.json> [--lineage <id>]`
- `lightctl diff <chart.json> <query_bundle.json> [--lineages id1,id2,...]`
- `lightctl sav <chart.json> [--lineage <id>]`
- `lightctl details <chart.json> [--karaka chara7|chara8|sthira]`
- `lightctl dasha <chart.json> --elapsed-seconds <n> [--basis gregorian|julian|sidereal|savana]`
- `lightctl help`

Flags may appear before or after positional arguments and accept `--flag val` or `--flag=val`.
When `--lineage` is omitted on `eval`/`sav`, the default `brihat_jataka_ch9` BAV table is used.
-/

open Lean (Json)
open TheoryOfLight.Engine.Pipeline
open TheoryOfLight.Rules.Vimshottari
open TheoryOfLight.Lineages
open TheoryOfLight.Lineages.Diff
open TheoryOfLight.IO.JsonCodec

private def validIdsText : String :=
  ", ".intercalate (allLineages.map (·.id))

private def usage : String :=
  "lightctl — Theory of Light verified Jyotish CLI (Lean 4.37.0)\n" ++
  "\nUsage:\n" ++
  "  lightctl lineages                                                   List registered lineage packs\n" ++
  "  lightctl citations                                                  Export deduplicated SourceCitation index as JSON\n" ++
  "  lightctl eval <chart.json> <query_bundle.json> [--lineage <id>]     Run 4-layer engine with DerivationTrace\n" ++
  "  lightctl diff <chart.json> <query_bundle.json> [--lineages a,b,...] Compare outcomes & divergences across lineages\n" ++
  "  lightctl sav <chart.json> [--lineage <id>]                          Compute verified BAV & SAV (total = 337)\n" ++
  "  lightctl details <chart.json> [--karaka chara7|chara8|sthira]       Compute D-9/D-10 Vargas, Nakshatra/Pada, exaltation, combustion & Chara Karakas\n" ++
  "  lightctl dasha <chart.json> --elapsed-seconds <n> [--basis <name>]  Compute exact Vimshottari MD/AD/PD in Lean\n" ++
  "  lightctl help                                                       Show this help message\n" ++
  "\nNotes:\n" ++
  "  Flags accept '--flag val' or '--flag=val' before or after positional args.\n" ++
  "  Default BAV table when --lineage is omitted: brihat_jataka_ch9 (B.V. Raman parity).\n" ++
  s!"  Registered lineages: {validIdsText}\n"

private def loadJson (path : String) : IO (Except String Json) := do
  try
    let content ← IO.FS.readFile path
    return Json.parse content
  catch e =>
    return .error s!"Failed to read '{path}': {e}"

private def resolveLineage (id : String) : Except String LineageSpec :=
  match lookupLineage id with
  | some spec => .ok spec
  | none      => .error s!"Unknown lineage '{id}'. Valid lineages: {validIdsText}"

private def findDuplicates (xs : List String) : List String :=
  let rec go (seen dups : List String) : List String → List String
    | []      => dups.reverse
    | x :: rs =>
      if seen.contains x then
        go seen (if dups.contains x then dups else x :: dups) rs
      else
        go (x :: seen) dups rs
  go [] [] xs

private def parseLineageList (csv : String) : Except String (List LineageSpec) := do
  let raw := (csv.splitOn ",").map (fun s => s.trimAscii.toString) |>.filter (fun s => !s.isEmpty)
  let dups := findDuplicates raw
  if !dups.isEmpty then
    .error s!"Duplicate lineage ID(s) in --lineages: {dups}. Each lineage may appear at most once."
  else if raw.length < 2 then
    .error s!"--lineages requires at least 2 distinct comma-separated lineage IDs (got '{csv}'). Valid: {validIdsText}"
  else
    raw.mapM resolveLineage

private def parseStrictNat (s : String) : Option Nat :=
  if !s.isEmpty && s.all Char.isDigit then s.toNat? else none

private structure ParsedArgs where
  positionals : List String := []
  lineage : Option String := none
  lineages : Option String := none
  elapsedSeconds : Option String := none
  basis : Option String := none
  karaka : Option String := none

private def parseCliArgs (allowedFlags : List String) (args : List String) : Except String ParsedArgs :=
  let rec go (acc : ParsedArgs) : List String → Except String ParsedArgs
    | [] => .ok { acc with positionals := acc.positionals.reverse }
    | arg :: rest =>
      if arg == "--lineage" then
        if !allowedFlags.contains "--lineage" then
          .error s!"Flag '--lineage' is not valid for this command"
        else match rest with
          | val :: rs =>
            if val.startsWith "-" then .error "Missing argument for '--lineage'"
            else if acc.lineage.isSome then .error "Flag '--lineage' provided more than once"
            else go { acc with lineage := some val } rs
          | [] => .error "Missing argument for '--lineage'"
      else if arg.startsWith "--lineage=" then
        if !allowedFlags.contains "--lineage" then
          .error s!"Flag '--lineage' is not valid for this command"
        else if acc.lineage.isSome then .error "Flag '--lineage' provided more than once"
        else go { acc with lineage := some (arg.drop 10).toString } rest
      else if arg == "--lineages" then
        if !allowedFlags.contains "--lineages" then
          .error s!"Flag '--lineages' is not valid for this command"
        else match rest with
          | val :: rs =>
            if val.startsWith "-" then .error "Missing argument for '--lineages'"
            else if acc.lineages.isSome then .error "Flag '--lineages' provided more than once"
            else go { acc with lineages := some val } rs
          | [] => .error "Missing argument for '--lineages'"
      else if arg.startsWith "--lineages=" then
        if !allowedFlags.contains "--lineages" then
          .error s!"Flag '--lineages' is not valid for this command"
        else if acc.lineages.isSome then .error "Flag '--lineages' provided more than once"
        else go { acc with lineages := some (arg.drop 11).toString } rest
      else if arg == "--elapsed-seconds" then
        if !allowedFlags.contains "--elapsed-seconds" then
          .error "Flag '--elapsed-seconds' is not valid for this command"
        else match rest with
          | val :: rs =>
            if val.startsWith "-" then .error "Missing argument for '--elapsed-seconds'"
            else if acc.elapsedSeconds.isSome then .error "Flag '--elapsed-seconds' provided more than once"
            else go { acc with elapsedSeconds := some val } rs
          | [] => .error "Missing argument for '--elapsed-seconds'"
      else if arg.startsWith "--elapsed-seconds=" then
        if !allowedFlags.contains "--elapsed-seconds" then
          .error "Flag '--elapsed-seconds' is not valid for this command"
        else if acc.elapsedSeconds.isSome then .error "Flag '--elapsed-seconds' provided more than once"
        else go { acc with elapsedSeconds := some (arg.drop 18).toString } rest
      else if arg == "--basis" then
        if !allowedFlags.contains "--basis" then
          .error "Flag '--basis' is not valid for this command"
        else match rest with
          | val :: rs =>
            if val.startsWith "-" then .error "Missing argument for '--basis'"
            else if acc.basis.isSome then .error "Flag '--basis' provided more than once"
            else go { acc with basis := some val } rs
          | [] => .error "Missing argument for '--basis'"
      else if arg.startsWith "--basis=" then
        if !allowedFlags.contains "--basis" then
          .error "Flag '--basis' is not valid for this command"
        else if acc.basis.isSome then .error "Flag '--basis' provided more than once"
        else go { acc with basis := some (arg.drop 8).toString } rest
      else if arg == "--karaka" then
        if !allowedFlags.contains "--karaka" then
          .error "Flag '--karaka' is not valid for this command"
        else match rest with
          | val :: rs =>
            if val.startsWith "-" then .error "Missing argument for '--karaka'"
            else if acc.karaka.isSome then .error "Flag '--karaka' provided more than once"
            else go { acc with karaka := some val } rs
          | [] => .error "Missing argument for '--karaka'"
      else if arg.startsWith "--karaka=" then
        if !allowedFlags.contains "--karaka" then
          .error "Flag '--karaka' is not valid for this command"
        else if acc.karaka.isSome then .error "Flag '--karaka' provided more than once"
        else go { acc with karaka := some (arg.drop 9).toString } rest
      else if arg.startsWith "-" then
        .error s!"Unknown flag '{arg}'"
      else
        go { acc with positionals := arg :: acc.positionals } rest
  go {} args

def main (args : List String) : IO UInt32 := do
  match args with
  | [] | ["help"] | ["--help"] | ["-h"] =>
    IO.println usage
    return 0
  | ["lineages"] =>
    IO.println (Json.arr (allLineages.map lineageSpecToJson).toArray).pretty
    return 0
  | ["citations"] =>
    IO.println (citationsIndexToJson allUniqueCitations).pretty
    return 0
  | "eval" :: rest =>
    match parseCliArgs ["--lineage"] rest with
    | .error e => IO.eprintln s!"Argument error: {e}"; return 1
    | .ok parsed =>
      match parsed.positionals with
      | [chartPath, bundlePath] =>
        let specOpt ← match parsed.lineage with
          | none     => pure (Except.ok none)
          | some lid => pure ((resolveLineage lid).map some)
        match specOpt with
        | .error e => IO.eprintln e; return 1
        | .ok maybeSpec =>
          let cj ← loadJson chartPath
          let bj ← loadJson bundlePath
          match cj.bind parseChart, bj.bind parseEvalBundle with
          | .ok chart, .ok bundle =>
            let (dasha, derivedSteps) := resolveDashaSource chart bundle.dashaSource
            match maybeSpec with
            | none =>
              let res := evaluate chart dasha bundle.transits bundle.query
              let res' := if derivedSteps.isEmpty then res else { res with trace := ⟨derivedSteps ++ res.trace.steps⟩ }
              IO.println (evalResultToJson chart bundle.query res').pretty
            | some spec =>
              let res := evaluateWithLineage spec chart dasha bundle.transits bundle.query
              let res' := if derivedSteps.isEmpty then res else { res with trace := ⟨derivedSteps ++ res.trace.steps⟩ }
              IO.println (evalResultToJson { chart with config := spec.applyConfig chart.config } bundle.query res').pretty
            return 0
          | .error e, _ => IO.eprintln s!"Chart error: {e}"; return 1
          | _, .error e => IO.eprintln s!"Query bundle error: {e}"; return 1
      | _ =>
        IO.eprintln "Argument error: 'eval' expects <chart.json> <query_bundle.json> [--lineage <id>]"
        return 1
  | "diff" :: rest =>
    match parseCliArgs ["--lineages"] rest with
    | .error e => IO.eprintln s!"Argument error: {e}"; return 1
    | .ok parsed =>
      match parsed.positionals with
      | [chartPath, bundlePath] =>
        let specsRes : Except String (List LineageSpec) :=
          match parsed.lineages with
          | none     => .ok allLineages
          | some csv => parseLineageList csv
        match specsRes with
        | .error e => IO.eprintln e; return 1
        | .ok specs =>
          let cj ← loadJson chartPath
          let bj ← loadJson bundlePath
          match cj.bind parseChart, bj.bind parseEvalBundle with
          | .ok chart, .ok bundle =>
            let (dasha, derivedSteps) := resolveDashaSource chart bundle.dashaSource
            let rep := diffLineages specs chart dasha bundle.transits bundle.query
            let rep' :=
              if derivedSteps.isEmpty then rep
              else { rep with entries := rep.entries.map (fun e =>
                { e with result := { e.result with trace := ⟨derivedSteps ++ e.result.trace.steps⟩ } }) }
            IO.println (diffReportToJson chart bundle.query rep').pretty
            return 0
          | .error e, _ => IO.eprintln s!"Chart error: {e}"; return 1
          | _, .error e => IO.eprintln s!"Query bundle error: {e}"; return 1
      | _ =>
        IO.eprintln "Argument error: 'diff' expects <chart.json> <query_bundle.json> [--lineages a,b,...]"
        return 1
  | "sav" :: rest =>
    match parseCliArgs ["--lineage"] rest with
    | .error e => IO.eprintln s!"Argument error: {e}"; return 1
    | .ok parsed =>
      match parsed.positionals with
      | [chartPath] =>
        let specOpt ← match parsed.lineage with
          | none     => pure (Except.ok none)
          | some lid => pure ((resolveLineage lid).map some)
        match specOpt with
        | .error e => IO.eprintln e; return 1
        | .ok maybeSpec =>
          let cj ← loadJson chartPath
          match cj.bind parseChart with
          | .ok chart =>
            match maybeSpec with
            | none      => IO.println (savReportToJson chart).pretty
            | some spec => IO.println (savReportToJsonWith spec.id spec.bavTableName spec.bavTable chart).pretty
            return 0
          | .error e => IO.eprintln s!"Chart error: {e}"; return 1
      | _ =>
        IO.eprintln "Argument error: 'sav' expects <chart.json> [--lineage <id>]"
        return 1
  | "details" :: rest =>
    match parseCliArgs ["--karaka"] rest with
    | .error e => IO.eprintln s!"Argument error: {e}"; return 1
    | .ok parsed =>
      match parsed.positionals with
      | [chartPath] =>
        let schemeRes : Except String (Option TheoryOfLight.Core.KarakaScheme) :=
          match parsed.karaka with
          | none   => .ok none
          | some k => (karakaSchemeOfStr k.toLower).map some
        match schemeRes with
        | .error e => IO.eprintln s!"Argument error: {e}"; return 1
        | .ok maybeScheme =>
          let cj ← loadJson chartPath
          match cj.bind parseChart with
          | .error e => IO.eprintln s!"Chart error: {e}"; return 1
          | .ok chart =>
            let scheme := maybeScheme.getD chart.config.karakaScheme
            IO.println (chartDetailsToJson chart scheme).pretty
            return 0
      | _ =>
        IO.eprintln "Argument error: 'details' expects <chart.json> [--karaka chara7|chara8|sthira]"
        return 1
  | "dasha" :: rest =>
    match parseCliArgs ["--elapsed-seconds", "--basis"] rest with
    | .error e => IO.eprintln s!"Argument error: {e}"; return 1
    | .ok parsed =>
      match parsed.positionals, parsed.elapsedSeconds with
      | [chartPath], some secStr =>
        match parseStrictNat secStr with
        | none =>
          IO.eprintln s!"Argument error: '--elapsed-seconds' must be a non-negative base-10 integer (got '{secStr}')"
          return 1
        | some elapsedSec =>
          let basisRes : Except String DashaYearBasis :=
            match parsed.basis with
            | none   => .ok .gregorian365_2425
            | some b => dashaYearBasisOfStr b
          match basisRes with
          | .error e => IO.eprintln s!"Argument error: {e}"; return 1
          | .ok basis =>
            let cj ← loadJson chartPath
            match cj.bind parseChart with
            | .ok chart =>
              let res := computeVimshottariAt (chart.longitudes .moon) elapsedSec basis
              IO.println (vimshottariResultToJson chart.chartId res).pretty
              return 0
            | .error e => IO.eprintln s!"Chart error: {e}"; return 1
      | _, _ =>
        IO.eprintln "Argument error: 'dasha' expects <chart.json> --elapsed-seconds <n> [--basis gregorian|julian|sidereal|savana]"
        return 1
  | cmd :: _ =>
    IO.eprintln s!"Unknown command '{cmd}'\n\n{usage}"
    return 1
