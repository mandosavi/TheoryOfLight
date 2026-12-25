# Contributing to Theory of Light (`lightctl`)

Thank you for helping build a transparent, kernel-verified, multi-lineage Jyotish research engine!

There are **two ways to contribute** — you do **not** need to know Lean 4 to contribute classical scholarship or rule proposals.

---

## Track 1: Jyotish Scholars & Researchers (No Lean Required)

Open a **Rule Proposal** issue using the repository template (`.github/ISSUE_TEMPLATE/rule_proposal.yml`) and include:

1. **Primary citation:** exact text, edition/translator (e.g., *BPHS* Santhanam 1984 vs. G.C. Sharma — chapter numbers shift by +1 to +2), chapter, verse, and Sanskrit keyphrase if available.
2. **Lineage & dispute status:** note whether recensions disagree and cite a second independent source whenever possible.
3. **Worked textbook example:** at least one concrete chart (e.g., B.V. Raman, P.V.R. Narasimha Rao, K.N. Rao) with **per-sign / per-planet expected values**, not just grand totals (checksum-canceling table typos have happened before!).

Maintainers and Lean contributors can then formalize the proposal with full provenance and kernel regression tests.

---

## Track 2: Lean 4 & CLI Contributors

### Setup

```bash
git clone https://github.com/mandosavi/TheoryOfLight.git
cd TheoryOfLight
git config core.hooksPath .githooks
lake build
```

*(Note: `lean-toolchain` pins `leanprover/lean4:v4.37.0`. Keep the core **Mathlib-free**.)*

### Adding a New Lineage Pack

1. Read the workspace audit checklists:
   - `.agents/skills/jyotish-rule-audit/SKILL.md` (table verification, BPHS edition/chapter map, disputed rules)
   - `.agents/skills/lean4-proof-hygiene/SKILL.md` (core-only Lean tactics, zero trust escapes)
2. Add your `LineageSpec` record to `TheoryOfLight/Lineages/Spec.lean` (or a new module under `TheoryOfLight/Lineages/` imported there) and register it in `allLineages`.
3. Add explicit `SourceCitation` records (set `disputed := true` wherever classical recensions disagree, and never attribute a modern synthesis to a literal classical verse).
4. Add universal & regression proofs in `TheoryOfLight/Proofs/LineageProofs.lean`:
   - `Nodup` and `SAV = 337` conservation (if adding a BAV table)
   - At least one **per-sign / per-planet** worked-chart theorem via pure kernel `decide`
   - Register new headline theorems in `.agents/skills/lean4-proof-hygiene/scripts/audit_lean.sh`
5. Add CLI/edge-case tests in `tests/test_p1_edge_cases.py` if changing CLI behavior, JSON schema, or lineage outputs.

### Required Checks Before Opening a PR

```bash
# Full Lean build, forbidden-keyword scan, and #print axioms audit
.agents/skills/lean4-proof-hygiene/scripts/audit_lean.sh

# Differential ephemeris checks, CLI edge-case suite, Vimshottari parity, & degree rules
.venv/bin/python tests/differential_check.py
.venv/bin/python tests/test_p1_edge_cases.py
.venv/bin/python tests/test_vimshottari.py
.venv/bin/python tests/test_degrees.py
```

### Hard Rules

- **Zero trust escapes:** no `sorry`, `admit`, `axiom`, `native_decide`, `unsafe`, or `partial` in Lean code.
- **Zero AGPL / Swiss Ephemeris dependencies:** do **not** add `pyswisseph`, `swisseph`, `PyJHora`, or `flatlib` to `lakefile.toml`, `lake-manifest.json`, or `adapters/`.
- **Single source of truth & honest outcomes:** return `Outcome α` (`value | undefined | conflict`) instead of silent precedence on ties, and disclose unimplemented config fields via `META_*` trace steps.
- **Conventional Commits required:** start commit messages with `feat:`, `fix:`, `docs:`, `style:`, `refactor:`, `perf:`, `test:`, `build:`, `ci:`, `chore:`, or `revert:` (optional scope, e.g., `feat(lineages): ...`). Enforced by `.githooks/commit-msg`.
- **Signed commits recommended:** sign your commits with GPG (`git commit -S`). Note that local `.githooks/` verify staged blobs on commit, commit format via `commit-msg`, and signatures + builds on push; GitHub Actions CI enforces the build, axiom, and test checks on every PR.

---

## Licensing

By contributing to this repository, you agree that your contributions will be licensed under the **Apache License, Version 2.0** (see [LICENSE](LICENSE) and [NOTICE](NOTICE)).
