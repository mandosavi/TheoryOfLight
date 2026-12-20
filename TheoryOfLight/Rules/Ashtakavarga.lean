import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Provenance
import TheoryOfLight.Core.Chart

/-!
# Ashtakavarga Rules (*BPHS* Santhanam 1984 Ch. 66; *Brihat Jataka* Ch. 9)

Encodes the verified 7-planet × 8-contributor *Bhinnashtakavarga* (BAV) benefic
house tables using compile-time-bounded 1-based classical house numbers (`1..12`),
mapped to 0-based `Fin 12` offsets (`0` = 1st house, `11` = 12th house).

Classical unreduced constants:
- Sun:     48
- Moon:    49
- Mars:    39
- Mercury: 54
- Jupiter: 56
- Venus:   52
- Saturn:  39
- **SAV Total: 337**

Audit note:
- All 56 cells cross-checked verbatim against *Brihat Jataka* Ch. 9 (vv. 9.1–9.7),
  *Phaladeepika* Ch. 23, and B.V. Raman's worked chart (12/12 exact SAV match).
- Known *Parashara–Varahamihira* recension variants (marked `disputed := true`):
  - Moon from Jupiter: `1,4,7,8,10,11,12` (BJ 9.2 / standard Parashari) vs. `1,2,4,7,8,10,11` (*Phaladeepika* 23.4 translation).
  - Venus from Mars: `3,5,6,9,11,12` (BJ 9.6 / PD 23.8) vs. alternate BPHS school `3,4,6,8,11,12`.
-/

namespace TheoryOfLight.Rules.Ashtakavarga

open TheoryOfLight.Core

/-- All 7 planetary BAV tables reside in *BPHS* Ch. 66 (*Ashtakavarga*).
    (Ch. 67–72 cover Shodhana, Pinda Sadhana, effects, longevity, and Samudaya.) -/
def citationBav (target : SaptaGraha) : SourceCitation :=
  let (key, disp, note) := match target with
    | .sun     => ("surya_bav",   false, "Total 48 bindus; cross-verified vs BJ 9.1 & PD 23.3")
    | .moon    => ("chandra_bav", true,  "Total 49 bindus; BJ 9.2 gives Jupiter=[1,4,7,8,10,11,12], PD 23.4 trans. gives [1,2,4,7,8,10,11]")
    | .mars    => ("kuja_bav",    false, "Total 39 bindus; cross-verified vs BJ 9.3 & PD 23.5")
    | .mercury => ("budha_bav",   false, "Total 54 bindus; cross-verified vs BJ 9.4 & PD 23.6")
    | .jupiter => ("guru_bav",    false, "Total 56 bindus; cross-verified vs BJ 9.5 & PD 23.7")
    | .venus   => ("shukra_bav",  true,  "Total 52 bindus; BJ 9.6 & PD 23.8 give Mars=[3,5,6,9,11,12]; alternate BPHS school differs")
    | .saturn  => ("shani_bav",   false, "Total 39 bindus; cross-verified vs BJ 9.7 & PD 23.9")
  {
    text        := .bphs
    edition     := .santhanam1984
    chapter     := 66
    verse       := "1-35"
    sanskritKey := key
    school      := .parashari
    disputed    := disp
    note        := note
  }

def citationSav : SourceCitation := {
  text        := .bphs
  edition     := .santhanam1984
  chapter     := 66
  verse       := "36-40"
  sanskritKey := "samudaya_ashtakavarga"
  school      := .parashari
  note        := "Sum of all 7 planetary BAVs; always totals 337 bindus (see also Ch. 72)"
}

/-- Compile-time-checked conversion from classical 1-based house (`1..12`) to 0-based `Fin 12`.
    An out-of-range house like `0` or `13` fails to compile. -/
private def h (n : Nat) (hge : 1 ≤ n := by decide) (hle : n ≤ 12 := by decide) : Bhava :=
  ⟨n - 1, by omega⟩

