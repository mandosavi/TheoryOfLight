# Theory of Light (`lightctl`) — Research Platform Roadmap

> Turning a verified Lean 4 Jyotish core into a **first-of-its-kind open research platform** where scholars, practitioners, and contributors can plug in competing classical and modern lineages without silent conflicts or hallucination.
>
> Companions: [PLAN.md](PLAN.md) · [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md) · [FUTURE_IDEAS.md](FUTURE_IDEAS.md)

---

## Completed Foundation (Phases 0–5)
- **Phase 0–1 (Core):** Mathlib-free Lean `4.37.0`, float-free `Arcsec` longitudes (`ChartSnapshot` single source of truth), Upanishadic types (`Guna`, `Tattva`, `KarmaModality`, `PurusharthaInput` boundary), `SourceCitation`, `SchoolConfig`, `Outcome` (`value | undefined | conflict`), `DerivationTrace`.
- **Phase 2 (Verified Rules & Proofs):** Audited *BPHS* Santhanam (1984) + *Brihat Jataka* Ch. 9 + *Phaladeepika* Ch. 23 Ashtakavarga tables (universal `SAV = 337`, `BAV` totals `48/49/39/54/56/52/39`, `0..8`/`0..56` bounds), *Vimshottari* (`120` years), strict vs. modern `nodeAspects`, textbook regression tests (B.V. Raman 12/12 SAV, PVR Chart 6 12/12 Mercury BAV).
- **Phase 3–4 (Engine & CLI):** 4-layer pipeline (`Potential → Strength → Timing → Mechanism`) + explicit `TransitRule` (`eitherSlowPlanet | doubleTransit`) + 37 audited headline theorems (zero `sorry`/`native_decide`) + native `lightctl` binary (`eval`, `sav`, `help`) + worked business-launch examples.
- **Phase 5 (Optional Ephemeris Adapter):** Standalone MIT/public-domain `adapters/ephemeris_to_json.py` (Skyfield + NASA JPL DE421, zero AGPL, zero impact on `lightctl` binary deps) + `tests/differential_check.py`.
- **Quality Guardrails:** `.agents/skills/` (`jyotish-rule-audit`, `lean4-proof-hygiene` + `audit_lean.sh`, `theory-of-light-git`).

---

## Next Flagship Pillars (Open Research Platform)

### 1. Pluggable Lineage Packs (`TheoryOfLight/Lineages/`)
Replace individual school flags with **one shared Lean `LineageSpec` interface** so each classical text, sage, or modern teacher lives in its own isolated, auditable, citable file:
- `ParashariStrictBPHS` — *BPHS* Santhanam (1984): strict Ch. 3/4/26/46/47/66 (no silent node aspects, strict Mars–Saturn *mahābhūtas*).
- `BrihatJataka` — *Varāhamihira* Ch. 9 *Ashtakavarga* variants.
- `Phaladeepika` — *Mantreśvara* Ch. 23 variants (e.g., Moon-from-Jupiter `1,2,4,7,8,10,11`).
- `KNRaoParashari` — *Double Transit*, focal-house timing, **`chara7` Karakas** (K.N. Rao explicitly rejects 8-karaka; *BPHS* Ch. 32 alternate / Sanjay Rath lineage uses `chara8`), *Chara Dasha*.
- `BVRaman` — Raman *Ayanamsa* + Raman Yoga conventions.
- `JaiminiClassic` — *Rāśi Dṛṣṭi*, *Chara Karakas* (7), *Arudha Lagna*, *Chara Dasha*.
- `OdiaSiddhanta` — *Siddhanta Darpana* (Pathani Samanta) metadata & regional *panjika* presets.

**Contributor model:** Scholars don't fight over "whose Jyotish is right" — adding a lineage is **one PR adding one module + exact `{text, edition, chapter, verse}` citations + at least one worked textbook test**, automatically verified by Lean.

### 2. `lightctl diff` — Kernel-Verified Cross-School Diff
```bash
lightctl diff chart.json query.json --lineages bphsStrict,knRao,phaladeepika
```
Outputs an exact agreement/disagreement matrix naming **the exact rule and verse** behind every divergence (e.g., agreeing on `SAV`, diverging on `timing` due to `doubleTransit` vs `eitherSlowPlanet`, or on `Moon BAV` due to `BJ 9.2` vs `PD 23.4`).

### 3. `focalHouse` vs. `supportingHouses` + *Yoga-Bhanga* Defeat Graph
- Split `Query` into **`focalHouse`** (sharp timing trigger — proven in our Age 20/25/30/35/40 marriage test!) and **`supportingHouses`** (for *Potential* & *Strength*).
- Encode classical ***Yogas* & *Bhangas*** (e.g., *Neecha Bhanga*) as an explicit attack/defeat graph (Dung argumentation style), proving no silent overrides and detecting circular cancellations.

### 4. Open Benchmarks, Non-Lean Contribution Path & Citations
- **`benchmarks/`:** Curated public textbook charts (*B.V. Raman*, *PVR*, *K.N. Rao*, *Sanjay Rath*, historical verified charts) verified on every PR in CI.
- **`CONTRIBUTING.md` + Rule Proposal Template:** Lets Jyotish scholars who **do not know Lean** contribute structured YAML/JSON rule proposals (text + edition + chapter + verse + Sanskrit line + worked chart) for maintainers to formalize.
- **`lightctl citations`:** Exports the complete machine-readable citation & `disputed` index as JSON for academic papers, digital humanities, and IKS knowledge graphs.
- **Zero-Hallucination MCP Narrator:** Exposes `lightctl` to LLMs strictly to narrate an already-proved `DerivationTrace` in English, Odia, Hindi, or Sanskrit.

---

## Execution Order

| Priority | Milestone | Deliverable |
|---|---|---|
| **1 (Next)** | **Lineage Architecture & Sharp Timing** | `LineageSpec`, `focalHouse` vs `supportingHouses`, `lightctl diff` |
| **2** | **Open-Source Researcher Readiness** | `CONTRIBUTING.md`, `lightctl citations`, GitHub Actions CI (`audit_lean.sh` + `differential_check.py`) |
| **3** | **Community Benchmarks & Cancellations** | `benchmarks/`, *Yoga-Bhanga* defeat graph, *Shadbala* 6-fold strength, *D-9 Navamsha* |
| **4** | **Distribution & Narration** | Stripped release binary + AUR `lightctl-bin` `PKGBUILD`, optional `lightctl-ephem`, MCP narrator, life-event backtester & *sandhi* uncertainty tester (see [FUTURE_IDEAS.md](FUTURE_IDEAS.md)) |
