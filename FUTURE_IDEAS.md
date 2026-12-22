# Theory of Light (`lightctl`) — Post-CLI Ideas Backlog

> Saved for after Phases 3–4 (`lightctl` CLI + 4-layer engine) are complete.
> Companion to [PLAN.md](PLAN.md) and [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md).

---

## Why These Ideas Are Uniquely Possible Here

Traditional Jyotish apps fall into three buckets:
1. **Chart calculators** (*Jagannatha Hora*, *PyJHora*, *jyotishganit*, *Maitreya*): accurate positions/dashas/BAV, no verified interpretation.
2. **Imperative rule engines** (*VedAstro*, `shani8dev/jyotish-engine`, *OpenJyotish*): hardcoded `if/else` predicates; silent precedence on conflicts/cancellations (*bhanga*).
3. **AI / RAG chatbots** (*Parashar21/Khona21*, *ASTROLOGY-AI-RAG*): vector retrieval + LLM improvisation; no proof trace, prone to hallucinating Bindus/houses/verses.

`theory_of_light` gives us a **deterministic, Mathlib-free, kernel-verified Lean 4 core** with exact integer `Arcsec` longitudes, explicit `Outcome` (`value | undefined | conflict`), proof-carrying `DerivationTrace` (*prakriyā*), `SourceCitation` provenance, and an explicit `PurusharthaInput` boundary. That unlocks the following post-CLI capabilities:

---

## Idea Backlog (Pick Up After `lightctl` Ships)

### 1. Cross-School Diff Debugger
- **What:** Run the *exact same* birth chart + query through multiple `SchoolConfig` profiles — e.g., `Parashari strict` vs. `Parashari modern (nodeAspects=true)` vs. `Jaimini` vs. `Lahiri` vs. `B.V. Raman` vs. `Surya Siddhanta` / *Siddhanta Darpana* (Pathani Samanta).
- **Output:** A verified diff highlighting **which exact rule, citation, or chalk line** caused two traditions to disagree.
- **Suggested phase:** Phase 6+ (natural fit once Jaimini & extra `SchoolConfig` flags land).

### 2. Birth-Time Uncertainty (*Sandhi*) Stress Tester
- **What:** Instead of pretending an approximate birth time is exact, pass an uncertainty window (e.g., `±15 min` around birth time).
- **Output:** Partition conclusions into **invariant** (holds across the whole window) vs. **borderline / *sandhi*-sensitive** (flips at a *Lagna*, *Rashi*, or *Nakshatra* boundary).
- **Why it matters:** Honest formal confidence bounds rather than false precision.

### 3. Counterfactual "*Purushartha* / Rule Sensitivity" Scanner
- **What:** Compute the **smallest change** — in timing window, `PurusharthaInput` (effort / conscious alignment), or disputed *BPHS* variant — required to shift an outcome (e.g., `Adridha` → `DridhaAdridha`) or resolve an `Outcome.conflict`.
- **Output:** Maps the exact "fault lines" where conscious effort or school choice actually changes the verdict.

### 4. Personal Timing Scanner (*Gochara* + *Dasha* Heatmap)
- **What:** Sweep a 10–30 year timeline of active *Vimshottari Dashas* and slow-moving *Gochara* transits (Saturn/Jupiter) against a single `Query`.
- **Output:** Exact proven intervals showing **dormant → active → peak alignment**, annotated with which *Guna* / *Tattva* pathway dominates each window.

### 5. Formal *Yoga-Bhanga* Argumentation Graph
- **What:** Encode classical *Yogas* and their *Bhangas* (cancellations, e.g., *Neecha Bhanga*) as a provable attack/defeat graph (Dung abstract argumentation style, inspired by Isabelle AFP's `Abstract_Argumentation`).
- **Output:** Visual defeat graph showing *which cancellation defeated which promise*, plus machine-checked detection of circular cancellations.

### 6. Classical-Text Contradiction Finder (Academic / IKS Research Tool)
- **What:** Encode parallel rule sets from *BPHS*, *Brihat Jataka*, *Phaladeepika*, *Jataka Parijata*, and *Saravali* in separate namespaces.
- **Output:** Formally detect **contradictions, unreachable rules, missing cases, or silent gaps** across 1,000+ years of Sanskrit texts (e.g., whether two rules can fire simultaneously with no stated tie-breaker).

### 7. Life-Event Backtester (Self-Calibration Harness)
- **What:** Input 5–10 dated past life events (graduation, career pivot, relocation, major loss) and evaluate structural alignment against the 3-fold rule (**House + Dasha + Transit + Guna/Tattva**).
- **Output:** Objective consistency report across candidate `SchoolConfig` / `Ayanamsa` settings.

### 8. Zero-Hallucination Multilingual Narrator (MCP + LLM)
- **What:** Expose `lightctl` as an MCP tool / JSON backend where an LLM is **strictly forbidden** from computing Jyotish facts or citing verses from memory.
- **Output:** Plain-language narration (English, Odia, Hindi, Sanskrit, etc.) generated *only* from the already-verified `DerivationTrace` JSON, with every claim tied back to a checked `SourceCitation`.

---

## Suggested Priority Order (Once CLI Is Done)
1. **Life-Event Backtester** + **Timing Scanner** (most immediately useful with your own chart once Phase 5 adapter exists).
2. **Cross-School Diff Debugger** + **Birth-Time Uncertainty (*Sandhi*) Stress Tester** (highest unique value over every existing Jyotish app).
3. **Zero-Hallucination Narrator (MCP)** (best way to make `lightctl` output effortless to read).
4. **Yoga-Bhanga Attack Graph**, **Counterfactual Sensitivity**, & **Classical-Text Contradiction Finder** (deep research / flagship differentiators).
