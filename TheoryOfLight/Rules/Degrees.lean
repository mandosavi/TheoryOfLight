import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Outcome
import TheoryOfLight.Core.Provenance
import TheoryOfLight.Core.Chart
import TheoryOfLight.Rules.Parashari

/-!
# Degree-Dependent Classical Rules (*BPHS* Ch. 3, Ch. 6, Ch. 32 & *Surya Siddhanta*)

Pure, float-free integer arithmetic directly over `Arcsec` longitudes:
1. **Navamsha (D-9)** — *BPHS* Ch. 6 v. 12 (movable from self, fixed from 9th, dual from 5th).
2. **Dashamsha (D-10)** — *BPHS* Ch. 6 vv. 13–14 (odd from self, even from 9th, 3° slices).
3. **Deep Exaltation & Debilitation Degrees** — *BPHS* Ch. 3 vv. 49–50 (7 visible planets only).
4. **Combustion (*Moudhya* / *Asta*) Orbs** — *Surya Siddhanta* (direct vs. retrograde orbs
   for Mercury/Venus explicitly parameterized; flagged `disputed := true`).
5. **Chara Karakas (`chara7` vs. `chara8`)** — *BPHS* Ch. 32 (K.N. Rao 7-karaka vs. 8-karaka
   with Rahu reversed `30° - deg`; exact degree ties always return `Outcome.conflict`).
-/

namespace TheoryOfLight.Rules.Degrees

open TheoryOfLight.Core
open TheoryOfLight.Rules.Parashari

def citationNavamsha : SourceCitation := {
  text        := .bphs
  edition     := .santhanam1984
  chapter     := 6
  verse       := "12"
  sanskritKey := "navamsha_charasthiradvisvabhava"
  school      := .parashari
  note        := "3°20' (12,000\") slices: movable from self, fixed from 9th, dual from 5th (equivalent to continuous pada mod 12)"
}

def citationDashamsha : SourceCitation := {
  text        := .bphs
  edition     := .santhanam1984
  chapter     := 6
  verse       := "13-14"
  sanskritKey := "dashamsha_ojayugma"
  school      := .parashari
  note        := "3°00' (10,800\") slices: v. 13 puts odd signs from self and even signs from 9th; v. 14 governs Dikpala deity order (forward odd, vyutkramena/reverse even — a minority variant misreads vyutkramena as reversing even sign order)"
}

def citationDeepDignity : SourceCitation := {
  text        := .bphs
  edition     := .santhanam1984
  chapter     := 3
  verse       := "49-50"
  sanskritKey := "uchchabhaga_neechabhaga"
  school      := .parashari
  note        := "Deep exaltation degrees for 7 visible planets only: Su 10 Ar, Mo 3 Ta, Ma 28 Cp, Me 15 Vi, Ju 5 Cn, Ve 27 Pi, Sa 20 Li (debilitation = +180°)"
}

def citationCombustion : SourceCitation := {
  text        := .suryaSiddhanta
  edition     := .unspecified
  chapter     := 9
  verse       := "6-9"
  sanskritKey := "kalabhaga_asta"
  school      := .parashari
  disputed    := true
  note        := "5 taragrahas only: v. 6 Ju 11°, Sa 15°, Ma 17°; v. 7 Ve 8° west-setting/east-rising (retrograde) vs. 10° east-setting/west-rising (direct); v. 8 Me 12° (retrograde) vs. 14° (direct); v. 9 kalabhaga (time-degrees) approximated here by ecliptic longitude; retrograde flag must be supplied externally"
}

def citationCombustionMoon : SourceCitation := {
  text        := .suryaSiddhanta
  edition     := .unspecified
  chapter     := 10
  verse       := "2"
  sanskritKey := "chandra_dvadasha_bhaga"
  school      := .parashari
  disputed    := true
  note        := "Moon 12° lunar visibility / tithi threshold (separate from Ch. 9's 5 taragrahas); ecliptic-longitude orb approximates oblique visibility"
}

