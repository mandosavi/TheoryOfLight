import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Provenance

/-!
# Vimshottari Dasha Rules (*BPHS*, Santhanam 1984, Ch. 46)

Exact 9-planet, 120-year *Vimshottari* sequence, Nakshatra lordships, and
**float-free rational Mahadasha / Antardasha / Pratyantardasha computation**
with explicit `DashaYearBasis` (zero `partial`, zero floating-point rounding).
-/

namespace TheoryOfLight.Rules.Vimshottari

open TheoryOfLight.Core

def citationVimshottari : SourceCitation := {
  text        := .bphs
  edition     := .santhanam1984
  chapter     := 46
  verse       := "12-15"
  sanskritKey := "krittikatah_samarabhya_vimshottari"
  school      := .parashari
  note        := "120-yr cycle; BPHS literally starts at Krittika = Sun (6), mathematically equivalent to Ashwini = Ketu (7) since 3 × 9 = 27"
}

def citationDashaYearBasis : SourceCitation := {
  text        := .bphs
  edition     := .unspecified
  chapter     := 0
  verse       := "post-classical"
  sanskritKey := "vimshottari_varsha_mana"
  school      := .parashari
  disputed    := true
  note        := "Modern calendar conversion (BPHS Ch. 46 vv. 12-15 does not prescribe Gregorian/Julian day counts): 360 (Savana), 365.2425 (Gregorian), 365.25 (Julian), or 365.256363 (sidereal)"
}

/-- Fixed 9-planet Vimshottari sequence starting from Ketu (Ashwini). -/
def vimshottariOrder : List Graha :=
  [.ketu, .venus, .sun, .moon, .mars, .rahu, .jupiter, .saturn, .mercury]

/-- Exact Mahadasha duration in years for each planet. -/
def mahadashaYears : Graha → Nat
  | .ketu    => 7
  | .venus   => 20
  | .sun     => 6
  | .moon    => 10
  | .mars    => 7
  | .rahu    => 18
  | .jupiter => 16
  | .saturn  => 19
  | .mercury => 17

/-- Total years in one complete Vimshottari Mahadasha cycle. -/
def totalCycleYears : Nat :=
  vimshottariOrder.foldl (fun acc g => acc + mahadashaYears g) 0

/-- Next Mahadasha lord in the 9-planet Vimshottari cycle. -/
def nextLord : Graha → Graha
  | .ketu    => .venus
  | .venus   => .sun
  | .sun     => .moon
  | .moon    => .mars
  | .mars    => .rahu
  | .rahu    => .jupiter
  | .jupiter => .saturn
  | .saturn  => .mercury
  | .mercury => .ketu

/-- Nakshatra lord (cycles through `vimshottariOrder` mod 9 across 27 Nakshatras). -/
def nakshatraLord (n : Nakshatra) : Graha :=
  match n.val % 9 with
  | 0 => .ketu
  | 1 => .venus
  | 2 => .sun
  | 3 => .moon
  | 4 => .mars
  | 5 => .rahu
  | 6 => .jupiter
  | 7 => .saturn
  | _ => .mercury

/-- Exact 0-based index into `vimshottariOrder` (`0` = Ketu .. `8` = Mercury). -/
def lordAtIndex (i : Nat) : Graha :=
  match i % 9 with
  | 0 => .ketu
  | 1 => .venus
  | 2 => .sun
  | 3 => .moon
  | 4 => .mars
  | 5 => .rahu
  | 6 => .jupiter
  | 7 => .saturn
  | _ => .mercury

/-- Explicit exact-rational year length (`daysNum / daysDen` days per year). -/
inductive DashaYearBasis where
  | gregorian365_2425
  | julian365_25
  | sidereal365_256363
  | savana360
  deriving Repr, DecidableEq, BEq, Inhabited

def DashaYearBasis.daysNum : DashaYearBasis → Nat
  | .gregorian365_2425   => 146097
  | .julian365_25        => 1461
  | .sidereal365_256363  => 365256363
  | .savana360           => 360

