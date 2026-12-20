---
name: jyotish-rule-audit
description: >-
  Use this skill whenever adding, editing, or reviewing Jyotish/Vedic astrology
  rules, tables (Ashtakavarga, Shadbala, Yogas, Dashas, Vargas, Drishti, Dignities),
  Upanishadic mappings (Gunas, Tattvas, Karma), or SourceCitation records in
  TheoryOfLight. Prevents silent checksum-canceling table errors, wrong BPHS
  chapter/verse citations, and mixing disputed lineages.
---

# Jyotish Rule Audit Procedure

Follow every step before merging any new rule, table, or textual citation.

## 1. Never Trust Sums or Web Summaries Alone
- Verify **every individual entry/cell** against **at least 2 independent primary/classical sources** (e.g., verbatim Sanskrit verses in *Brihat Jataka*, *Phaladeepika*, *BPHS* Santhanam 1984).
- **Why:** Our initial *Ashtakavarga* audit caught **5 copy-paste/typo errors** in Mars and Jupiter whose errors canceled out so row sums stayed `39` / `56` and SAV stayed `337`—yet failed **7 of 12 signs** on B.V. Raman's worked chart.
- Remember: web AI summaries occasionally drop or add digits; cross-check against verbatim Sanskrit or actual reference source code (`PyJHora`, `VedAstro`, `Maitreya9`, `shani8dev/jyotish-engine`).

## 2. Verify Exact Edition, Chapter & Verse
- Check [bphs-santhanam-map.md](./references/bphs-santhanam-map.md) before writing any `SourceCitation`.
- Always specify `text`, `edition` (`santhanam1984` vs `gcSharma` shift by +1 to +2 chapters), `chapter`, `verse`, `sanskritKey`, `school`, `disputed`, and a short `note`.
- Do **not** cite a chapter that covers only a subset of planets (e.g., *BPHS* Ch. 3 vv. 20, 22, 49–50 do **not** cover all 9 planets equally; see the reference map).
- For Upanishads, check whether the verse literally names the concept or only implies it via commentary (e.g., *Maitri* 3.5 & 5.2 explicitly name *sattva/rajas/tamas*; *Śvetāśvatara* 4.5 names only colors).

## 3. Separate Strict Classical Rules from Disputed Extensions
- Never silently bake a later/oral/regional tradition into a strict *BPHS* rule:
  - Gate optional lineage choices behind an explicit `SchoolConfig` field (e.g., `nodeAspects : Bool := false`, `ayanamsa`, `karakaScheme`, `drishtiModel`).
  - Keep strict vs. harmonized functions separate (e.g., `bphsStrictTattva : Graha → Option Tattva` vs. `grahaTattva : Graha → Tattva`).
  - Set `disputed := true` on any `SourceCitation` where recensions disagree (e.g., Rahu/Ketu dignity, Moon-from-Jupiter BAV, Venus-from-Mars BAV).

## 4. Add Compile-Time Bounds & Independent Worked-Chart Tests
- Use compile-time-bounded constructors for classical index tables (e.g., `1 ≤ n ∧ n ≤ 12` in `Ashtakavarga.lean`) so out-of-range typos fail to compile.
- Add **at least one published worked-chart regression test** in `TheoryOfLight/Proofs/VerificationTests.lean` asserting **per-sign / per-planet values** (not just grand totals) using pure kernel `decide`.
- When fixing a rule bug, record which signs/outputs failed under the buggy version so future refactors cannot reintroduce it.
