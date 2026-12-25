# Quickstart & CLI Reference (`lightctl`)

Back to [README](../README.md).

---

## Prerequisites

- [elan](https://github.com/leanprover/elan) (automatically selects `leanprover/lean4:v4.37.0` from `lean-toolchain`)
  - Arch Linux (AUR): `yay -S elan-lean-bin`
  - Other platforms: follow the [elan installation guide](https://github.com/leanprover/elan#installation)
- Python 3 (optional — only needed for test scripts and the Skyfield ephemeris adapter)

---

## Build

```bash
git clone https://github.com/mandosavi/TheoryOfLight.git
cd TheoryOfLight
lake build
```

The compiled native binary is written to `.lake/build/bin/lightctl`. Because the project has zero Lean package dependencies (no Mathlib), the first build is fast and self-contained.

---

## CLI Commands

| Command | Purpose |
|---|---|
| `lightctl lineages` | List all registered lineage packs, defaults, and documented divergences |
| `lightctl citations` | Export the deduplicated `SourceCitation` & `disputed` index as JSON |
| `lightctl sav <chart.json> [--lineage <id>]` | Compute verified BAV and SAV tables (always totals `337`) |
| `lightctl details <chart.json> [--karaka chara7\|chara8\|sthira]` | Compute D-9/D-10 Vargas, Nakshatra/Pada, deep exaltation, combustion & Chara Karakas |
| `lightctl dasha <chart.json> --elapsed-seconds <n> [--basis <name>]` | Compute exact float-free Vimshottari MD/AD/PD in Lean (`gregorian`, `julian`, `sidereal`, `savana`) |
| `lightctl eval <chart.json> <query_bundle.json> [--lineage <id>]` | Run the 4-layer engine with full `DerivationTrace` |
| `lightctl diff <chart.json> <query_bundle.json> [--lineages a,b,...]` | Compare identical inputs across multiple lineages and report exact divergences |
| `lightctl help` | Show CLI usage and registered lineage IDs |

Flags accept `--flag val` or `--flag=val` before or after positional arguments. When `--lineage` is omitted on `eval`/`sav`, the default `brihat_jataka_ch9` BAV table is used.

---

## Examples

```bash
# List verified lineage packs
.lake/build/bin/lightctl lineages

# Export the complete citation & disputed-verse registry
.lake/build/bin/lightctl citations

# B.V. Raman's textbook chart: SAV under Brihat Jataka vs. BPHS
.lake/build/bin/lightctl sav examples/chart_bv_raman.json --lineage brihat_jataka
.lake/build/bin/lightctl sav examples/chart_bv_raman.json --lineage bphs_strict

# Compute D-9/D-10 Vargas, Nakshatra/Pada, exaltation distance, combustion & resolved Chara Karakas (7 or 8)
.lake/build/bin/lightctl details examples/chart_pvr_chart6.json --karaka chara7
# (Note: chart_bv_raman.json uses 1°00' placeholder degrees, so --karaka chara7 demonstrates Outcome.conflict)

# Exact float-free Vimshottari MD/AD/PD 30 years post-birth (1-based birthNakshatra & birthPada)
.lake/build/bin/lightctl dasha examples/chart_bv_raman.json --elapsed-seconds 946080000 --basis gregorian

# Evaluate a single query bundle with DerivationTrace
.lake/build/bin/lightctl eval examples/chart_bv_raman.json examples/query_business_focal.json --lineage kn_rao

# Compare all 4 lineages on the exact same input
.lake/build/bin/lightctl diff examples/chart_bv_raman.json examples/query_business_focal.json

# Compare a specific subset of lineages
.lake/build/bin/lightctl diff examples/chart_bv_raman.json examples/query_business_focal.json --lineages bphs_strict,kn_rao
```

---

## Optional Ephemeris Adapter (Skyfield + NASA JPL DE421)

`lightctl` takes exact `Arcsec` JSON inputs and intentionally contains no floating-point astronomy code. To generate chart and query JSON files from birth date/time/location using an MIT/public-domain stack:

```bash
python3 -m venv .venv
.venv/bin/pip install skyfield
.venv/bin/python adapters/ephemeris_to_json.py --help
```

*(Note: `de421.bsp` is downloaded locally on first run and gitignored.)*

---

## Verification & Local Git Hooks

Enable the repository's version-controlled hooks once per clone (`pre-commit`, `commit-msg`, and `pre-push`):

```bash
git config core.hooksPath .githooks
```

Run the full verification suite manually:

```bash
# Lean build + comment-stripped forbidden-keyword scan + 117 #print axioms checks
.agents/skills/lean4-proof-hygiene/scripts/audit_lean.sh

# Ephemeris differential checks, CLI edge-case suite, Vimshottari parity, & degree rules
.venv/bin/python tests/differential_check.py
.venv/bin/python tests/test_p1_edge_cases.py
.venv/bin/python tests/test_vimshottari.py
.venv/bin/python tests/test_degrees.py
```

For contribution guidelines, see [CONTRIBUTING.md](../CONTRIBUTING.md).