def DashaYearBasis.daysDen : DashaYearBasis → Nat
  | .gregorian365_2425   => 400
  | .julian365_25        => 4
  | .sidereal365_256363  => 1000000
  | .savana360           => 1

def DashaYearBasis.label : DashaYearBasis → String
  | .gregorian365_2425   => "gregorian_365.2425"
  | .julian365_25        => "julian_365.25"
  | .sidereal365_256363  => "sidereal_365.256363"
  | .savana360           => "savana_360"

/-- Exact reduced non-negative rational number `num / den` with compile-time `0 < den`. -/
structure ExactRat where
  num : Nat
  den : Nat
  den_pos : 0 < den
  deriving Repr, DecidableEq

instance : BEq ExactRat where
  beq a b := a.num == b.num && a.den == b.den

instance : Inhabited ExactRat where
  default := ⟨0, 1, Nat.zero_lt_one⟩

def ExactRat.reduce (n d : Nat) (hd : 0 < d) : ExactRat :=
  let g := Nat.gcd n d
  have hg : 0 < g := Nat.gcd_pos_of_pos_right n hd
  have hle : g ≤ d := Nat.le_of_dvd hd (Nat.gcd_dvd_right n d)
  ⟨n / g, d / g, Nat.div_pos hle hg⟩

/-- Exact Vimshottari birth balance remaining in the first Mahadasha (in years). -/
def birthBalanceYears (moon : Arcsec) : ExactRat :=
  let elapsed := moon.val % nakshatraArcsec
  let remaining := nakshatraArcsec - elapsed
  let firstYears := mahadashaYears (nakshatraLord moon.nakshatraOf)
  ExactRat.reduce (firstYears * remaining) nakshatraArcsec (by decide)

/-- Sum of `k` consecutive Mahadasha base years starting at `startIdx`. -/
def sumBaseYears (startIdx : Nat) : Nat → Nat
  | 0     => 0
  | k + 1 => mahadashaYears (lordAtIndex startIdx) + sumBaseYears (startIdx + 1) k

/-- Structurally terminating bucket selector over exact integer ticks.
    Precondition: `0 < k`, `cursor ≤ pos`, and `pos < cursor + sumBaseYears startIdx k * unitScale`.
    Returns `(lordIdx, bucketStart, bucketWidth)` for the first bucket with `pos < cursor + width`. -/
def findDashaBucket (startIdx : Nat) (cursor pos unitScale : Nat) : Nat → Nat × Nat × Nat
  | 0     =>
    let g := lordAtIndex startIdx
    (startIdx % 9, cursor, mahadashaYears g * unitScale)
  | k + 1 =>
    let g := lordAtIndex startIdx
    let w := mahadashaYears g * unitScale
    if pos < cursor + w || k == 0 then
      (startIdx % 9, cursor, w)
    else
      findDashaBucket (startIdx + 1) (cursor + w) pos unitScale k

/-- Result of exact, float-free Vimshottari MD / AD / PD evaluation at `elapsedSeconds` post-birth.
    `mdEndAgeYears` / `adEndAgeYears` / `pdEndAgeYears` are exact reduced rationals.
    `*EndElapsedSeconds` are floor-truncated (`Nat.div`) elapsed seconds from birth. -/
structure VimshottariResult where
  birthNakshatra : Nakshatra
  birthPada : Pada
  birthLord : Graha
  basis : DashaYearBasis
  elapsedSeconds : Nat
  birthBalanceYears : ExactRat
  mahadasha : Graha
  antardasha : Graha
  pratyantardasha : Graha
  mdEndAgeYears : ExactRat
  adEndAgeYears : ExactRat
  pdEndAgeYears : ExactRat
  mdEndElapsedSeconds : Nat
  adEndElapsedSeconds : Nat
  pdEndElapsedSeconds : Nat
  deriving Repr, DecidableEq, Inhabited

/-- Compute exact Vimshottari Mahadasha, Antardasha, and Pratyantardasha at `elapsedSeconds`
    after birth using pure cross-multiplied integer arithmetic (handles 120-year wrap cleanly). -/
