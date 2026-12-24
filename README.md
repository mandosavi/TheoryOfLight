# Theory of Light (`lightctl`)

> A Mathlib-free **Lean 4.37.0** proof-carrying Jyotish (Vedic astrology) rule engine and CLI — every computation is integer-exact, cited to primary texts, transparent about conflicting lineages, and backed by kernel-checked theorems with zero `sorry`, zero `native_decide`, and zero custom axioms.

[![CI](https://github.com/mandosavi/TheoryOfLight/actions/workflows/ci.yml/badge.svg)](https://github.com/mandosavi/TheoryOfLight/actions/workflows/ci.yml)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)

---

## Why This Exists

Most astrology software silently mixes incompatible classical recensions, hides disputed rules behind `if/else` precedence, relies on floating-point shortcuts, or sits under copyleft licenses that restrict reuse. **Theory of Light** takes the opposite approach:

- **Kernel-verified invariants:** 75 audited theorems in pure Lean 4 core (no Mathlib), proving universal conservation laws (`SAV = 337` across *every* valid chart for all 3 classical Ashtakavarga recensions), per-planet bounds (`0..8` / `0..56`), `Vimshottari = 120` years, dormancy guarantees, monotonicity, conflict transparency, and diff reflexivity.
- **Explicit uncertainty & conflict:** Rules return `Outcome α = value | undefined | conflict` instead of silently picking a winner on ties. Non-algorithmic concepts (*Purushartha* / free will, *Katha Upanishad* 1.3.3–4) are typed `FormalisationBoundary` inputs.
- **Pluggable lineages:** Competing treatises and teachers live as separate, isolated `LineageSpec` packs (`bphs_strict`, `kn_rao`, `brihat_jataka`, `phaladeepika`) with exact `{text, edition, chapter, verse}` citations and `lightctl diff` to expose *where* and *why* they disagree.
- **Zero-AGPL core:** The compiled `lightctl` binary is 100% pure Lean 4 (no Python, no Swiss Ephemeris, no AGPL dependencies). Astronomical calculation is strictly decoupled into an optional MIT/public-domain adapter (`adapters/ephemeris_to_json.py`, Skyfield + NASA JPL DE421).

---

## Architecture

```text
  Birth date / time / place
            │
            ▼  (optional, outside Lean trust boundary)
  adapters/ephemeris_to_json.py   [Skyfield MIT + JPL DE421]
            │
            ▼  exact Arcsec JSON (no floats inside Lean)
  ┌─────────────────────────────────────────────────────────┐
  │                 lightctl (Lean 4.37.0)                  │
  │                                                         │
  │  Layer 1: Potential  (Bhava, lordship, Karaka, Drishti) │
  │  Layer 2: Strength   (Ashtakavarga BAV/SAV recensions)  │
  │  Layer 3: Timing     (Vimshottari + Gochara / 2-Transit)│
  │  Layer 4: Mechanism  (Guna & Pancha Tattva + citations) │
  │  Boundary: PurusharthaInput (Katha Upanishad 1.3.3–4)   │
  │                                                         │
  │  Outputs: Outcome + DerivationTrace + SourceCitations   │
  └─────────────────────────────────────────────────────────┘
```

---

## Quickstart

### Prerequisites
- [elan](https://github.com/leanprover/elan) (automatically selects `leanprover/lean4:v4.37.0` from `lean-toolchain`)
- On Arch Linux / Omarchy: `omarchy pkg aur add elan-lean-bin` (or install `elan` via your package manager)
- Python 3 (optional, only for running test scripts and the Skyfield ephemeris adapter)

### Build & Run

```bash
git clone https://github.com/mandosavi/TheoryOfLight.git
cd TheoryOfLight
lake build
```

The compiled CLI lives at `.lake/build/bin/lightctl`.

### Commands

| Command | Purpose |
|---|---|
| `lightctl lineages` | List all registered lineage packs, defaults, and documented divergences |
| `lightctl citations` | Export the deduplicated `SourceCitation` & `disputed` index as JSON |
| `lightctl sav <chart.json> [--lineage <id>]` | Compute verified BAV and SAV tables (always totals `337`) |
| `lightctl eval <chart.json> <query_bundle.json> [--lineage <id>]` | Run the 4-layer engine with full `DerivationTrace` |
| `lightctl diff <chart.json> <query_bundle.json> [--lineages a,b,...]` | Compare identical inputs across multiple lineages and report exact divergences |
| `lightctl help` | Show CLI usage and registered lineage IDs |

Flags accept `--flag val` or `--flag=val` before or after positional arguments. When `--lineage` is omitted on `eval`/`sav`, the default `brihat_jataka_ch9` BAV table is used.

### Try the Built-in Examples

```bash
# List verified lineage packs
.lake/build/bin/lightctl lineages

# Export the complete citation & disputed-verse registry
.lake/build/bin/lightctl citations

# B.V. Raman's textbook chart: SAV under Brihat Jataka vs. BPHS
.lake/build/bin/lightctl sav examples/chart_bv_raman.json --lineage brihat_jataka
.lake/build/bin/lightctl sav examples/chart_bv_raman.json --lineage bphs_strict

# Compare all 4 lineages on the same focal-house business query
.lake/build/bin/lightctl diff examples/chart_bv_raman.json examples/query_business_focal.json
```

### Optional Ephemeris Adapter (Skyfield + NASA JPL DE421)

```bash
python3 -m venv .venv
.venv/bin/pip install skyfield
.venv/bin/python adapters/ephemeris_to_json.py --help
```

*(Note: `de421.bsp` is downloaded locally and gitignored.)*

---

## Built-in Lineage Packs

| ID | Basis | BAV Recension | Timing Rule | Focal House |
|---|---|---|---|---|
| `bphs_strict` | *BPHS* Santhanam (1984) / PVR | `bphs_ch66` | `eitherSlowPlanet` | No |
| `kn_rao` | K.N. Rao Parashari synthesis | `bphs_ch66` | `doubleTransit` | Yes |
| `brihat_jataka` | *Varāhamihira*, *Brihat Jataka* Ch. 9 | `brihat_jataka_ch9` | `eitherSlowPlanet` | No |
| `phaladeepika` | *Mantreśvara*, *Phaladeepika* Ch. 23 | `phaladeepika_ch23` | `eitherSlowPlanet` | No |

Only **4 cells (3 zero-sum swaps)** differ across the entire 56-cell Ashtakavarga matrix across these three classical recensions; every single pack conserves `48/49/39/54/56/52/39 = 337`.

---

## Scope & Honest Limitations

This project discloses unimplemented or disputed concepts directly inside `DerivationTrace` via `META_*` steps and `disputed: true` citations rather than guessing silently:

- **Gochara / Double Transit:** currently evaluates transit over the **natal Lagna house and its lord only** (*Chandra Lagna* is not yet checked).
- **K.N. Rao `chara7` Karakas:** recorded as lineage metadata (`META_UNIMPLEMENTED_KARAKA_SCHEME`); degree-ranked Chara Karakas are not yet computed (`query.karakas` is used).
- **Non-Parashari schools (`jaimini`, etc.) & `rashiDrishti`:** recorded as metadata when supplied without `--lineage` (`META_UNIMPLEMENTED_SCHOOL`, `META_UNIMPLEMENTED_DRISHTI_MODEL`).
- **`pratyantardasha`:** recorded as metadata (`META_UNIMPLEMENTED_PRATYANTARDASHA`); Layer 3 evaluates *mahadasha* and *antardasha*.
- **Strength layer:** evaluates *Ashtakavarga* Bindus (integer floor-averaged across deduplicated `primaryHouses`); *Shadbala* is not yet implemented.

---

## Verification & Local Hooks

```bash
# 1. Enable repository git hooks (one-time per clone)
git config core.hooksPath .githooks

# 2. Full Lean build + comment-stripped forbidden-keyword scan + 75 #print axioms checks
.agents/skills/lean4-proof-hygiene/scripts/audit_lean.sh

# 3. End-to-end CLI & edge-case test suite + ephemeris differential checks
.venv/bin/python tests/differential_check.py
.venv/bin/python tests/test_p1_edge_cases.py
```

---

## Contributing

Contributions from both **Lean 4 engineers** and **Jyotish scholars (no Lean required)** are warmly welcome! See [CONTRIBUTING.md](CONTRIBUTING.md) for how to add a new lineage pack or propose a classically cited rule.

## License

Licensed under the [Apache License, Version 2.0](LICENSE). See [NOTICE](NOTICE) for attribution (`theory_of_light (lightctl) contributors`).
The optional external ephemeris adapter uses [Skyfield](https://rhodesmill.org/skyfield/) (MIT) and NASA JPL `de421.bsp` (public domain).