/-- Exact benefic 0-based house offsets contributed by `fromRef` to `target`'s BAV. -/
def bavOffsets (target : SaptaGraha) (fromRef : Contributor) : List Bhava :=
  match target, fromRef with
  -- Sun (Total = 48: 8 + 4 + 8 + 7 + 4 + 3 + 8 + 6)
  | .sun, .planet .sun     => [h 1, h 2, h 4, h 7, h 8, h 9, h 10, h 11]
  | .sun, .planet .moon    => [h 3, h 6, h 10, h 11]
  | .sun, .planet .mars    => [h 1, h 2, h 4, h 7, h 8, h 9, h 10, h 11]
  | .sun, .planet .mercury => [h 3, h 5, h 6, h 9, h 10, h 11, h 12]
  | .sun, .planet .jupiter => [h 5, h 6, h 9, h 11]
  | .sun, .planet .venus   => [h 6, h 7, h 12]
  | .sun, .planet .saturn  => [h 1, h 2, h 4, h 7, h 8, h 9, h 10, h 11]
  | .sun, .lagna           => [h 3, h 4, h 6, h 10, h 11, h 12]
  -- Moon (Total = 49: 6 + 6 + 7 + 8 + 7 + 7 + 4 + 4)
  | .moon, .planet .sun     => [h 3, h 6, h 7, h 8, h 10, h 11]
  | .moon, .planet .moon    => [h 1, h 3, h 6, h 7, h 10, h 11]
  | .moon, .planet .mars    => [h 2, h 3, h 5, h 6, h 9, h 10, h 11]
  | .moon, .planet .mercury => [h 1, h 3, h 4, h 5, h 7, h 8, h 10, h 11]
  | .moon, .planet .jupiter => [h 1, h 4, h 7, h 8, h 10, h 11, h 12]
  | .moon, .planet .venus   => [h 3, h 4, h 5, h 7, h 9, h 10, h 11]
  | .moon, .planet .saturn  => [h 3, h 5, h 6, h 11]
  | .moon, .lagna           => [h 3, h 6, h 10, h 11]
  -- Mars (Total = 39: 5 + 3 + 7 + 4 + 4 + 4 + 7 + 5)  [FIXED: Mars=no 9; Venus=6,8,11,12]
  | .mars, .planet .sun     => [h 3, h 5, h 6, h 10, h 11]
  | .mars, .planet .moon    => [h 3, h 6, h 11]
  | .mars, .planet .mars    => [h 1, h 2, h 4, h 7, h 8, h 10, h 11]
  | .mars, .planet .mercury => [h 3, h 5, h 6, h 11]
  | .mars, .planet .jupiter => [h 6, h 10, h 11, h 12]
  | .mars, .planet .venus   => [h 6, h 8, h 11, h 12]
  | .mars, .planet .saturn  => [h 1, h 4, h 7, h 8, h 9, h 10, h 11]
  | .mars, .lagna           => [h 1, h 3, h 6, h 10, h 11]
  -- Mercury (Total = 54: 5 + 6 + 8 + 8 + 4 + 8 + 8 + 7)
  | .mercury, .planet .sun     => [h 5, h 6, h 9, h 11, h 12]
  | .mercury, .planet .moon    => [h 2, h 4, h 6, h 8, h 10, h 11]
  | .mercury, .planet .mars    => [h 1, h 2, h 4, h 7, h 8, h 9, h 10, h 11]
  | .mercury, .planet .mercury => [h 1, h 3, h 5, h 6, h 9, h 10, h 11, h 12]
  | .mercury, .planet .jupiter => [h 6, h 8, h 11, h 12]
  | .mercury, .planet .venus   => [h 1, h 2, h 3, h 4, h 5, h 8, h 9, h 11]
  | .mercury, .planet .saturn  => [h 1, h 2, h 4, h 7, h 8, h 9, h 10, h 11]
  | .mercury, .lagna           => [h 1, h 2, h 4, h 6, h 8, h 10, h 11]
  -- Jupiter (Total = 56: 9 + 5 + 7 + 8 + 8 + 6 + 4 + 9)  [FIXED: Mars=no 9; Merc=+5; Jup=1,2,3,4,7,8,10,11]
  | .jupiter, .planet .sun     => [h 1, h 2, h 3, h 4, h 7, h 8, h 9, h 10, h 11]
  | .jupiter, .planet .moon    => [h 2, h 5, h 7, h 9, h 11]
  | .jupiter, .planet .mars    => [h 1, h 2, h 4, h 7, h 8, h 10, h 11]
  | .jupiter, .planet .mercury => [h 1, h 2, h 4, h 5, h 6, h 9, h 10, h 11]
  | .jupiter, .planet .jupiter => [h 1, h 2, h 3, h 4, h 7, h 8, h 10, h 11]
  | .jupiter, .planet .venus   => [h 2, h 5, h 6, h 9, h 10, h 11]
  | .jupiter, .planet .saturn  => [h 3, h 5, h 6, h 12]
  | .jupiter, .lagna           => [h 1, h 2, h 4, h 5, h 6, h 7, h 9, h 10, h 11]
  -- Venus (Total = 52: 3 + 9 + 6 + 5 + 5 + 9 + 7 + 8)
  | .venus, .planet .sun     => [h 8, h 11, h 12]
  | .venus, .planet .moon    => [h 1, h 2, h 3, h 4, h 5, h 8, h 9, h 11, h 12]
  | .venus, .planet .mars    => [h 3, h 5, h 6, h 9, h 11, h 12]
  | .venus, .planet .mercury => [h 3, h 5, h 6, h 9, h 11]
  | .venus, .planet .jupiter => [h 5, h 8, h 9, h 10, h 11]
  | .venus, .planet .venus   => [h 1, h 2, h 3, h 4, h 5, h 8, h 9, h 10, h 11]
  | .venus, .planet .saturn  => [h 3, h 4, h 5, h 8, h 9, h 10, h 11]
  | .venus, .lagna           => [h 1, h 2, h 3, h 4, h 5, h 8, h 9, h 11]
  -- Saturn (Total = 39: 7 + 3 + 6 + 6 + 4 + 3 + 4 + 6)
  | .saturn, .planet .sun     => [h 1, h 2, h 4, h 7, h 8, h 10, h 11]
  | .saturn, .planet .moon    => [h 3, h 6, h 11]
  | .saturn, .planet .mars    => [h 3, h 5, h 6, h 10, h 11, h 12]
  | .saturn, .planet .mercury => [h 6, h 8, h 9, h 10, h 11, h 12]
  | .saturn, .planet .jupiter => [h 5, h 6, h 11, h 12]
  | .saturn, .planet .venus   => [h 6, h 11, h 12]
  | .saturn, .planet .saturn  => [h 3, h 5, h 6, h 11]
  | .saturn, .lagna           => [h 1, h 3, h 4, h 6, h 10, h 11]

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
def bavTableTotal (target : SaptaGraha) : Nat :=
  sumMap Contributor.all (fun c => (bavOffsets target c).length)

