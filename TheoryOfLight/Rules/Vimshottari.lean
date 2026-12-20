import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Provenance

/-!
# Vimshottari Dasha Rules (*BPHS*, Santhanam 1984, Ch. 46)

Exact 9-planet, 120-year *Vimshottari* sequence and Nakshatra lordships.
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

end TheoryOfLight.Rules.Vimshottari