def citationChara7 : SourceCitation := {
  text        := .bphs
  edition     := .santhanam1984
  chapter     := 32
  verse       := "1-17"
  sanskritKey := "sapta_chara_karaka"
  school      := .parashari
  disputed    := true
  note        := "7-karaka scheme (Sun-Saturn, excluding Rahu/Ketu) — K.N. Rao drops PiK (roles AK, AmK, BK, MK, PK, GK, DK); literal BPHS Ch. 32 vv. 3, 13-15 list 8 roles and v. 16 merges MK=PK; v. 17 prescribes lopa/Sthira fallback on ties, whereas this engine surfaces Outcome.conflict"
}

def citationChara8 : SourceCitation := {
  text        := .bphs
  edition     := .santhanam1984
  chapter     := 32
  verse       := "1-17"
  sanskritKey := "ashta_chara_karaka"
  school      := .parashari
  disputed    := true
  note        := "8-karaka scheme (Sun-Saturn + Rahu reversed 30° - deg, v. 5; roles AK in v. 3 and AmK, BK, MK, PiK, PK, GK, DK in vv. 13-15) — alternate BPHS Ch. 32 / Sanjay Rath lineage; v. 17 prescribes lopa/Sthira fallback on ties, whereas this engine surfaces Outcome.conflict"
}

/-! ## Basic Arcsecond Geometry -/

/-- Exact position inside the current 30° Rashi (`0 .. 107999`). -/
def degInSignArcsec (a : Arcsec) : Nat :=
  a.val % rashiArcsec

/-- Shortest circular angular distance between two longitudes (`0 .. 648000`). -/
def circularDistanceArcsec (a b : Arcsec) : Nat :=
  let diff := if a.val ≥ b.val then a.val - b.val else b.val - a.val
  if diff ≤ fullCircleArcsec / 2 then diff else fullCircleArcsec - diff

/-! ## Divisional Charts (*Vargas*, BPHS Ch. 6) -/

/-- Sign modality (`0` = movable/chara, `1` = fixed/sthira, `2` = dual/dvisvabhava). -/
def signModality (r : Rashi) : Fin 3 :=
  ⟨r.toFin.val % 3, Nat.mod_lt _ (by decide)⟩

/-- True for odd (*vishama*/masculine) signs: Aries, Gemini, Leo, Libra, Sagittarius, Aquarius. -/
def isOddSign (r : Rashi) : Bool :=
  r.toFin.val % 2 == 0