/-- Table-level grand total across all 7 planets. -/
def savTableTotal : Nat :=
  sumMap SaptaGraha.all bavTableTotal

/-- Contribution (0 or 1) from one reference point to `sign` in `target`'s BAV. -/
def contributorBindu (chart : ChartSnapshot) (target : SaptaGraha)
    (fromRef : Contributor) (sign : Rashi) : Nat :=
  let offset := houseOffset (chart.contributorSign fromRef) sign
  if (bavOffsets target fromRef).contains offset then 1 else 0

/-- *Bhinnashtakavarga* Bindus (0..8) for `target` in `sign` on a concrete chart. -/
def bavScore (chart : ChartSnapshot) (target : SaptaGraha) (sign : Rashi) : Nat :=
  sumMap Contributor.all (fun c => contributorBindu chart target c sign)

/-- Sum of `target`'s BAV Bindus across all 12 signs on a concrete chart. -/
def bavChartTotal (chart : ChartSnapshot) (target : SaptaGraha) : Nat :=
  sumMap Rashi.all (fun r => bavScore chart target r)

/-- *Sarvashtakavarga* Bindus in `sign` (sum of all 7 planets' BAV scores in `sign`). -/
def savScore (chart : ChartSnapshot) (sign : Rashi) : Nat :=
  sumMap SaptaGraha.all (fun p => bavScore chart p sign)

/-- Total *Sarvashtakavarga* Bindus across all 12 signs on a concrete chart. -/
def savChartTotal (chart : ChartSnapshot) : Nat :=
  sumMap Rashi.all (fun r => savScore chart r)

/-- Bindus in a house index (0-based from Lagna) in the chart's SAV. -/
def savHouseScore (chart : ChartSnapshot) (house : Bhava) : Nat :=
  savScore chart (advanceRashi chart.lagna house)

end TheoryOfLight.Rules.Ashtakavarga
