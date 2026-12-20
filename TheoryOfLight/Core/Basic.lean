/-!
# Core Discrete Vocabulary for Jyotish

Exact, float-free astronomical and astrological primitives:
- `Graha` (all 9 Vedic planets including Rahu/Ketu)
- `SaptaGraha` (7 classical planets with Bhinnashtakavarga tables)
- `Contributor` (7 classical planets + Lagna)
- `Rashi` (12 zodiac signs, 0-indexed Aries = 0 .. Pisces = 11)
- `Bhava` (12 houses, 0-indexed 1st house = 0 .. 12th house = 11)
- `Nakshatra` (27 lunar mansions) & `Pada` (4 quarters)
- `Arcsec` (sidereal longitude in exact integer arcseconds `0 .. 1295999`)
-/

namespace TheoryOfLight.Core

/-- The 9 Vedic planets (*Nava Grahas*). -/
inductive Graha where
  | sun
  | moon
  | mars
  | mercury
  | jupiter
  | venus
  | saturn
  | rahu
  | ketu
  deriving Repr, DecidableEq, BEq, Inhabited

/-- The 7 classical planets that have individual *Bhinnashtakavarga* tables. -/
inductive SaptaGraha where
  | sun
  | moon
  | mars
  | mercury
  | jupiter
  | venus
  | saturn
  deriving Repr, DecidableEq, BEq, Inhabited

def SaptaGraha.toGraha : SaptaGraha → Graha
  | .sun     => .sun
  | .moon    => .moon
  | .mars    => .mars
  | .mercury => .mercury
  | .jupiter => .jupiter
  | .venus   => .venus
  | .saturn  => .saturn

def SaptaGraha.all : List SaptaGraha :=
  [.sun, .moon, .mars, .mercury, .jupiter, .venus, .saturn]

/-- The 8 reference points (*Ashtaka*) contributing Bindus in Ashtakavarga. -/
inductive Contributor where
  | planet (g : SaptaGraha)
  | lagna
  deriving Repr, DecidableEq, BEq

def Contributor.all : List Contributor :=
  SaptaGraha.all.map Contributor.planet ++ [.lagna]

/-- The 12 sidereal zodiac signs (*Rashis*). -/
inductive Rashi where
  | aries
  | taurus
  | gemini
  | cancer
  | leo
  | virgo
  | libra
  | scorpio
  | sagittarius
  | capricorn
  | aquarius
  | pisces
  deriving Repr, DecidableEq, BEq, Inhabited

def Rashi.toFin : Rashi → Fin 12
  | .aries       => ⟨0, by decide⟩
  | .taurus      => ⟨1, by decide⟩
  | .gemini      => ⟨2, by decide⟩
  | .cancer      => ⟨3, by decide⟩
  | .leo         => ⟨4, by decide⟩
  | .virgo       => ⟨5, by decide⟩
  | .libra       => ⟨6, by decide⟩
  | .scorpio     => ⟨7, by decide⟩
  | .sagittarius => ⟨8, by decide⟩
  | .capricorn   => ⟨9, by decide⟩
  | .aquarius    => ⟨10, by decide⟩
  | .pisces      => ⟨11, by decide⟩

def Rashi.ofFin (i : Fin 12) : Rashi :=
  match i.val with
  | 0  => .aries
  | 1  => .taurus
  | 2  => .gemini
  | 3  => .cancer
  | 4  => .leo
  | 5  => .virgo
  | 6  => .libra
  | 7  => .scorpio
  | 8  => .sagittarius
  | 9  => .capricorn
  | 10 => .aquarius
  | _  => .pisces

def Rashi.all : List Rashi :=
  [.aries, .taurus, .gemini, .cancer, .leo, .virgo,
   .libra, .scorpio, .sagittarius, .capricorn, .aquarius, .pisces]

/-- 0-based house index (`0` = 1st house, `11` = 12th house). -/
abbrev Bhava := Fin 12

/-- Count houses inclusively from `origin` to `target` (0-based: same sign = 0, i.e., 1st house). -/
def houseOffset (origin target : Rashi) : Bhava :=
  ⟨(target.toFin.val + 12 - origin.toFin.val) % 12, Nat.mod_lt _ (by decide)⟩

/-- Advance `origin` forward by `offset` houses (0-based). -/
def advanceRashi (origin : Rashi) (offset : Bhava) : Rashi :=
  Rashi.ofFin ⟨(origin.toFin.val + offset.val) % 12, Nat.mod_lt _ (by decide)⟩

/-- The 27 Nakshatras (0-indexed: Ashwini = 0 .. Revati = 26). -/
abbrev Nakshatra := Fin 27

/-- The 4 Padas within a Nakshatra (0-indexed: 1st = 0 .. 4th = 3). -/
abbrev Pada := Fin 4

/-- Total arcseconds in a full zodiac circle: `360 * 60 * 60 = 1,296,000`. -/
def fullCircleArcsec : Nat := 1296000

/-- Arcseconds in one Rashi (30°). -/
def rashiArcsec : Nat := 108000

/-- Arcseconds in one Nakshatra (13°20' = 48,000"). -/
def nakshatraArcsec : Nat := 48000

/-- Arcseconds in one Pada (3°20' = 12,000"). -/
def padaArcsec : Nat := 12000

/-- Exact sidereal longitude represented as integer arcseconds in `[0, 1296000)`. -/
structure Arcsec where
  val : Nat
  lt_full : val < fullCircleArcsec
  deriving Repr, DecidableEq

def Arcsec.mkMod (n : Nat) : Arcsec :=
  ⟨n % fullCircleArcsec, Nat.mod_lt _ (by decide)⟩

def Arcsec.add (a b : Arcsec) : Arcsec :=
  Arcsec.mkMod (a.val + b.val)

def Arcsec.rashiOf (a : Arcsec) : Rashi :=
  Rashi.ofFin ⟨(a.val / rashiArcsec) % 12, Nat.mod_lt _ (by decide)⟩

def Arcsec.nakshatraOf (a : Arcsec) : Nakshatra :=
  ⟨(a.val / nakshatraArcsec) % 27, Nat.mod_lt _ (by decide)⟩

def Arcsec.padaOf (a : Arcsec) : Pada :=
  ⟨(a.val / padaArcsec) % 4, Nat.mod_lt _ (by decide)⟩

end TheoryOfLight.Core
