---
name: lean4-proof-hygiene
description: >-
  Use this skill whenever writing, editing, refactoring, or auditing Lean 4
  files, proofs, types, or build configs in TheoryOfLight. Keeps the
  Mathlib-free Lean 4.37.0 project kernel-clean (zero sorry/native_decide/custom
  axioms), avoids recurring Lean 4 syntax traps, and verifies builds via the
  audit script.
---

# Lean 4 Proof Hygiene (`theory_of_light`)

This repository is intentionally **Mathlib-free** on `leanprover/lean4:v4.37.0`.

## Hard Rules (Avoid Recurring Mistakes)

1. **Module docs go AFTER `import`s:**
   - Never put `/-! ... -/` before `import` lines (triggers `invalid 'import' command`).
   - Never let a file import itself (causes immediate build cycle across all dependents).
2. **Use core Lean 4 tactics only (no Mathlib tactics):**
   - `fin_cases` does **not** exist in Lean 4 core — use `match i with | ⟨0, _⟩ | ... => ...`, `cases`, `omega`, `simp`, `rfl`, or `decide`.
   - When `decide` fails because a local equality (`h : n.val % 9 = ...`) is in context, use `simp [...]` instead.
   - Before `rw` on a `Fin.mk` value inside a proof-dependent expression, run `dsimp only` to prevent motive-not-type-correct errors.
   - For `x ≤ N` where `N` is a computed product like `xs.length * 8`, prove `have h : xs.length * 8 = N := rfl; rw [← h]; exact ...`.
3. **Zero trust escapes:**
   - Forbidden in Lean source: `sorry`, `admit`, `axiom `, `native_decide`, `unsafe `, `partial `.
   - Use pure kernel `decide` / `rfl` so `#print axioms` shows **only** `propext`, `Classical.choice`, `Quot.sound` (or no axioms at all).
4. **Make impossible states unrepresentable:**
   - Keep a **single source of truth** (e.g., `ChartSnapshot` stores `lagnaLon`/`longitudes : Arcsec` only; `lagna` and `positions` are derived via `rashiOf`).
   - Guard numeric domain helpers at compile time (`1 ≤ n := by decide`, `n ≤ 12 := by decide`), never silent `(n - 1) % 12`.
5. **Theorem names must match their exact statement:**
   - Example past mistake: `rashi_drishti_symmetric_seventh` actually proved `castsGrahaDrishti` includes the 7th house — renamed to `graha_drishti_includes_seventh`.
   - Check every new theorem name against its type signature before finishing.
6. **Model non-algorithmic concepts explicitly:**
   - Keep contemplative/free-will inputs (*Purushartha*, *Buddhi*) as typed `FormalisationBoundary` parameters — never hide assumptions in axioms.
   - Return `Outcome α` (`value | undefined | conflict`) instead of silent `if/else` precedence when rules overlap or cancel.

## Mandatory Verification Step

After any Lean change, run:
```bash
.agents/skills/lean4-proof-hygiene/scripts/audit_lean.sh
```
*(Note: on this machine `lake` accesses `/home/mandosavi/.elan`, so run outside the sandbox when executing `audit_lean.sh`.)*

Confirm:
1. `lake build` finishes with **zero errors and zero warnings**.
2. Zero forbidden keywords appear in Lean code (excluding prose comments).
3. Every headline theorem depends only on standard Lean axioms (`propext`, `Classical.choice`, `Quot.sound`) or no axioms.
