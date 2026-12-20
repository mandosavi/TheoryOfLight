import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Philosophy
import TheoryOfLight.Core.Provenance

/-!
# Parashari Baseline Rules (*BPHS*, Santhanam 1984)

Pure, school-isolated Parashari mappings:
- Default `SchoolConfig` (Parashari, *BPHS* Santhanam 1984, Lahiri, Sthira Karakas, Graha Drishti)
- Sign lordships (*Rashi Adhipati*)
- Exaltation (*Uchcha*) & debilitation (*Neecha*) signs
- *Graha Drishti* (special planetary aspects: all 7th, Mars 4/8, Jupiter 5/9, Saturn 3/10)
- *Guna* & *Pancha Tattva* planetary correspondences (*Svetasvatara* / *Maitri* Upanishads)
-/

namespace TheoryOfLight.Rules.Parashari

open TheoryOfLight.Core

/-- Default canonical school configuration for Phase 1–4. -/
def defaultSchoolConfig : SchoolConfig := {
  school       := .parashari
  bphsEdition  := .santhanam1984
  ayanamsa     := .lahiri
  karakaScheme := .sthira
  drishtiModel := .grahaDrishti
  nodeType     := .mean
}

def citationLordship : SourceCitation := {
  text        := .bphs
  edition     := .santhanam1984
  chapter     := 3
  verse       := "1-10"
  sanskritKey := "rashi_adhipati"
  school      := .parashari
}

def citationDignity : SourceCitation := {
  text        := .bphs
  edition     := .santhanam1984
  chapter     := 3
  verse       := "49-54"
  sanskritKey := "uchcha_neecha_moolatrikona"
  school      := .parashari
}

def citationGrahaDrishti : SourceCitation := {
  text        := .bphs
  edition     := .santhanam1984
  chapter     := 26
  verse       := "1-5"
  sanskritKey := "graha_drishti"
  school      := .parashari
  note        := "Chapter offset differs by +1 to +2 in G.C. Sharma edition"
}

def citationGuna : SourceCitation := {
  text        := .svetasvataraUpanishad
  edition     := .traditionalUpanishad
  chapter     := 4
  verse       := "5"
  sanskritKey := "triguna_prakriti"
  school      := .parashari
}

/-- Classical Parashari sign lord (*Rashi Adhipati*). -/
def rashiLord : Rashi → Graha
  | .aries       => .mars
  | .taurus      => .venus
  | .gemini      => .mercury
  | .cancer      => .moon
  | .leo         => .sun
  | .virgo       => .mercury
  | .libra       => .venus
  | .scorpio     => .mars
  | .sagittarius => .jupiter
  | .capricorn   => .saturn
  | .aquarius    => .saturn
  | .pisces      => .jupiter

/-- Classical exaltation sign (*Uchcha Rashi*). -/
def exaltationSign : Graha → Rashi
  | .sun     => .aries
  | .moon    => .taurus
  | .mars    => .capricorn
  | .mercury => .virgo
  | .jupiter => .cancer
  | .venus   => .pisces
  | .saturn  => .libra
  | .rahu    => .taurus
  | .ketu    => .scorpio

/-- Classical debilitation sign (*Neecha Rashi*), always 7th from exaltation. -/
def debilitationSign : Graha → Rashi
  | .sun     => .libra
  | .moon    => .scorpio
  | .mars    => .cancer
  | .mercury => .pisces
  | .jupiter => .capricorn
  | .venus   => .virgo
  | .saturn  => .aries
  | .rahu    => .scorpio
  | .ketu    => .taurus

/-- 0-based house offsets receiving full *Graha Drishti* from each planet. -/
def grahaDrishtiOffsets : Graha → List Bhava
  | .mars    => [⟨3, by decide⟩, ⟨6, by decide⟩, ⟨7, by decide⟩]  -- 4th, 7th, 8th
  | .jupiter => [⟨4, by decide⟩, ⟨6, by decide⟩, ⟨8, by decide⟩]  -- 5th, 7th, 9th
  | .saturn  => [⟨2, by decide⟩, ⟨6, by decide⟩, ⟨9, by decide⟩]  -- 3rd, 7th, 10th
  | .rahu    => [⟨4, by decide⟩, ⟨6, by decide⟩, ⟨8, by decide⟩]  -- 5th, 7th, 9th (disputed in some lineages)
  | .ketu    => [⟨4, by decide⟩, ⟨6, by decide⟩, ⟨8, by decide⟩]  -- 5th, 7th, 9th (disputed in some lineages)
  | _        => [⟨6, by decide⟩]                                   -- 7th house

/-- Returns `true` if `planet` placed at `fromSign` casts full *Graha Drishti* on `targetSign`. -/
def castsGrahaDrishti (planet : Graha) (fromSign targetSign : Rashi) : Bool :=
  let offset := houseOffset fromSign targetSign
  (grahaDrishtiOffsets planet).any (· == offset)

/-- Planetary *Guna* mapping per PLAN.md & Upanishadic synthesis. -/
def grahaGuna : Graha → Guna
  | .sun     => .sattva
  | .moon    => .sattva
  | .jupiter => .sattva
  | .venus   => .rajas
  | .mercury => .rajas
  | .mars    => .tamas
  | .saturn  => .tamas
  | .rahu    => .tamas
  | .ketu    => .tamas

/-- Classical Jyotish *Pancha Tattva* correspondence for the 7 classical planets (+ nodes by affinity). -/
def grahaTattva : Graha → Tattva
  | .sun     => .agni
  | .mars    => .agni
  | .moon    => .jala
  | .venus   => .jala
  | .mercury => .prithvi
  | .jupiter => .akasha
  | .saturn  => .vayu
  | .rahu    => .vayu
  | .ketu    => .agni

end TheoryOfLight.Rules.Parashari
