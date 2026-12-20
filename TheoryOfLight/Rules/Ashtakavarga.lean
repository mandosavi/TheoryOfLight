import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Provenance
import TheoryOfLight.Core.Chart

/-!
# Ashtakavarga Rules (*BPHS*, Santhanam 1984, Ch. 66–72)

Encodes the exact 7-planet × 8-contributor *Bhinnashtakavarga* (BAV) benefic
house tables using 0-based house offsets (`0` = 1st house, `11` = 12th house).

Classical unreduced constants:
- Sun:     48
- Moon:    49
- Mars:    39
- Mercury: 54
- Jupiter: 56
- Venus:   52
- Saturn:  39
- **SAV Total: 337**

Note: Classical printed recensions occasionally differ by ±1 house on Moon-from-Jupiter,
Moon-from-Saturn, or Venus-from-Jupiter; the `disputed` flag on `citationAshtakavarga`
keeps that textual caveat visible inside every proof trace.
-/

namespace TheoryOfLight.Rules.Ashtakavarga

open TheoryOfLight.Core

def citationBav (target : SaptaGraha) : SourceCitation :=
  let (ch, key, disp, note) := match target with
    | .sun     => (66, "surya_bav",   false, "Total 48 bindus")
    | .moon    => (67, "chandra_bav", true,  "Total 49 bindus; minor recension variants exist for Jupiter/Saturn rows")
    | .mars    => (68, "kuja_bav",    false, "Total 39 bindus")
    | .mercury => (69, "budha_bav",   false, "Total 54 bindus")
    | .jupiter => (70, "guru_bav",    false, "Total 56 bindus")
    | .venus   => (71, "shukra_bav",  true,  "Total 52 bindus; minor recension variants exist across BPHS/Phaladeepika")
    | .saturn  => (72, "shani_bav",   false, "Total 39 bindus")
  {
    text        := .bphs
    edition     := .santhanam1984
    chapter     := ch
    verse       := "1-20"
    sanskritKey := key
    school      := .parashari
    disputed    := disp
    note        := note
  }

/-- Helper converting 1-based classical house numbers (`1..12`) into `Fin 12` (`0..11`). -/
private def h (n : Nat) : Bhava :=
  ⟨(n - 1) % 12, Nat.mod_lt _ (by decide)⟩

