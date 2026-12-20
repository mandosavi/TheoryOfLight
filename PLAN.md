# Theory of Light — Deductive Jyotish & Upanishadic Framework (Plan)

> Status: **Saved for later** (idea capture & architecture outline; no Lean code yet).

## Goal

Build a deductive, proof-based logical framework grounded in Vedic (**Jyotish**, *"the science of light"*) principles and **Upanishadic** philosophy—without external empirical datasets—to model:

1. **Possibility** (whether a chart contains the blueprint for an outcome)
2. **Strength / Likelihood** (how strongly it is promised: `Dridha` vs. `Adridha`)
3. **Timing** (when a dormant promise can activate)
4. **Mechanism ("How")** (the qualitative pathway through which it unfolds)

The long-term direction is to express these rules and derivations cleanly as a **Lean (Lean 4) formalization** so every derived outcome and mechanism traces back transparently to explicit text-anchored axioms and definitions.

---

## 1. Philosophical Foundation (The Upanishads)

To frame outcomes as **tendencies and probabilities** rather than rigid fatalism:

### The Three Types of Karma (The Probability Pool)
- **Sanchita Karma:** Total accumulated past actions (all possible seeds).
- **Prarabdha Karma:** The subset active in this life, mapped by the birth chart (*Janma Kundali*); sets baseline potentials and probabilities.
- **Kriyamana / Agami Karma:** Present actions and free will (*Purushartha*), which modify how *Prarabdha* manifests.

### The Chariot Metaphor (*Katha Upanishad* 1.3.3–4)
- **Body** = chariot
- **Senses** = horses
- **Mind (*Manas*)** = reins
- **Intellect (*Buddhi*)** = charioteer
- **Self (*Atman*)** = passenger

**Modeling implication:** Planetary placements represent the strength and temperament of the "horses" (tendencies/impulses). Outcomes also depend on the "charioteer" (conscious awareness / *Purushartha*), so the framework encodes conditional tendencies rather than absolute fate.

---

## 2. The 4-Layer Analytical Engine (Jyotish)

For any life-area query (e.g., career, health, relationships), evaluate four sequential layers:

| Layer | Vedic Principle | What It Determines |
|---|---|---|
| **1. Potential (The Seed)** | *Bhava* (House), *Bhavesha* (Lord), & *Karaka* (Significator) | **Possibility:** Does the chart contain the blueprint for this event? (e.g., 10th house, 10th lord, Saturn/Sun for career) |
| **2. Strength (The Fuel)** | *Shadbala* & *Ashtakavarga* | **Strength / Likelihood:** Quantified promise (*Ashtakavarga* uses 0–8 *Bindus* per planet/sign contributing to house totals) |
| **3. Timing (The Trigger)** | *Vimshottari Dasha* & *Gochara* (Transits) | **When:** A promise manifests only while a connected *Dasha* runs and slow-moving transits (e.g., Saturn/Jupiter) trigger the natal positions |
| **4. Mechanism (The "How")** | *Guna* & *Tattva* (Qualities & Elements) | **How it happens:** Dominant planetary nature dictates the pathway of manifestation |

**Alignment rule (draft):**
- All four layers aligned → approaches certainty (**Dridha** / fixed karma).
- Only one or two layers aligned → remains a mere possibility (**Adridha** / flexible karma).
- Timing inactive → promise remains **dormant**.

---

## 3. Mechanism Matrix (*Guna* & *Tattva*)

Drawing on the *Svetasvatara* and *Maitri* Upanishads (with *Pancha Tattvas* to be detailed during formalization):

| Guna | Planets | Mechanism Pathway |
|---|---|---|
| **Sattva** | Sun, Moon, Jupiter | **Grace & Dharma:** wisdom, ethical effort, institutional support, mentorship, natural alignment |
| **Rajas** | Venus, Mercury | **Desire & Strategy:** networking, negotiation, skill acquisition, commerce, social ambition |
| **Tamas** | Mars, Saturn, Rahu, Ketu | **Friction & Detachment:** struggle, sudden disruption (Rahu), prolonged endurance (Saturn), conflict (Mars), letting go (Ketu) |

