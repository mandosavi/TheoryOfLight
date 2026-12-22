import Lean.Data.Json
import TheoryOfLight.Core.Chart
import TheoryOfLight.Engine.Pipeline
import TheoryOfLight.IO.JsonCodec

/-!
# `lightctl` — Verified Jyotish CLI

Commands:
- `lightctl eval <chart.json> <query_bundle.json>`
- `lightctl sav <chart.json>`
- `lightctl help`
-/

open Lean (Json)
open TheoryOfLight.Engine.Pipeline
open TheoryOfLight.IO.JsonCodec

private def usage : String :=
  "lightctl — Theory of Light verified Jyotish CLI (Lean 4.37.0)\n" ++
  "\nUsage:\n" ++
  "  lightctl eval <chart.json> <query_bundle.json>   Run 4-layer engine with DerivationTrace\n" ++
  "  lightctl sav <chart.json>                        Compute verified BAV & SAV (total = 337)\n" ++
  "  lightctl help                                    Show this help message\n"

private def loadJson (path : String) : IO (Except String Json) := do
  try
    let content ← IO.FS.readFile path
    return Json.parse content
  catch e =>
    return .error s!"Failed to read '{path}': {e}"

def main (args : List String) : IO UInt32 := do
  match args with
  | ["eval", chartPath, bundlePath] =>
    let cj ← loadJson chartPath
    let bj ← loadJson bundlePath
    match cj.bind parseChart, bj.bind parseEvalBundle with
    | .ok chart, .ok bundle =>
      let res := evaluate chart bundle.dasha bundle.transits bundle.query
      IO.println (evalResultToJson chart bundle.query res).pretty
      return 0
    | .error e, _ =>
      IO.eprintln s!"Chart error: {e}"
      return 1
    | _, .error e =>
      IO.eprintln s!"Query bundle error: {e}"
      return 1
  | ["sav", chartPath] =>
    let cj ← loadJson chartPath
    match cj.bind parseChart with
    | .ok chart =>
      IO.println (savReportToJson chart).pretty
      return 0
    | .error e =>
      IO.eprintln s!"Chart error: {e}"
      return 1
  | ["help"] | ["--help"] | ["-h"] | [] =>
    IO.println usage
    return 0
  | _ =>
    IO.eprintln usage
    return 1