/-- Exact benefic 0-based house offsets contributed by `fromRef` to `target`'s BAV. -/
def bavOffsets (target : SaptaGraha) (fromRef : Contributor) : List Bhava :=
  match target, fromRef with
  -- Sun (Total = 48: 8 + 4 + 8 + 7 + 4 + 3 + 8 + 6)
  | .sun, .planet .sun     => [1, 2, 4, 7, 8, 9, 10, 11].map h
  | .sun, .planet .moon    => [3, 6, 10, 11].map h
  | .sun, .planet .mars    => [1, 2, 4, 7, 8, 9, 10, 11].map h
  | .sun, .planet .mercury => [3, 5, 6, 9, 10, 11, 12].map h
  | .sun, .planet .jupiter => [5, 6, 9, 11].map h
  | .sun, .planet .venus   => [6, 7, 12].map h
  | .sun, .planet .saturn  => [1, 2, 4, 7, 8, 9, 10, 11].map h
  | .sun, .lagna           => [3, 4, 6, 10, 11, 12].map h
  -- Moon (Total = 49: 6 + 6 + 7 + 8 + 7 + 7 + 4 + 4)
  | .moon, .planet .sun     => [3, 6, 7, 8, 10, 11].map h
  | .moon, .planet .moon    => [1, 3, 6, 7, 10, 11].map h
  | .moon, .planet .mars    => [2, 3, 5, 6, 9, 10, 11].map h
  | .moon, .planet .mercury => [1, 3, 4, 5, 7, 8, 10, 11].map h
  | .moon, .planet .jupiter => [1, 4, 7, 8, 10, 11, 12].map h
  | .moon, .planet .venus   => [3, 4, 5, 7, 9, 10, 11].map h
  | .moon, .planet .saturn  => [3, 5, 6, 11].map h
  | .moon, .lagna           => [3, 6, 10, 11].map h
  -- Mars (Total = 39: 5 + 3 + 8 + 4 + 4 + 3 + 7 + 5)
  | .mars, .planet .sun     => [3, 5, 6, 10, 11].map h
  | .mars, .planet .moon    => [3, 6, 11].map h
  | .mars, .planet .mars    => [1, 2, 4, 7, 8, 9, 10, 11].map h
  | .mars, .planet .mercury => [3, 5, 6, 11].map h
  | .mars, .planet .jupiter => [6, 10, 11, 12].map h
  | .mars, .planet .venus   => [6, 7, 12].map h
  | .mars, .planet .saturn  => [1, 4, 7, 8, 9, 10, 11].map h
  | .mars, .lagna           => [1, 3, 6, 10, 11].map h
  -- Mercury (Total = 54: 5 + 6 + 8 + 8 + 4 + 8 + 8 + 7)
  | .mercury, .planet .sun     => [5, 6, 9, 11, 12].map h
  | .mercury, .planet .moon    => [2, 4, 6, 8, 10, 11].map h
  | .mercury, .planet .mars    => [1, 2, 4, 7, 8, 9, 10, 11].map h
  | .mercury, .planet .mercury => [1, 3, 5, 6, 9, 10, 11, 12].map h
  | .mercury, .planet .jupiter => [6, 8, 11, 12].map h
  | .mercury, .planet .venus   => [1, 2, 3, 4, 5, 8, 9, 11].map h
  | .mercury, .planet .saturn  => [1, 2, 4, 7, 8, 9, 10, 11].map h
  | .mercury, .lagna           => [1, 2, 4, 6, 8, 10, 11].map h
  -- Jupiter (Total = 56: 9 + 5 + 8 + 7 + 8 + 6 + 4 + 9)
  | .jupiter, .planet .sun     => [1, 2, 3, 4, 7, 8, 9, 10, 11].map h
  | .jupiter, .planet .moon    => [2, 5, 7, 9, 11].map h
  | .jupiter, .planet .mars    => [1, 2, 4, 7, 8, 9, 10, 11].map h
  | .jupiter, .planet .mercury => [1, 2, 4, 6, 9, 10, 11].map h
  | .jupiter, .planet .jupiter => [1, 2, 4, 5, 6, 9, 10, 11].map h
  | .jupiter, .planet .venus   => [2, 5, 6, 9, 10, 11].map h
  | .jupiter, .planet .saturn  => [3, 5, 6, 12].map h
  | .jupiter, .lagna           => [1, 2, 4, 5, 6, 7, 9, 10, 11].map h
  -- Venus (Total = 52: 3 + 9 + 6 + 5 + 5 + 9 + 7 + 8)
  | .venus, .planet .sun     => [8, 11, 12].map h
  | .venus, .planet .moon    => [1, 2, 3, 4, 5, 8, 9, 11, 12].map h
  | .venus, .planet .mars    => [3, 5, 6, 9, 11, 12].map h
  | .venus, .planet .mercury => [3, 5, 6, 9, 11].map h
  | .venus, .planet .jupiter => [5, 8, 9, 10, 11].map h
  | .venus, .planet .venus   => [1, 2, 3, 4, 5, 8, 9, 10, 11].map h
  | .venus, .planet .saturn  => [3, 4, 5, 8, 9, 10, 11].map h
  | .venus, .lagna           => [1, 2, 3, 4, 5, 8, 9, 11].map h
  -- Saturn (Total = 39: 7 + 3 + 6 + 6 + 4 + 3 + 4 + 6)
  | .saturn, .planet .sun     => [1, 2, 4, 7, 8, 10, 11].map h
  | .saturn, .planet .moon    => [3, 6, 11].map h
  | .saturn, .planet .mars    => [3, 5, 6, 10, 11, 12].map h
  | .saturn, .planet .mercury => [6, 8, 9, 10, 11, 12].map h
  | .saturn, .planet .jupiter => [5, 6, 11, 12].map h
  | .saturn, .planet .venus   => [6, 11, 12].map h
  | .saturn, .planet .saturn  => [3, 5, 6, 11].map h
  | .saturn, .lagna           => [1, 3, 4, 6, 10, 11].map h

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
