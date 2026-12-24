import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Provenance
import TheoryOfLight.Core.Chart

/-!
# Ashtakavarga Rules — Parameterized by Classical Lineage

Encodes **all three** documented classical recensions of the 7-planet × 8-contributor
*Bhinnashtakavarga* (BAV) matrix (only 4 cells / 3 zero-sum swaps differ across all 56 cells;
every recension preserves `48 / 49 / 39 / 54 / 56 / 52 / 39` and **SAV = 337**!):

| Target ← Contributor | `bavOffsetsBphs` (Parashara / PVR) | `bavOffsetsBJ` (Varāhamihira Ch. 9 / Raman) | `bavOffsetsPhaladeepika` (PD Ch. 23) |
|---|---|---|---|
| Moon ← Jupiter | `[1,2,4,7,8,10,11]` | `[1,4,7,8,10,11,12]` | `[1,2,4,7,8,10,11]` |
| Moon ← Moon    | `[1,3,6,7,9,10,11]` | `[1,3,6,7,10,11]` | `[1,3,6,7,10,11]` |
| Moon ← Mars    | `[2,3,5,6,10,11]` | `[2,3,5,6,9,10,11]` | `[2,3,5,6,9,10,11]` |
| Venus ← Mars   | `[3,4,6,9,11,12]` | `[3,5,6,9,11,12]` | `[3,4,6,9,11,12]` |

Note: Previous comment listing `[3,4,6,8,11,12]` was erroneous — Katapayadi Sanskrit in
*Phaladeepika* 23.8 (`lobhastāḷipare`) encodes **`[3,4,6,9,11,12]`**.
-/

namespace TheoryOfLight.Rules.Ashtakavarga

open TheoryOfLight.Core

/-- Type signature of any pluggable 7-planet × 8-contributor BAV offset table. -/
abbrev BavTable := SaptaGraha → Contributor → List Bhava

/-- Compile-time-checked conversion from classical 1-based house (`1..12`) to 0-based `Fin 12`.
    An out-of-range house like `0` or `13` fails to compile. -/
def h1 (n : Nat) (hge : 1 ≤ n := by decide) (hle : n ≤ 12 := by decide) : Bhava :=
  ⟨n - 1, by omega⟩

/-- Citation for *Brihat Jataka* (Varāhamihira) Ch. 9 BAV tables (matches B.V. Raman). -/
def citationBavBJ (target : SaptaGraha) : SourceCitation :=
  let (verse, key, disp, note) := match target with
    | .sun     => ("1", "surya_bav_bj",   false, "Total 48 bindus; verbatim BJ 9.1")
    | .moon    => ("2", "chandra_bav_bj", true,  "Total 49 bindus; BJ 9.2 differs from BPHS/PD on Jup/Moon/Mars rows")
    | .mars    => ("3", "kuja_bav_bj",    false, "Total 39 bindus; verbatim BJ 9.3")
    | .mercury => ("4", "budha_bav_bj",   false, "Total 54 bindus; verbatim BJ 9.4")
    | .jupiter => ("5", "guru_bav_bj",    false, "Total 56 bindus; verbatim BJ 9.5")
    | .venus   => ("6", "shukra_bav_bj",  true,  "Total 52 bindus; BJ 9.6 Mars=[3,5,6,9,11,12] vs BPHS/PD [3,4,6,9,11,12]")
    | .saturn  => ("7", "shani_bav_bj",   false, "Total 39 bindus; verbatim BJ 9.7")
  {
    text        := .brihatJataka
    edition     := .unspecified
    chapter     := 9
    verse       := verse
    sanskritKey := key
    school      := .parashari
    disputed    := disp
    note        := note
  }

