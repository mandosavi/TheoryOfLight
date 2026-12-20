import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Philosophy
import TheoryOfLight.Core.Provenance

/-!
# Parashari Baseline Rules (*BPHS*, Santhanam 1984)

Pure, school-isolated Parashari mappings with audited chapter/verse citations:
- Sign lordships (*Rashi Adhipati*): **BPHS Ch. 4**
- 7-planet exaltation/debilitation: **BPHS Ch. 3 vv. 49–50**
- Rahu/Ketu exaltation/debilitation: **BPHS Ch. 47 v. 35** (Taurus/Scorpio; Gemini/Sagittarius are *mūlatrikoṇa* in BPHS)
- *Graha Drishti*: **BPHS Ch. 26 vv. 1–5** (strict: Mars 4/7/8, Jupiter 5/7/9, Saturn 3/7/10, all others 7th; Rahu/Ketu 5/7/9 gated behind `config.nodeAspects`)
- *Gunas*: **BPHS Ch. 3 v. 22** (7 visible planets) + *Maitri Upanishad* 3.5 / 5.2 (*Śvetāśvatara* 4.5 names colors only)
- *Pancha Tattvas*: **BPHS Ch. 3 v. 20** assigns *mahābhūtas* strictly to Mars–Saturn; harmonized 9-planet mapping is kept separate with explicit provenance.
-/

namespace TheoryOfLight.Rules.Parashari

open TheoryOfLight.Core

/-- Default canonical school configuration (strict BPHS Ch. 26 node aspect policy). -/
def defaultSchoolConfig : SchoolConfig := {
  school       := .parashari
  bphsEdition  := .santhanam1984
  ayanamsa     := .lahiri
  karakaScheme := .sthira
  drishtiModel := .grahaDrishti
  nodeType     := .mean
  nodeAspects  := false
}

def citationLordship : SourceCitation := {
  text        := .bphs
  edition     := .santhanam1984
  chapter     := 4
  verse       := "1-32"
  sanskritKey := "rashi_adhipati"
  school      := .parashari
  note        := "Zodiacal Rashis Described (not Ch. 3)"
}

def citationDignitySapta : SourceCitation := {
  text        := .bphs
  edition     := .santhanam1984
  chapter     := 3
  verse       := "49-50"
  sanskritKey := "suryadinam_uchcha_neecha"
  school      := .parashari
  note        := "Covers the 7 visible planets only; debilitation is 7th from exaltation"
}

def citationDignityNodes : SourceCitation := {
  text        := .bphs
  edition     := .santhanam1984
  chapter     := 47
  verse       := "35"
  sanskritKey := "rahustu_vrishabham_ketorvrishchikam"
  school      := .parashari
  disputed    := true
  note        := "BPHS gives Rahu=Taurus, Ketu=Scorpio exaltation (Gemini/Sagittarius as mulatrikona); some later texts treat Gemini/Sagittarius as exaltation"
}

def citationGrahaDrishti : SourceCitation := {
  text        := .bphs
  edition     := .santhanam1984
  chapter     := 26
  verse       := "1-5"
  sanskritKey := "graha_drishti"
  school      := .parashari
  note        := "Core text assigns special full aspects only to Mars (4/8), Jupiter (5/9), Saturn (3/10); Rahu/Ketu 5/7/9 is a later/disputed tradition"
}

def citationGuna : SourceCitation := {
  text        := .bphs
  edition     := .santhanam1984
  chapter     := 3
  verse       := "22"
  sanskritKey := "jivasuryendavah_sattvam"
  school      := .parashari
  note        := "Explicitly lists 7 visible planets; Rahu/Ketu as Tamas extends Ch. 3 v. 11 & Ch. 34 v. 16 (tamograhau)"
}

def citationGunaUpanishad : SourceCitation := {
  text        := .maitriUpanishad
  edition     := .traditionalUpanishad
  chapter     := 5
  verse       := "2"
  sanskritKey := "tamas_rajas_sattva"
  school      := .parashari
  note        := "Maitri 3.5 & 5.2 explicitly name Sattva/Rajas/Tamas; Svetasvatara 4.5 names Prakriti colors (white/red/black) only"
}

def citationTattvaStrict : SourceCitation := {
  text        := .bphs
  edition     := .santhanam1984
  chapter     := 3
  verse       := "20"
  sanskritKey := "agnibhuminabhastoyavayavah"
  school      := .parashari
  note        := "Assigns Pancha Mahabhutas strictly to Mars–Saturn (bhaumadinam); Sun/Moon receive doshas in vv. 23–24, Rahu/Ketu Vata in v. 30"
}

/-- Classical Parashari sign lord (*Rashi Adhipati*, BPHS Ch. 4). -/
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

/-- Classical exaltation sign (*Uchcha Rashi*): Ch. 3 vv. 49–50 (7 planets), Ch. 47 v. 35 (nodes). -/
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

/-- 0-based house offsets receiving full *Graha Drishti* under strict BPHS Ch. 26
    or modern Parashari (`nodeAspects := true` enables disputed Rahu/Ketu 5/7/9). -/
def grahaDrishtiOffsets (nodeAspects : Bool := false) : Graha → List Bhava
  | .mars    => [⟨3, by decide⟩, ⟨6, by decide⟩, ⟨7, by decide⟩]  -- 4th, 7th, 8th
  | .jupiter => [⟨4, by decide⟩, ⟨6, by decide⟩, ⟨8, by decide⟩]  -- 5th, 7th, 9th
  | .saturn  => [⟨2, by decide⟩, ⟨6, by decide⟩, ⟨9, by decide⟩]  -- 3rd, 7th, 10th
  | .rahu    => if nodeAspects
                then [⟨4, by decide⟩, ⟨6, by decide⟩, ⟨8, by decide⟩]
                else []
  | .ketu    => if nodeAspects
                then [⟨4, by decide⟩, ⟨6, by decide⟩, ⟨8, by decide⟩]
                else []
  | _        => [⟨6, by decide⟩]                                   -- 7th house

/-- Returns `true` if `planet` at `fromSign` casts full *Graha Drishti* on `targetSign`. -/
def castsGrahaDrishti (planet : Graha) (fromSign targetSign : Rashi)
    (nodeAspects : Bool := false) : Bool :=
  let offset := houseOffset fromSign targetSign
  (grahaDrishtiOffsets nodeAspects planet).any (· == offset)

/-- Planetary *Guna* mapping (BPHS Ch. 3 v. 22 for 7 planets; Tamas extension for nodes). -/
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

/-- Strict *Pancha Mahābhūta* assignment literally stated in BPHS Ch. 3 v. 20 (Mars–Saturn only). -/
def bphsStrictTattva : Graha → Option Tattva
  | .mars    => some .agni
  | .mercury => some .prithvi
  | .jupiter => some .akasha
  | .venus   => some .jala
  | .saturn  => some .vayu
  | _        => none

/-- Harmonized 9-planet *Pancha Tattva* correspondence (used by mechanism layer; notes
    that Sun/Moon/Rahu/Ketu are Ayurvedic/secondary extensions beyond Ch. 3 v. 20). -/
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
