# Theory of Light (`lightctl`)

> A **Lean 4.37.0** proof-carrying Jyotish (Vedic astrology) rule engine and CLI — integer-exact, cited to primary texts, transparent about conflicting lineages, and backed by kernel-checked theorems with zero `sorry`, zero `native_decide`, and zero custom axioms.

[![CI](https://github.com/mandosavi/TheoryOfLight/actions/workflows/ci.yml/badge.svg)](https://github.com/mandosavi/TheoryOfLight/actions/workflows/ci.yml)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)

---

## What Is This?

**Theory of Light** models classical Jyotish rules and Upanishadic foundations as a **formal, deductive rule engine** written in pure **Lean 4** (zero external dependencies, no Mathlib).

Most astrology software silently mixes incompatible classical recensions, hides disputed rules behind `if/else` precedence, relies on floating-point shortcuts, or sits under copyleft licenses that restrict reuse. This project takes a different approach:

- **Kernel-verified invariants:** 117 audited theorems prove universal conservation laws (`SAV = 337` on *every* valid chart across all 3 classical Ashtakavarga recensions), per-planet bounds (`0..8` / `0..56`), `Vimshottari = 120` years (with universal MD/AD/PD nesting and birth-balance proofs), `D-9 Navamsha` equivalence, deep exaltation/debilitation opposition, `Chara Karaka` conflict transparency, dormancy guarantees, monotonicity, and cross-lineage diff reflexivity.
- **Explicit uncertainty & conflict:** Rules return `Outcome α = value | undefined | conflict` instead of silently picking a winner on ties. Non-algorithmic concepts (*Purushartha* / free will, *Katha Upanishad* 1.3.3–4) are explicit typed `FormalisationBoundary` inputs.
- **Pluggable lineages:** Competing treatises and teachers live as separate, isolated `LineageSpec` packs with exact `{text, edition, chapter, verse}` citations. `lightctl diff` compares them on identical inputs and names the exact rule and verse behind every divergence.
- **Zero-AGPL core:** The compiled `lightctl` binary is 100% pure Lean 4 (no Python, no Swiss Ephemeris, no AGPL dependencies). Astronomical calculation lives outside the Lean trust boundary in an optional MIT/public-domain adapter (Skyfield + NASA JPL DE421).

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

## Built-in Lineage Packs

| ID | Basis | BAV Recension | Timing Rule | Focal House |
|---|---|---|---|---|
| `bphs_strict` | *BPHS* Santhanam (1984) / PVR | `bphs_ch66` | `eitherSlowPlanet` | No |
| `kn_rao` | K.N. Rao Parashari synthesis | `bphs_ch66` | `doubleTransit` | Yes |
| `brihat_jataka` | *Varāhamihira*, *Brihat Jataka* Ch. 9 | `brihat_jataka_ch9` | `eitherSlowPlanet` | No |
| `phaladeepika` | *Mantreśvara*, *Phaladeepika* Ch. 23 | `phaladeepika_ch23` | `eitherSlowPlanet` | No |

Only **4 cells (3 zero-sum swaps)** differ across the entire 56-cell Ashtakavarga matrix between these three classical recensions; every single pack conserves `48/49/39/54/56/52/39 = 337`.

---

## Scope & Honest Limitations

Unimplemented or disputed concepts are disclosed directly inside `DerivationTrace` via `META_*` steps and `disputed: true` citations rather than guessed silently:

- **Gochara / Double Transit:** evaluates transits over the **natal Lagna house and its lord only** (*Chandra Lagna* is not yet checked).
- **K.N. Rao `chara7` Karakas:** `lightctl details` computes exact degree-ranked `chara7` / `chara8` Chara Karakas (surfacing `Outcome.conflict` on ties); Layer 1 `Potential` still evaluates `query.karakas` (`META_UNIMPLEMENTED_KARAKA_SCHEME`).
- **Non-Parashari schools & `rashiDrishti`:** recorded as metadata when supplied without `--lineage` (`META_UNIMPLEMENTED_SCHOOL`, `META_UNIMPLEMENTED_DRISHTI_MODEL`).
- **`pratyantardasha`:** `lightctl dasha` computes exact float-free MD/AD/PD directly in Lean; Layer 3 `eval` currently evaluates *mahadasha* and *antardasha* (`META_UNIMPLEMENTED_PRATYANTARDASHA`).
- **Strength layer:** evaluates *Ashtakavarga* Bindus (integer floor-averaged across deduplicated `primaryHouses`); *Shadbala* is not yet implemented.

---

## Documentation

- **[Quickstart & CLI Reference](docs/QUICKSTART.md)** — installation, build, all `lightctl` commands, examples, optional ephemeris adapter, verification, and git hooks
- **[Contributing Guide](CONTRIBUTING.md)** — how to add a `LineageSpec` pack (Lean) or propose a classically cited rule (no Lean required)

---

## License

Licensed under the [Apache License, Version 2.0](LICENSE). See [NOTICE](NOTICE) for attribution (`theory_of_light (lightctl) contributors`).
The optional external ephemeris adapter uses [Skyfield](https://rhodesmill.org/skyfield/) (MIT) and NASA JPL `de421.bsp` (public domain).