/-- Citation for *Phaladeepika* (Mantreśvara) Ch. 23 BAV tables (Katapayadi-verified). -/
def citationBavPD (target : SaptaGraha) : SourceCitation :=
  let (verse, key, disp, note) := match target with
    | .sun     => ("3", "surya_bav_pd",   false, "Total 48 bindus; PD 23.3")
    | .moon    => ("4", "chandra_bav_pd", true,  "Total 49 bindus; PD 23.4 kauravasajjanasya gives Jup=[1,2,4,7,8,10,11]")
    | .mars    => ("5", "kuja_bav_pd",    false, "Total 39 bindus; PD 23.5")
    | .mercury => ("6", "budha_bav_pd",   false, "Total 54 bindus; PD 23.6")
    | .jupiter => ("7", "guru_bav_pd",    false, "Total 56 bindus; PD 23.7")
    | .venus   => ("8", "shukra_bav_pd",  true,  "Total 52 bindus; PD 23.8 lobhastāḷipare gives Mars=[3,4,6,9,11,12]")
    | .saturn  => ("9", "shani_bav_pd",   false, "Total 39 bindus; PD 23.9")
  {
    text        := .phaladeepika
    edition     := .subrahmanyaSastri
    chapter     := 23
    verse       := verse
    sanskritKey := key
    school      := .parashari
    disputed    := disp
    note        := note
  }

/-- Citation for *BPHS* Ch. 66 (Parashara / P.V.R. Narasimha Rao recension). -/
def citationBavBphs (target : SaptaGraha) : SourceCitation :=
  let (key, disp, note) := match target with
    | .sun     => ("surya_bav_bphs",   false, "Total 48 bindus; identical across BPHS/BJ/PD")
    | .moon    => ("chandra_bav_bphs", true,  "Total 49 bindus; BPHS Ch. 66/PVR: Jup=[1,2,4,7,8,10,11], Moon=+9, Mars=-9")
    | .mars    => ("kuja_bav_bphs",    false, "Total 39 bindus; identical across BPHS/BJ/PD")
    | .mercury => ("budha_bav_bphs",   false, "Total 54 bindus; identical across BPHS/BJ/PD")
    | .jupiter => ("guru_bav_bphs",    false, "Total 56 bindus; identical across BPHS/BJ/PD")
    | .venus   => ("shukra_bav_bphs",  true,  "Total 52 bindus; BPHS/PD Mars=[3,4,6,9,11,12] vs BJ 9.6 [3,5,6,9,11,12]")
    | .saturn  => ("shani_bav_bphs",   false, "Total 39 bindus; identical across BPHS/BJ/PD")
  {
    text        := .bphs
    edition     := .santhanam1984
    chapter     := 66
    verse       := "1-74"
    sanskritKey := key
    school      := .parashari
    disputed    := disp
    note        := note
  }

/-- Backward-compatible alias for `citationBavBphs` (all 7 BAVs live in *BPHS* Ch. 66). -/
def citationBav (target : SaptaGraha) : SourceCitation := citationBavBphs target

def citationSav : SourceCitation := {
  text        := .bphs
  edition     := .santhanam1984
  chapter     := 72
  verse       := "1-5"
  sanskritKey := "samudaya_ashtakavarga"
  school      := .parashari
  note        := "Samudaya Ashtakavarga (sum of all 7 BAVs); always totals 337 bindus across BPHS, BJ, and PD recensions"
}

