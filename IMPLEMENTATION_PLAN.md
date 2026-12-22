# Theory of Light — Implementation Plan & Prior-Art Landscape

> Builds on [PLAN.md](PLAN.md). Synthesizes three parallel research surveys covering open-source Jyotish software, formal-methods / proof-carrying rule systems, and IKS/classical-text corpora.

---

## 1. Landscape & Prior-Art Findings

### Key Validation: Clear White Space
No public repository was found that combines **Jyotish / Vedic astrology** with **Lean 4, Coq, Isabelle, Agda, Prolog, or Datalog** for formal rule verification, nor any machine-checked formalization of *BPHS*, *Surya Siddhanta*, or *Panchang* rules.

### Related Work to Learn From (and Reuse as References)

| Sector | Notable Projects / Papers | What We Borrow / Avoid |
|---|---|---|
| **Jyotish Engines** | `northtara/jyotishganit` (MIT, Skyfield/JPL), `VedAstro` (MIT, C#/.NET), `PyJHora` (AGPL-3.0, Python/swisseph), `arthiqlabs/vedaksha` (BUSL-1.1, Rust/MCP), `velteyn/OpenJyotish` (GPL-3.0) | **Borrow:** Clean separation of ephemeris math from rule evaluation. **Avoid:** AGPL copyleft taint (`pyswisseph` / `PyJHora`) inside the core repo; keep the Lean core pure and optional Python ephemeris adapter MIT/JPL-based. |
| **Rule Catalogs** | `shani8dev/jyotish-engine` (explicit BPHS/Phaladeepika verse citations, e.g., BPHS 3.51–54), `martin-pe/maitreya8` (externalized Yoga XML/JSON), `VedAstro` (200+ MIT prediction rules), `AmareshHebbar/jyotish-llm-sft` (YAML Parashari rules) | **Borrow:** Use as **reference catalogs for rule extraction and test-parity checks**, never copy unverified imperative logic blindly. |
| **Proof-Carrying Rule Systems** | **AWS Cedar** (`cedar-policy/cedar-spec`, Lean 4), **Catala** (`CatalaLang/catala`), **`law-lean-core` & `polish-law-lean`** (Mathlib-free Lean 4), **L4 / Blawx** (s(CASP)) | **Borrow:** (1) Compact **Mathlib-free** Lean 4 kernel + Differential Testing (Cedar); (2) Explicit `Value \| Undefined \| Conflict` default outcomes for overlapping/*bhanga* rules (Catala); (3) Explicit `FormalisationBoundary` for non-algorithmic/contemplative inputs rather than fake `axiom` or `sorry` (`polish-law-lean`). |
| **Provenance & Indian Logic** | `ambuda-org/vidyut` (*prakriyā* step traces), `PierreSenellart/provenance-lean` (provenance semirings), Panday & Ghosh *Cubical Type Theoretic Navya-Nyāya* (`arXiv:2605.12548`), `LogiKEy` (Isabelle/HOL) | **Borrow:** Dual output returning both result **and** inspectable derivation trace (*prakriyā*) with provenance; stratified types/dependent records rather than flattening philosophical distinctions into untyped `Bool`/`Prop`. |
| **Classical Text Corpora** | **Upanishads:** `GRETIL`, `vedicscriptures/vedicscriptures.github.io`, `manivaradarajan/grantha-explorer`, `WisdomLib`. **Jyotish:** `WisdomLib` (*Phaladeepika*, *Jataka Parijata*), `Archive.org` scans (*BPHS* Santhanam vs. G.C. Sharma). | **Watch out:** No standard machine-readable XML critical edition exists for *phalita* Jyotish. *BPHS* Santhanam (97 ch.) and G.C. Sharma are offset by +1 to +2 chapters and contain disputed/interpolated passages. Key every rule by **edition + chapter + verse + Sanskrit key**, not bare chapter number. |

### Pitfalls Caught Early
1. **Ayanamsha drift:** Lahiri, True Citra, KP, B.V. Raman (`~1.5°` offset), Fagan-Bradley, and Pushya Paksha can shift Lagna, Nakshatra, Dasha balance, and even Rashi. Always store `ayanamsa` + ephemeris source + node type (mean vs. true) explicitly on every chart snapshot.
2. **Parashari vs. Jaimini conflation:** Fixed (*Sthira*) vs. variable (*Chara* 7/8) Karakas and *Graha Dṛṣṭi* vs. *Rāśi Dṛṣṭi* must live in **separate school-parameterized namespaces**.
3. **IEEE-754 floating-point fragility:** Keep continuous astronomy outside Lean; feed discrete integer arcseconds/rationals into Lean so boundary checks (`sandhi`, sign ingress, vargas, dashas) are exact and decidable.
4. **Silent conflict resolution:** Classical rules cancel or contradict each other (*Yoga Bhanga*, *Neecha Bhanga*, competing *Gunas*). Return explicit `Conflict` or ranked defeaters instead of order-dependent `if/else` chains.

---

## 2. Target Architecture

A **Mathlib-free Lean 4** deductive core paired with an optional, decoupled ephemeris adapter and JSON CLI:

```text
[Optional Python Adapter: MIT/JPL (jyotishganit / Skyfield)]
          │  emits exact, self-describing JSON (ChartSnapshot)
          ▼
┌────────────────────────────────────────────────────────────────┐
│                  theory_of_light (Lean 4 Core)                 │
│                                                                │
│  Core/       Discrete types (Graha, Rashi, Bhava, Nakshatra,   │
│              Guna, Tattva, KarmaModality), SchoolConfig,       │
│              SourceCitation, Outcome (Value/Undefined/Conflict)│
│              & PurusharthaInput (FormalisationBoundary)        │
│                                                                │
│  Rules/      Text-anchored, school-parameterized modules:      │
│              • Dignity, Lordships, Sambandha, Graha/Rashi Drishti
│              • Ashtakavarga tables (BAV/SAV, 0–8 Bindus)       │
│              • Vimshottari Dasha (120-yr cycle & sequence)     │
│              • Guna & Pancha Tattva mappings + Shadbala tiers  │
│              • Yoga / Bhanga cancellation rules (default logic)│
│                                                                │
│  Engine/     4-Layer Pipeline:                                 │
│              1. Potential (Bhava + Bhavesha + Karaka)          │
│              2. Strength  (Ashtakavarga + Shadbala)            │
│              3. Timing    (Vimshottari Dasha + Gochara)        │
│              4. Mechanism (Guna + Tattva pathway synthesis)    │
│              → outputs (Outcome Tier × DerivationTrace)        │
│                                                                │
│  Proofs/     Zero-sorry theorems over the discrete model       │
│  IO/         Lean.Data.Json parsing/serialization + CLI        │
│  Examples/   Business query (PLAN.md) + historical test charts │
└────────────────────────────────────────────────────────────────┘
          │  emits verified Outcome + DerivationTrace JSON
          ▼
[Optional Consumers: terminal report / flowchart UI / LLM narrator]
```

### Repository Layout
```text
theory_of_light/
├── PLAN.md                      # Original ideation capture
├── IMPLEMENTATION_PLAN.md       # This blueprint
├── lakefile.toml                # Lean 4 package config (Mathlib-free)
├── lean-toolchain               # Pinned Lean 4 release
├── TheoryOfLight.lean           # Root module export
├── TheoryOfLight/
│   ├── Core/
│   │   ├── Basic.lean           # Graha, Rashi, Bhava, Nakshatra, Pada, Angle
│   │   ├── Philosophy.lean      # Guna, Tattva, KarmaType, KarmaModality, PurusharthaInput
│   │   ├── Provenance.lean      # TextId, Edition, SourceCitation, SchoolConfig
│   │   ├── Outcome.lean         # Outcome α (value | undefined | conflict), DerivationTrace
│   │   └── Chart.lean           # ChartSnapshot, DashaState, TransitSnapshot, Query
│   ├── Rules/
│   │   ├── Parashari.lean       # Lordships, dignities, Graha Drishti, Sthira Karakas
│   │   ├── Ashtakavarga.lean    # Exact BAV contribution tables & SAV computation
│   │   ├── Vimshottari.lean     # 9-planet 120-year sequence & period lookup
│   │   ├── Mechanisms.lean      # Guna & Pancha Tattva mappings + mixed resolution
│   │   └── Yogas.lean           # Seed queries & Yoga/Bhanga default-logic rules
│   ├── Engine/
│   │   ├── Potential.lean       # Layer 1 evaluator + trace
│   │   ├── Strength.lean        # Layer 2 evaluator + trace
│   │   ├── Timing.lean          # Layer 3 evaluator + trace
│   │   ├── Mechanism.lean       # Layer 4 evaluator + trace
│   │   └── Pipeline.lean        # Full 4-layer synthesis + Purushartha modifier
│   ├── Proofs/
│   │   ├── AshtakavargaProofs.lean  # Per-planet BAV sums & total SAV = 337
│   │   ├── TimingProofs.lean        # Vimshottari sum = 120 & totality
│   │   ├── EngineProofs.lean        # Gating, dormancy, monotonicity, trace soundness
│   │   └── SchoolProofs.lean        # School isolation & conflict transparency
│   ├── IO/
│   │   ├── JsonCodec.lean       # ChartSnapshot & DerivationTrace JSON codecs
│   │   └── Main.lean            # `lightctl` CLI executable
│   └── Examples/
│       ├── BusinessQuery.lean   # PLAN.md worked example proved via `decide`
│       └── Fixtures/            # Sample ChartSnapshot JSON files
├── adapters/
│   └── ephemeris_to_json.py     # Optional MIT/JPL (jyotishganit) adapter
└── tests/
    └── differential_check.py    # Parity & trace-audit harness
```

### Core Formal Properties (First-Class Theorems)
1. **Classical Table Conservation Proofs**
   - `bav_sum_exact`: Each planet's *Bhinnashtakavarga* table yields its exact classical Bindu total (Sun `48`, Moon `49`, Mars `39`, Mercury `54`, Jupiter `56`, Venus `52`, Saturn `39`).
   - `sav_total_eq_337`: *Sarvashtakavarga* Bindus across all 12 houses always sum to **337** for every valid chart.
   - `vimshottari_sum_120`: The 9 planetary Mahadasha durations sum to exactly **120** years.
2. **Engine Soundness & Safety Proofs**
   - `dormancy_without_timing`: If Layer 3 (`Timing`) is inactive, the pipeline **never** emits an active manifestation—always `dormant`.
   - `no_manifestation_without_potential`: If Layer 1 (`Potential`) is absent, the outcome cannot reach `Dridha`.
   - `alignment_monotonicity`: Increasing alignment count or Bindu strength tier never lowers the outcome tier (absent new defeating `bhanga` rules).
   - `mechanism_completeness`: Every active outcome emits at least one non-empty, source-cited `Guna`/`Tattva` mechanism path.
   - `trace_soundness`: Every `DerivationTrace` returned by the executable evaluator satisfies the declarative `Prop` derivation judgment (`ValidTrace`).
   - `conflict_transparency`: When two undefeated rules yield incompatible conclusions, the engine returns `Outcome.conflict`, never silently favoring declaration order.
   - `purushartha_boundary`: *Kriyamana / Purushartha* inputs explicitly transform only *Adridha* / *Dridha-Adridha* tiers (configurable by philosophical stance), never masquerading as hidden axioms.
3. **Zero-`sorry` / Minimal-Axiom Audit**
   - CI checks `lake build`, `#print axioms` on main theorems (only standard Lean axioms `propext`/`Quot.sound`/`Classical.choice`, or even fewer), and verifies zero `sorry`.

---

## 3. Phased Implementation Roadmap

### Phase 0 — Environment & Repo Bootstrap
- Install `elan` and pin a stable **Lean 4** release in `lean-toolchain`.
- Initialize `lakefile.toml` (Mathlib-free for fast builds), `git init`, `LICENSE` (recommend **MIT** or **Apache-2.0**), and directory skeleton.
- **Exit criterion:** `lake build` succeeds cleanly and prints an empty root module with zero warnings.

### Phase 1 — Core Ontology & Exact Discrete Math
- Implement `Core/Basic.lean`, `Core/Philosophy.lean`, `Core/Provenance.lean`, `Core/Outcome.lean`, `Core/Chart.lean`.
- Use exact integer arcseconds (`0 .. 1295999`) for sidereal longitudes with proven wraparound laws (`addArcsec_lt`, `rashi_of_arcsec_lt_12`, `nakshatra_of_arcsec_lt_27`).
- Define `SourceCitation` keying rules by `(text, edition, chapter, verse, sanskritKey, school, disputed)`.
- **Exit criterion:** Clean compilation + basic modular arithmetic & round-trip lemmas proved.

### Phase 2 — Verified Classical Tables (High-Value Early Milestone)
- Encode `Rules/Parashari.lean` (sign lordships, dignities, *Graha Drishti*, *Sthira Karakas*), `Rules/Ashtakavarga.lean` (complete 7-planet BAV tables per *BPHS* Santhanam edition, noting edition/chapter citations), and `Rules/Vimshottari.lean` (9-planet sequence & 120-yr cycle).
- Cross-check every table entry against `shani8dev/jyotish-engine` and `VedAstro` / *BPHS* Santhanam.
- Prove `bav_sum_exact`, `sav_total_eq_337`, and `vimshottari_sum_120`.
- **Exit criterion:** Zero-`sorry` proofs of `337` and `120` verified by the Lean kernel!

### Phase 3 — 4-Layer Engine & Proof-Carrying Traces
- Encode `Rules/Mechanisms.lean` (`Guna` + `Pancha Tattva` matrix from *Svetasvatara*/*Maitri* Upanishads and classical Jyotish correspondences).
- Implement `Engine/Potential.lean`, `Strength.lean`, `Timing.lean`, `Mechanism.lean`, and `Pipeline.lean` with *Catala*-style `Outcome` (`value | undefined | conflict`) and *vidyut*-style `DerivationTrace`.
- Include `PurusharthaInput` as an explicit `FormalisationBoundary` parameter controlling the *Charioteer* adjustment.
- Prove `dormancy_without_timing`, `no_manifestation_without_potential`, `alignment_monotonicity`, `mechanism_completeness`, and `trace_soundness`.
- **Exit criterion:** All core meta-theorems compile with zero `sorry` and clean `#print axioms`.