/-- **D-9 Navamsha** (*BPHS* Ch. 6 v. 12): movable from self, fixed from 9th, dual from 5th. -/
def navamshaSign (a : Arcsec) : Rashi :=
  let r := a.rashiOf
  let slice := degInSignArcsec a / padaArcsec  -- 0..8 (each 3°20' = 12,000")
  let startOffset : Nat :=
    match (signModality r).val with
    | 0 => 0  -- movable: from self
    | 1 => 8  -- fixed: from 9th (0-based offset 8)
    | _ => 4  -- dual: from 5th (0-based offset 4)
  Rashi.ofFin ⟨(r.toFin.val + startOffset + slice) % 12, Nat.mod_lt _ (by decide)⟩

/-- Exact slice width for D-10 Dashamsha (`3°00' = 10,800"`). -/
def dashamshaArcsec : Nat := 10800

/-- **D-10 Dashamsha** (*BPHS* Ch. 6 vv. 13–14): odd from self, even from 9th (3° = 10,800" slices). -/
def dashamshaSign (a : Arcsec) : Rashi :=
  let r := a.rashiOf
  let slice := degInSignArcsec a / dashamshaArcsec  -- 0..9 (each 3°00' = 10,800")
  let startOffset : Nat := if isOddSign r then 0 else 8
  Rashi.ofFin ⟨(r.toFin.val + startOffset + slice) % 12, Nat.mod_lt _ (by decide)⟩

/-- True when a longitude occupies the same sign in D-1 Rashi and D-9 Navamsha. -/
def isVargottama (a : Arcsec) : Bool :=
  a.rashiOf == navamshaSign a

/-! ## Deep Exaltation & Debilitation (*BPHS* Ch. 3 vv. 49–50) -/

private def signDegArcsec (r : Rashi) (deg : Nat) (h : deg < 30 := by decide) : Arcsec :=
  ⟨r.toFin.val * rashiArcsec + deg * 3600, by
    have hr : r.toFin.val < 12 := r.toFin.isLt
    unfold rashiArcsec fullCircleArcsec
    omega⟩

/-- Exact deep exaltation longitude (*Uchchabhaga*) for the 7 visible planets. -/
def deepExaltationArcsec : SaptaGraha → Arcsec
  | .sun     => signDegArcsec .aries 10
  | .moon    => signDegArcsec .taurus 3
  | .mars    => signDegArcsec .capricorn 28
  | .mercury => signDegArcsec .virgo 15
  | .jupiter => signDegArcsec .cancer 5
  | .venus   => signDegArcsec .pisces 27
  | .saturn  => signDegArcsec .libra 20

/-- Exact deep debilitation longitude (*Neechabhaga*), 180° opposite deep exaltation. -/
def deepDebilitationArcsec (p : SaptaGraha) : Arcsec :=
  (deepExaltationArcsec p).add ⟨fullCircleArcsec / 2, by decide⟩

/-- Angular distance in arcseconds from a planet's deep exaltation degree (`0 .. 648000`). -/
def distFromDeepExaltation (p : SaptaGraha) (a : Arcsec) : Nat :=
  circularDistanceArcsec (deepExaltationArcsec p) a

/-! ## Combustion (*Asta* / *Moudhya*, *Surya Siddhanta*) -/

/-- Classical combustion orb in arcseconds (`none` for Sun itself). -/
def combustionOrbArcsec (p : SaptaGraha) (isRetrograde : Bool := false) : Option Nat :=
  match p with
  | .sun     => none
  | .moon    => some (12 * 3600)
  | .mars    => some (17 * 3600)
  | .mercury => some ((if isRetrograde then 12 else 14) * 3600)
  | .jupiter => some (11 * 3600)
  | .venus   => some ((if isRetrograde then 8 else 10) * 3600)
  | .saturn  => some (15 * 3600)

/-- True if `planetPos` lies within (inclusive) `p`'s combustion orb from `sunPos`. -/
def isCombust (sunPos planetPos : Arcsec) (p : SaptaGraha)
    (isRetrograde : Bool := false) : Bool :=
  match combustionOrbArcsec p isRetrograde with
  | none     => false
  | some orb => circularDistanceArcsec sunPos planetPos ≤ orb

/-! ## Chara Karakas (*BPHS* Ch. 32: `chara7` vs. `chara8`) -/

inductive CharaKarakaRole where
  | ak  -- Atmakaraka (Soul / Self)
  | amk -- Amatyakaraka (Career / Minister)
  | bk  -- Bhratrukaraka (Siblings)
  | mk  -- Matrukaraka (Mother)
  | pik -- Pitrukaraka (Father; chara8 only)
  | pk  -- Putrakaraka (Children)
  | gk  -- Gnatikaraka (Obstacles / Strife)
  | dk  -- Darakaraka (Spouse)
  deriving Repr, DecidableEq, BEq, Inhabited

def CharaKarakaRole.code : CharaKarakaRole → String
  | .ak  => "AK"
  | .amk => "AmK"
  | .bk  => "BK"
  | .mk  => "MK"
  | .pik => "PiK"
  | .pk  => "PK"
  | .gk  => "GK"
  | .dk  => "DK"

/-- Effective degree-in-sign in arcseconds for Chara Karaka ranking.
    Rahu moves retrograde, so its effective progress is `30° - (lon % 30°)` (in `[1, 108000]`;
    at exact `0°00'00"`, `108000"` = `30°00'00"` is the right-limit of retrograde motion).
    Note: Ketu is excluded from both `chara7` and `chara8`. -/
def charaEffectiveDegArcsec (chart : ChartSnapshot) (g : Graha) : Nat :=
  let d := degInSignArcsec (chart.longitudes g)
  match g with
  | .rahu => rashiArcsec - d
  | _     => d

def charaRoles7 : List CharaKarakaRole :=
  [.ak, .amk, .bk, .mk, .pk, .gk, .dk]

def charaRoles8 : List CharaKarakaRole :=
  [.ak, .amk, .bk, .mk, .pik, .pk, .gk, .dk]

def insertDesc (entry : Graha × Nat) : List (Graha × Nat) → List (Graha × Nat)
  | []      => [entry]
  | x :: xs =>
    if entry.snd ≥ x.snd then entry :: x :: xs
    else x :: insertDesc entry xs

def sortDesc : List (Graha × Nat) → List (Graha × Nat)
  | []      => []
  | x :: xs => insertDesc x (sortDesc xs)

def findTieGroups (sorted : List (Graha × Nat)) : List (Nat × List Graha) :=
  let rec go (curDeg : Nat) (curGrp : List Graha) (acc : List (Nat × List Graha)) :
      List (Graha × Nat) → List (Nat × List Graha)
    | [] =>
      let acc' := if curGrp.length > 1 then (curDeg, curGrp.reverse) :: acc else acc
      acc'.reverse
    | (g, d) :: rest =>
      if d == curDeg then go curDeg (g :: curGrp) acc rest
      else
        let acc' := if curGrp.length > 1 then (curDeg, curGrp.reverse) :: acc else acc
        go d [g] acc' rest
  match sorted with
  | []            => []
  | (g, d) :: rs  => go d [g] [] rs

private def grahaLabel : Graha → String
  | .sun => "sun" | .moon => "moon" | .mars => "mars" | .mercury => "mercury"
  | .jupiter => "jupiter" | .venus => "venus" | .saturn => "saturn"
  | .rahu => "rahu" | .ketu => "ketu"

private def formatTieGroups (ties : List (Nat × List Graha)) : String :=
  "; ".intercalate (ties.map (fun (d, gs) =>
    s!"{d}\": [{", ".intercalate (gs.map grahaLabel)}]"))

/-- Rank Chara Karakas under an explicit `KarakaScheme` (`chara7` or `chara8`).
    Exact degree-in-sign ties ALWAYS surface `Outcome.conflict` (never silent order bias). -/
def computeCharaKarakas (scheme : KarakaScheme) (chart : ChartSnapshot) :
    Outcome (List (CharaKarakaRole × Graha × Nat)) :=
  match scheme with
  | .sthira =>
    .undefined "Sthira Karakas are fixed natural significators (not degree-ranked); specify chara7 or chara8"
  | .chara7 =>
    let eligible : List Graha := [.sun, .moon, .mars, .mercury, .jupiter, .venus, .saturn]
    let sorted := sortDesc (eligible.map (fun g => (g, charaEffectiveDegArcsec chart g)))
    let ties := findTieGroups sorted
    if !ties.isEmpty then
      let cands := ties.flatMap (fun (_, gs) => gs.map grahaLabel)
      .conflict s!"Exact degree-in-sign tie in chara7 ranking ({formatTieGroups ties}); tie-breaking requires explicit lineage rule" cands
    else
      .value ((charaRoles7.zip sorted).map (fun (role, (g, d)) => (role, g, d)))
  | .chara8 =>
    let eligible : List Graha := [.sun, .moon, .mars, .mercury, .jupiter, .venus, .saturn, .rahu]
    let sorted := sortDesc (eligible.map (fun g => (g, charaEffectiveDegArcsec chart g)))
    let ties := findTieGroups sorted
    if !ties.isEmpty then
      let cands := ties.flatMap (fun (_, gs) => gs.map grahaLabel)
      .conflict s!"Exact degree-in-sign tie in chara8 ranking ({formatTieGroups ties}); tie-breaking requires explicit lineage rule" cands
    else
      .value ((charaRoles8.zip sorted).map (fun (role, (g, d)) => (role, g, d)))

end TheoryOfLight.Rules.Degrees