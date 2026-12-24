## Summary

- What changed and why?

## Citation / Lineage Impact

- [ ] No Jyotish rules or `SourceCitation` records changed
- [ ] Every added/changed rule cites exact `{text, edition, chapter, verse}` (verified against 2+ sources)
- [ ] Disputed or modern-synthesis rules are flagged `disputed := true` and separated via `LineageSpec` / `SchoolConfig`
- [ ] Added at least one per-sign / per-planet worked-chart regression theorem via kernel `decide`

## Verification Checklist

- [ ] `.agents/skills/lean4-proof-hygiene/scripts/audit_lean.sh` passed (zero errors, warnings, `sorry`, `native_decide`, or custom axioms)
- [ ] `.venv/bin/python tests/differential_check.py` passed (or not applicable)
- [ ] `.venv/bin/python tests/test_p1_edge_cases.py` passed (or not applicable)
- [ ] Zero AGPL dependencies (`pyswisseph`, `swisseph`, `PyJHora`, `flatlib`) added
- [ ] Contributions are licensed under **Apache-2.0** (see `LICENSE` and `NOTICE`)