*(Open detail: add exact *Pancha Tattva* mappings per planet/sign and how compound planetary influences combine.)*

---

## 4. Worked Example (Single Query)

**Query:** *"Will I start a successful business?"*

1. **Potential:** Are the 7th house (trade), 10th house (karma/work), and 11th house (gains) connected? (`Yes` = possible; `No` = low baseline.)
2. **Strength (*Ashtakavarga*):** Check Bindu total for the 10th and 11th houses (`> 28` = high strength; `< 25` = high effort required).
3. **Timing (*Dasha* + *Gochara*):** Is an active *Dasha* planet connected to these houses (and triggered by transit)? If not, dormant.
4. **Mechanism ("How"):**
   - **Mercury / Rajas dominant** → marketing, communication, adaptability.
   - **Saturn / Tamas dominant** → slow build, heavy labor, manufacturing, serving the masses, initial delays.
   - **Jupiter / Sattva dominant** → consulting, teaching, finance, ethical partnerships.

---

## 5. Internal Consistency Check

Rather than relying on external statistical datasets, validate structural consistency on personal past events:
1. Select 3 major past events (e.g., graduation, marriage, major loss).
2. Check whether the 3-fold rule (**House + Dasha + Transit**) was active at the exact time.
3. Verify whether the *Guna* / *Tattva* of the active *Dasha* lord matches how the event unfolded.

---

## 6. Future Lean (Lean 4) Formalization Sketch

When moving from plan to implementation, structure the Lean project in modular layers:

1. **Ontology (`Defs`):** Inductive types for `Graha`, `Rashi`, `Bhava`, `Guna`, `Tattva`, `KarmaModality` (`Dridha`, `Adridha`, etc.), and chart records (`JanmaKundali`, `DashaPeriod`, `TransitSnapshot`).
2. **Text-Anchored Rules (`Rules`):** Encode classical rules explicitly as named definitions/axioms citing their source verse/chapter (keeping assumptions auditable and swappable between schools/commentaries).
3. **Evaluation Pipeline (`Engine`):**
   - `hasPotential : Chart → Query → Prop`
   - `strengthScore : Chart → Query → Nat` (or structured `Shadbala`/`Ashtakavarga` record)
   - `isTimingActive : Chart → Dasha → Transits → Query → Prop`
   - `mechanismOf : DominantGrahas → List MechanismPath`
   - Optional `Purushartha` parameter adjusting *Adridha* / flexible outcomes.
4. **Core Proofs (`Theorems`):**
   - **Gating / Dormancy:** No manifestation without potential and active timing.
   - **Monotonicity:** Higher alignment / strength cannot lower the classified certainty tier.
   - **Mechanism Derivation:** Every active outcome produces a traceable *Guna*/*Tattva* explanation citing which planets drove it.
   - **Case-Study Proofs:** Concrete example charts verified via `decide` / proofs matching the 3-fold rule.

---

## 7. Open Decisions to Revisit Later

- **Primary format:** Pure Lean 4 proof library, step-by-step decision flowchart, scoring rubric, interactive calculator, or a Lean core paired with a UI/CLI wrapper.
- **Canonical texts & conventions:** e.g., *Brihat Parashara Hora Shastra*, *Katha Upanishad*, *Svetasvatara Upanishad*, *Maitri Upanishad*; specific rules for house connections (*Yoga*/*Sambandha*), *Shadbala*, *Ashtakavarga* Bindu thresholds, and transit orbs/aspects.
- **Formalizing free will:** Exact type and boundary of *Purushartha* / *Kriyamana* acting on *Prarabdha* (e.g., affecting *Adridha* vs. *Dridha* outcomes).
- **Resolving mixed influences:** Deterministic precedence or weighted combination when multiple planets with conflicting *Gunas* / *Tattvas* participate.
- **Testing & examples:** Which concrete historical/sample charts to encode for internal consistency verification.