/-- **Brihat Jataka (Varāhamihira) Ch. 9** BAV table (matches B.V. Raman's published chart 12/12). -/
def bavOffsetsBJ : BavTable
  -- Sun (Total = 48: 8 + 4 + 8 + 7 + 4 + 3 + 8 + 6)
  | .sun, .planet .sun     => [h1 1, h1 2, h1 4, h1 7, h1 8, h1 9, h1 10, h1 11]
  | .sun, .planet .moon    => [h1 3, h1 6, h1 10, h1 11]
  | .sun, .planet .mars    => [h1 1, h1 2, h1 4, h1 7, h1 8, h1 9, h1 10, h1 11]
  | .sun, .planet .mercury => [h1 3, h1 5, h1 6, h1 9, h1 10, h1 11, h1 12]
  | .sun, .planet .jupiter => [h1 5, h1 6, h1 9, h1 11]
  | .sun, .planet .venus   => [h1 6, h1 7, h1 12]
  | .sun, .planet .saturn  => [h1 1, h1 2, h1 4, h1 7, h1 8, h1 9, h1 10, h1 11]
  | .sun, .lagna           => [h1 3, h1 4, h1 6, h1 10, h1 11, h1 12]
  -- Moon (Total = 49: 6 + 6 + 7 + 8 + 7 + 7 + 4 + 4) — BJ 9.2
  | .moon, .planet .sun     => [h1 3, h1 6, h1 7, h1 8, h1 10, h1 11]
  | .moon, .planet .moon    => [h1 1, h1 3, h1 6, h1 7, h1 10, h1 11]
  | .moon, .planet .mars    => [h1 2, h1 3, h1 5, h1 6, h1 9, h1 10, h1 11]
  | .moon, .planet .mercury => [h1 1, h1 3, h1 4, h1 5, h1 7, h1 8, h1 10, h1 11]
  | .moon, .planet .jupiter => [h1 1, h1 4, h1 7, h1 8, h1 10, h1 11, h1 12]
  | .moon, .planet .venus   => [h1 3, h1 4, h1 5, h1 7, h1 9, h1 10, h1 11]
  | .moon, .planet .saturn  => [h1 3, h1 5, h1 6, h1 11]
  | .moon, .lagna           => [h1 3, h1 6, h1 10, h1 11]
  -- Mars (Total = 39: 5 + 3 + 7 + 4 + 4 + 4 + 7 + 5)
  | .mars, .planet .sun     => [h1 3, h1 5, h1 6, h1 10, h1 11]
  | .mars, .planet .moon    => [h1 3, h1 6, h1 11]
  | .mars, .planet .mars    => [h1 1, h1 2, h1 4, h1 7, h1 8, h1 10, h1 11]
  | .mars, .planet .mercury => [h1 3, h1 5, h1 6, h1 11]
  | .mars, .planet .jupiter => [h1 6, h1 10, h1 11, h1 12]
  | .mars, .planet .venus   => [h1 6, h1 8, h1 11, h1 12]
  | .mars, .planet .saturn  => [h1 1, h1 4, h1 7, h1 8, h1 9, h1 10, h1 11]
  | .mars, .lagna           => [h1 1, h1 3, h1 6, h1 10, h1 11]
  -- Mercury (Total = 54: 5 + 6 + 8 + 8 + 4 + 8 + 8 + 7)
  | .mercury, .planet .sun     => [h1 5, h1 6, h1 9, h1 11, h1 12]
  | .mercury, .planet .moon    => [h1 2, h1 4, h1 6, h1 8, h1 10, h1 11]
  | .mercury, .planet .mars    => [h1 1, h1 2, h1 4, h1 7, h1 8, h1 9, h1 10, h1 11]
  | .mercury, .planet .mercury => [h1 1, h1 3, h1 5, h1 6, h1 9, h1 10, h1 11, h1 12]
  | .mercury, .planet .jupiter => [h1 6, h1 8, h1 11, h1 12]
  | .mercury, .planet .venus   => [h1 1, h1 2, h1 3, h1 4, h1 5, h1 8, h1 9, h1 11]
  | .mercury, .planet .saturn  => [h1 1, h1 2, h1 4, h1 7, h1 8, h1 9, h1 10, h1 11]
  | .mercury, .lagna           => [h1 1, h1 2, h1 4, h1 6, h1 8, h1 10, h1 11]
  -- Jupiter (Total = 56: 9 + 5 + 7 + 8 + 8 + 6 + 4 + 9)
  | .jupiter, .planet .sun     => [h1 1, h1 2, h1 3, h1 4, h1 7, h1 8, h1 9, h1 10, h1 11]
  | .jupiter, .planet .moon    => [h1 2, h1 5, h1 7, h1 9, h1 11]
  | .jupiter, .planet .mars    => [h1 1, h1 2, h1 4, h1 7, h1 8, h1 10, h1 11]
  | .jupiter, .planet .mercury => [h1 1, h1 2, h1 4, h1 5, h1 6, h1 9, h1 10, h1 11]
  | .jupiter, .planet .jupiter => [h1 1, h1 2, h1 3, h1 4, h1 7, h1 8, h1 10, h1 11]
  | .jupiter, .planet .venus   => [h1 2, h1 5, h1 6, h1 9, h1 10, h1 11]
  | .jupiter, .planet .saturn  => [h1 3, h1 5, h1 6, h1 12]
  | .jupiter, .lagna           => [h1 1, h1 2, h1 4, h1 5, h1 6, h1 7, h1 9, h1 10, h1 11]
  -- Venus (Total = 52: 3 + 9 + 6 + 5 + 5 + 9 + 7 + 8) — BJ 9.6
  | .venus, .planet .sun     => [h1 8, h1 11, h1 12]
  | .venus, .planet .moon    => [h1 1, h1 2, h1 3, h1 4, h1 5, h1 8, h1 9, h1 11, h1 12]
  | .venus, .planet .mars    => [h1 3, h1 5, h1 6, h1 9, h1 11, h1 12]
  | .venus, .planet .mercury => [h1 3, h1 5, h1 6, h1 9, h1 11]
  | .venus, .planet .jupiter => [h1 5, h1 8, h1 9, h1 10, h1 11]
  | .venus, .planet .venus   => [h1 1, h1 2, h1 3, h1 4, h1 5, h1 8, h1 9, h1 10, h1 11]
  | .venus, .planet .saturn  => [h1 3, h1 4, h1 5, h1 8, h1 9, h1 10, h1 11]
  | .venus, .lagna           => [h1 1, h1 2, h1 3, h1 4, h1 5, h1 8, h1 9, h1 11]
  -- Saturn (Total = 39: 7 + 3 + 6 + 6 + 4 + 3 + 4 + 6)
  | .saturn, .planet .sun     => [h1 1, h1 2, h1 4, h1 7, h1 8, h1 10, h1 11]
  | .saturn, .planet .moon    => [h1 3, h1 6, h1 11]
  | .saturn, .planet .mars    => [h1 3, h1 5, h1 6, h1 10, h1 11, h1 12]
  | .saturn, .planet .mercury => [h1 6, h1 8, h1 9, h1 10, h1 11, h1 12]
  | .saturn, .planet .jupiter => [h1 5, h1 6, h1 11, h1 12]
  | .saturn, .planet .venus   => [h1 6, h1 11, h1 12]
  | .saturn, .planet .saturn  => [h1 3, h1 5, h1 6, h1 11]
  | .saturn, .lagna           => [h1 1, h1 3, h1 4, h1 6, h1 10, h1 11]

/-- **Phaladeepika (Mantreśvara) Ch. 23** BAV table (2-cell swap vs. BJ Ch. 9, Katapayadi-verified):
    - `Moon ← Jupiter`: `[1,2,4,7,8,10,11]` (PD 23.4 *kauravasajjanasya*)
    - `Venus ← Mars`: `[3,4,6,9,11,12]` (PD 23.8 *lobhastāḷipare*) -/
def bavOffsetsPhaladeepika : BavTable
  | .moon,  .planet .jupiter => [h1 1, h1 2, h1 4, h1 7, h1 8, h1 10, h1 11]
  | .venus, .planet .mars    => [h1 3, h1 4, h1 6, h1 9, h1 11, h1 12]
  | t, c                     => bavOffsetsBJ t c

/-- **BPHS Ch. 66 / Parashara (P.V.R. Narasimha Rao recension)** BAV table (4-cell / 3-swap diff vs. BJ Ch. 9):
    - `Moon ← Jupiter`: `[1,2,4,7,8,10,11]`
    - `Moon ← Moon`:    `[1,3,6,7,9,10,11]` (+9th)
    - `Moon ← Mars`:    `[2,3,5,6,10,11]`   (-9th)
    - `Venus ← Mars`:   `[3,4,6,9,11,12]`   (4th instead of 5th) -/
def bavOffsetsBphs : BavTable
  | .moon,  .planet .moon => [h1 1, h1 3, h1 6, h1 7, h1 9, h1 10, h1 11]
  | .moon,  .planet .mars => [h1 2, h1 3, h1 5, h1 6, h1 10, h1 11]
  | t, c                  => bavOffsetsPhaladeepika t c

/-- Backward-compatible default table (`bavOffsetsBJ` — matches B.V. Raman 12/12). -/
def bavOffsets : BavTable := bavOffsetsBJ

/-- Classical unreduced Bindu constant for each planet's Bhinnashtakavarga. -/
def expectedBavTotal : SaptaGraha → Nat
  | .sun     => 48
  | .moon    => 49
  | .mars    => 39
  | .mercury => 54
  | .jupiter => 56
  | .venus   => 52
  | .saturn  => 39

/-- Helper summing a `Nat` function over a list. -/
def sumMap {α : Type} (xs : List α) (f : α → Nat) : Nat :=
  xs.foldl (fun acc x => acc + f x) 0

/-- Table-level Bindu count for a single planet across all 8 contributors. -/
def bavTableTotalWith (table : BavTable) (target : SaptaGraha) : Nat :=
  sumMap Contributor.all (fun c => (table target c).length)

/-- Table-level grand total across all 7 planets. -/
def savTableTotalWith (table : BavTable) : Nat :=
  sumMap SaptaGraha.all (bavTableTotalWith table)

/-- Contribution (0 or 1) from one reference point to `sign` in `target`'s BAV. -/
def contributorBinduWith (table : BavTable) (chart : ChartSnapshot) (target : SaptaGraha)
    (fromRef : Contributor) (sign : Rashi) : Nat :=
  let offset := houseOffset (chart.contributorSign fromRef) sign
  if (table target fromRef).contains offset then 1 else 0

/-- *Bhinnashtakavarga* Bindus (0..8) for `target` in `sign` under `table`. -/
def bavScoreWith (table : BavTable) (chart : ChartSnapshot) (target : SaptaGraha) (sign : Rashi) : Nat :=
  sumMap Contributor.all (fun c => contributorBinduWith table chart target c sign)

/-- Sum of `target`'s BAV Bindus across all 12 signs under `table`. -/
def bavChartTotalWith (table : BavTable) (chart : ChartSnapshot) (target : SaptaGraha) : Nat :=
  sumMap Rashi.all (fun r => bavScoreWith table chart target r)

/-- *Sarvashtakavarga* Bindus in `sign` under `table`. -/
def savScoreWith (table : BavTable) (chart : ChartSnapshot) (sign : Rashi) : Nat :=
  sumMap SaptaGraha.all (fun p => bavScoreWith table chart p sign)

/-- Total *Sarvashtakavarga* Bindus across all 12 signs under `table`. -/
def savChartTotalWith (table : BavTable) (chart : ChartSnapshot) : Nat :=
  sumMap Rashi.all (fun r => savScoreWith table chart r)

/-- Bindus in a house index (0-based from Lagna) under `table`. -/
def savHouseScoreWith (table : BavTable) (chart : ChartSnapshot) (house : Bhava) : Nat :=
  savScoreWith table chart (advanceRashi chart.lagna house)

-- Backward-compatible default aliases using `bavOffsets` (`bavOffsetsBJ`).
def bavTableTotal (target : SaptaGraha) : Nat := bavTableTotalWith bavOffsets target
def savTableTotal : Nat := savTableTotalWith bavOffsets
def contributorBindu (chart : ChartSnapshot) (target : SaptaGraha) (fromRef : Contributor) (sign : Rashi) : Nat :=
  contributorBinduWith bavOffsets chart target fromRef sign
def bavScore (chart : ChartSnapshot) (target : SaptaGraha) (sign : Rashi) : Nat :=
  bavScoreWith bavOffsets chart target sign
def bavChartTotal (chart : ChartSnapshot) (target : SaptaGraha) : Nat :=
  bavChartTotalWith bavOffsets chart target
def savScore (chart : ChartSnapshot) (sign : Rashi) : Nat :=
  savScoreWith bavOffsets chart sign
def savChartTotal (chart : ChartSnapshot) : Nat :=
  savChartTotalWith bavOffsets chart
def savHouseScore (chart : ChartSnapshot) (house : Bhava) : Nat :=
  savHouseScoreWith bavOffsets chart house

end TheoryOfLight.Rules.Ashtakavarga