### Phase 4 — JSON Codecs, CLI & Worked Examples
- Add `IO/JsonCodec.lean` (using Lean 4's built-in `Lean.Data.Json`) and `IO/Main.lean` (`lake exe lightctl eval <chart.json> <query.json>`).
- Formalize the worked *"Will I start a successful business?"* example from `PLAN.md` (`Examples/BusinessQuery.lean`) with theorems proved via `decide` / `rfl`.
- Add 3 test fixtures (e.g., matching Mercury/Rajas, Saturn/Tamas, Jupiter/Sattva pathways + 1 dormant-timing case + 1 conflict/cancellation case).
- **Exit criterion:** CLI evaluates fixture JSON files and outputs structured `{ outcome, tier, mechanism, trace }`.

### Phase 5 — Optional Ephemeris Adapter & Differential Testing
- Build `adapters/ephemeris_to_json.py` (standalone, outside Lean core) using **MIT-licensed `jyotishganit` / Skyfield** (or simple manual JSON input when offline).
- Build `tests/differential_check.py` to verify:
  - Lean `Ashtakavarga` totals match reference outputs on sample charts.
  - Lean `Vimshottari` sequence matches reference dates within discrete tolerance.
  - Every citation in emitted `DerivationTrace` JSON is non-empty and properly typed.
- **Exit criterion:** Automated differential checks pass across a curated chart suite.

### Phase 6 — Post-MVP Expansions
- Full **6-fold *Shadbala*** components (exact scaled integers).
- **Yoga & *Bhanga* library** (e.g., *Raja/Dhana/Viparita/Neecha Bhanga*), modeled with explicit attack/defeat provenance.
- **Jaimini namespace** (*Chara Karakas* 7 vs. 8 toggle, *Rashi Drishti*, *Arudha Lagna*, *Chara Dasha*) + school-divergence theorems.
- **Divisional charts (*Vargas*)** starting with *D-9 Navamsha* and *D-10 Dashamsha*.
- **Personal consistency harness** (testing historical life events against the 3-fold `House + Dasha + Transit` rule).
- **Optional UI / LLM narrator** that strictly renders an already-verified `DerivationTrace` JSON (zero ungrounded rule hallucination).

---

## 4. Decisions Needed Before Starting Phase 0

1. **Canonical primary text edition for Phase 2:** Default to **Parashari / *BPHS* (R. Santhanam 1984, 97-ch. edition)** with **Lahiri** ayanamsa (and explicit `SchoolConfig` so Raman/KP/Jaimini can be added later)?
2. **Scope of the first MVP milestone:** Target **Phases 0–4** (Mathlib-free Lean 4 core + `337`/`120` proofs + 4-layer engine + CLI + business-query example) before adding the Python ephemeris adapter (Phase 5)?
3. **Mixed-Guna & *Purushartha* rule policy:** Start with a simple deterministic default (dominant planet = Dasha lord + Karaka tie-breaker; *Purushartha* shifts *Adridha* only, leaves *Dridha* fixed; ties emit `Conflict`)?
4. **Repository license:** Use **MIT** or **Apache-2.0** (matching `jyotishganit` / `VedAstro` and staying free of Swiss Ephemeris AGPL constraints)?
5. **Toolchain setup:** Install `elan` / Lean 4 locally in Phase 0 when you give the go-ahead?