def computeVimshottariAt (moon : Arcsec) (elapsedSeconds : Nat)
    (basis : DashaYearBasis := .gregorian365_2425) : VimshottariResult :=
  let nak := moon.nakshatraOf
  let pada := moon.padaOf
  let startIdx := nak.val % 9
  let firstLord := lordAtIndex startIdx
  let firstYears := mahadashaYears firstLord
  let elapsedInNak := moon.val % nakshatraArcsec

  have hbd : 0 < basis.daysNum := by cases basis <;> decide
  have hnak : 0 < nakshatraArcsec := by decide
  let tNum := elapsedSeconds * basis.daysDen
  let tDen := 86400 * basis.daysNum
  have htDen : 0 < tDen := Nat.mul_pos (by decide) hbd
  let yearTicks := nakshatraArcsec * tDen
  have hyt : 0 < yearTicks := Nat.mul_pos hnak htDen
  let firstElapsedTicks := firstYears * elapsedInNak * tDen
  let cycleTicks := 120 * yearTicks

  let totalTicks := tNum * nakshatraArcsec + firstElapsedTicks
  let cycleNum := totalTicks / cycleTicks
  let pos := totalTicks % cycleTicks

  -- Level 1: Mahadasha (unitScale = yearTicks; sum of 9 buckets = 120 * yearTicks)
  let (mdIdx, mdStart, mdWidth) := findDashaBucket startIdx 0 pos yearTicks 9
  let mdLord := lordAtIndex mdIdx
  let mdYrs := mahadashaYears mdLord

  -- Level 2: Antardasha (scale × 120; unitScale = mdYrs * yearTicks)
  let adPos := (pos - mdStart) * 120
  let (adIdx, adStart, adWidth) := findDashaBucket mdIdx 0 adPos (mdYrs * yearTicks) 9
  let adLord := lordAtIndex adIdx
  let adBaseYrs := mahadashaYears adLord

  -- Level 3: Pratyantardasha (scale × 120 again; unitScale = mdYrs * adBaseYrs * yearTicks)
  let pdPos := (adPos - adStart) * 120
  let (pdIdx, pdStart, pdWidth) := findDashaBucket adIdx 0 pdPos (mdYrs * adBaseYrs * yearTicks) 9
  let pdLord := lordAtIndex pdIdx

  -- Exact absolute end ages from birth (subtract `firstElapsedTicks` at the end to avoid Nat underflow)
  let cycleBase := cycleNum * cycleTicks
  let mdEndTicks := cycleBase + mdStart + mdWidth - firstElapsedTicks
  let adEndTicks120 := (cycleBase + mdStart) * 120 + adStart + adWidth - firstElapsedTicks * 120
  let pdEndTicks14400 :=
    ((cycleBase + mdStart) * 120 + adStart) * 120 + pdStart + pdWidth - firstElapsedTicks * 14400

  let secDenBase := nakshatraArcsec * basis.daysDen
  let mdEndSec := mdEndTicks / secDenBase
  let adEndSec := adEndTicks120 / (secDenBase * 120)
  let pdEndSec := pdEndTicks14400 / (secDenBase * 14400)

  {
    birthNakshatra      := nak
    birthPada           := pada
    birthLord           := firstLord
    basis               := basis
    elapsedSeconds      := elapsedSeconds
    birthBalanceYears   := birthBalanceYears moon
    mahadasha           := mdLord
    antardasha          := adLord
    pratyantardasha     := pdLord
    mdEndAgeYears       := ExactRat.reduce mdEndTicks yearTicks hyt
    adEndAgeYears       := ExactRat.reduce adEndTicks120 (yearTicks * 120) (Nat.mul_pos hyt (by decide))
    pdEndAgeYears       := ExactRat.reduce pdEndTicks14400 (yearTicks * 14400) (Nat.mul_pos hyt (by decide))
    mdEndElapsedSeconds := mdEndSec
    adEndElapsedSeconds := adEndSec
    pdEndElapsedSeconds := pdEndSec
  }

end TheoryOfLight.Rules.Vimshottari