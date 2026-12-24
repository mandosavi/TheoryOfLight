import TheoryOfLight.Core.Basic
import TheoryOfLight.Rules.Vimshottari

/-!
# Vimshottari Timing Proofs (*BPHS*, Santhanam 1984, Ch. 46)

Kernel-verified universal invariants for the 9-planet, 120-year Vimshottari cycle:
1. Cycle order (`length = 9`, `Nodup`, `totalCycleYears = 120`, `nextLord` period 9).
2. `sumBaseYears startIdx 9 = 120` from **any** starting lord, plus explicit 9-term
   Antardasha and Pratyantardasha sum identities.
3. `ExactRat` denominator positivity and exact cross-multiplied reduction equivalence.
4. `findDashaBucket_contains` — universal bucket containment & width exactness.
5. `computeVimshottariAt_nesting` — universal MD/AD/PD monotonicity for **all** charts,
   ages (including >120-year wraparound), and `DashaYearBasis` choices.
6. `computeVimshottariAt_birth_balance` — universal `elapsedSeconds = 0` identity.
7. Concrete boundary regressions (`ashwini_zero_start_balance`, `krittika_zero_start_balance`).
-/

namespace TheoryOfLight.Proofs.Timing

open TheoryOfLight.Core
open TheoryOfLight.Rules.Vimshottari

theorem vimshottari_order_length_9 : vimshottariOrder.length = 9 := rfl

theorem vimshottari_order_nodup : vimshottariOrder.Nodup := by decide

theorem vimshottari_sum_eq_120 : totalCycleYears = 120 := rfl

theorem mahadasha_years_pos (g : Graha) : 0 < mahadashaYears g := by
  cases g <;> decide

theorem nextLord_period_9 (g : Graha) :
    nextLord (nextLord (nextLord (nextLord (nextLord (nextLord (nextLord (nextLord (nextLord g)))))))) = g := by
  cases g <;> rfl

theorem nakshatra_lord_in_order (n : Nakshatra) :
    nakshatraLord n ∈ vimshottariOrder := by
  unfold nakshatraLord
  have hlt : n.val % 9 < 9 := Nat.mod_lt _ (by decide)
  match h : n.val % 9 with
  | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 => simp [vimshottariOrder]
  | _ + 9 => omega

theorem lordAtIndex_eq_nakshatraLord (n : Nakshatra) :
    lordAtIndex n.val = nakshatraLord n := rfl

theorem lordAtIndex_in_order (i : Nat) :
    lordAtIndex i ∈ vimshottariOrder := by
  unfold lordAtIndex
  have hlt : i % 9 < 9 := Nat.mod_lt _ (by decide)
  match h : i % 9 with
  | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 => simp [vimshottariOrder]
  | _ + 9 => omega

/-- Starting from **any** lord index, 9 consecutive Mahadasha durations sum to exactly **120** years. -/
theorem sumBaseYears_9_eq_120 (startIdx : Nat) :
    sumBaseYears startIdx 9 = 120 := by
  have h1 : (startIdx + 1) % 9 = (startIdx % 9 + 1) % 9 := by omega
  have h2 : (startIdx + 1 + 1) % 9 = (startIdx % 9 + 2) % 9 := by omega
  have h3 : (startIdx + 1 + 1 + 1) % 9 = (startIdx % 9 + 3) % 9 := by omega
  have h4 : (startIdx + 1 + 1 + 1 + 1) % 9 = (startIdx % 9 + 4) % 9 := by omega
  have h5 : (startIdx + 1 + 1 + 1 + 1 + 1) % 9 = (startIdx % 9 + 5) % 9 := by omega
  have h6 : (startIdx + 1 + 1 + 1 + 1 + 1 + 1) % 9 = (startIdx % 9 + 6) % 9 := by omega
  have h7 : (startIdx + 1 + 1 + 1 + 1 + 1 + 1 + 1) % 9 = (startIdx % 9 + 7) % 9 := by omega
  have h8 : (startIdx + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1) % 9 = (startIdx % 9 + 8) % 9 := by omega
  simp only [sumBaseYears, lordAtIndex]
  rw [h1, h2, h3, h4, h5, h6, h7, h8]
  have hlt : startIdx % 9 < 9 := Nat.mod_lt _ (by decide)
  match h : startIdx % 9 with
  | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 => decide
  | _ + 9 => omega

private def listSum : List Nat → Nat
  | []      => 0
  | x :: xs => x + listSum xs

private theorem listSum_map_const_mul (xs : List Nat) (c : Nat) (f : Nat → Nat) :
    listSum (xs.map (fun j => c * f j)) = c * listSum (xs.map f) := by
  induction xs with
  | nil => simp [listSum]
  | cons x xs ih =>
    simp only [List.map_cons, listSum, ih, Nat.mul_add]

private theorem range9_sum_eq_sumBaseYears (idx : Nat) :
    listSum ((List.range 9).map (fun j => mahadashaYears (lordAtIndex (idx + j))))
    = sumBaseYears idx 9 := by
  simp only [List.range, List.range.loop, List.map_cons, List.map_nil, listSum, sumBaseYears]
  have h0 : idx + 0 = idx := by omega
  have h2 : idx + 2 = idx + 1 + 1 := by omega
  have h3 : idx + 3 = idx + 1 + 1 + 1 := by omega
  have h4 : idx + 4 = idx + 1 + 1 + 1 + 1 := by omega
  have h5 : idx + 5 = idx + 1 + 1 + 1 + 1 + 1 := by omega
  have h6 : idx + 6 = idx + 1 + 1 + 1 + 1 + 1 + 1 := by omega
  have h7 : idx + 7 = idx + 1 + 1 + 1 + 1 + 1 + 1 + 1 := by omega
  have h8 : idx + 8 = idx + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 := by omega
  rw [h0, h2, h3, h4, h5, h6, h7, h8]

/-- Explicit 9-term sum of Antardasha scaled durations inside any Mahadasha equals `mdYears * 120`. -/
theorem antardasha_scaled_sum_eq_md (mdLord : Graha) (mdIdx : Nat) :
    listSum ((List.range 9).map (fun j =>
      mahadashaYears mdLord * mahadashaYears (lordAtIndex (mdIdx + j))))
    = mahadashaYears mdLord * 120 := by
  rw [listSum_map_const_mul, range9_sum_eq_sumBaseYears, sumBaseYears_9_eq_120]

/-- Explicit 9-term sum of Pratyantardasha scaled durations inside any MD/AD equals `md * ad * 120`. -/
theorem pratyantardasha_scaled_sum_eq_ad (mdLord adLord : Graha) (adIdx : Nat) :
    listSum ((List.range 9).map (fun j =>
      mahadashaYears mdLord * mahadashaYears adLord * mahadashaYears (lordAtIndex (adIdx + j))))
    = mahadashaYears mdLord * mahadashaYears adLord * 120 := by
  rw [listSum_map_const_mul, range9_sum_eq_sumBaseYears, sumBaseYears_9_eq_120]

/-- Every `DashaYearBasis` has a strictly positive denominator and numerator. -/
theorem dashaYearBasis_pos (b : DashaYearBasis) :
    0 < b.daysNum ∧ 0 < b.daysDen := by
  cases b <;> decide

/-- Every `ExactRat` carries a compile-time positive denominator. -/
theorem exactRat_den_pos (r : ExactRat) : 0 < r.den :=
  r.den_pos

/-- `ExactRat.reduce` preserves the exact rational value (cross-multiplied, zero loss). -/
theorem exactRat_reduce_equiv (n d : Nat) (hd : 0 < d) :
    (ExactRat.reduce n d hd).num * d = n * (ExactRat.reduce n d hd).den := by
  unfold ExactRat.reduce
  dsimp only
  have h1 : Nat.gcd n d * (n / Nat.gcd n d) = n := Nat.mul_div_cancel' (Nat.gcd_dvd_left n d)
  have h2 : Nat.gcd n d * (d / Nat.gcd n d) = d := Nat.mul_div_cancel' (Nat.gcd_dvd_right n d)
  calc (n / Nat.gcd n d) * d
      = (n / Nat.gcd n d) * (Nat.gcd n d * (d / Nat.gcd n d)) := by rw [h2]
    _ = (Nat.gcd n d * (n / Nat.gcd n d)) * (d / Nat.gcd n d) := by
          simp only [Nat.mul_left_comm, Nat.mul_comm]
    _ = n * (d / Nat.gcd n d) := by rw [h1]

/-- Birth balance remaining in the first Mahadasha is strictly positive and at most `mahadashaYears birthLord`. -/
theorem birthBalanceYears_bounded (moon : Arcsec) :
    let bal := birthBalanceYears moon
    let maxYrs := mahadashaYears (nakshatraLord moon.nakshatraOf)
    0 < bal.num ∧ bal.num ≤ maxYrs * bal.den := by
  unfold birthBalanceYears
  dsimp only
  have hnak_pos : 0 < nakshatraArcsec := by decide
  have hel : moon.val % nakshatraArcsec < nakshatraArcsec := Nat.mod_lt _ hnak_pos
  have hrem_pos : 0 < nakshatraArcsec - moon.val % nakshatraArcsec := by omega
  have hrem_le : nakshatraArcsec - moon.val % nakshatraArcsec ≤ nakshatraArcsec := by omega
  have hfy_pos : 0 < mahadashaYears (nakshatraLord moon.nakshatraOf) := mahadasha_years_pos _
  let rawNum := mahadashaYears (nakshatraLord moon.nakshatraOf) * (nakshatraArcsec - moon.val % nakshatraArcsec)
  have hnum_pos : 0 < rawNum := Nat.mul_pos hfy_pos hrem_pos
  have hnum_le : rawNum ≤ mahadashaYears (nakshatraLord moon.nakshatraOf) * nakshatraArcsec :=
    Nat.mul_le_mul_left _ hrem_le
  have heq := exactRat_reduce_equiv rawNum nakshatraArcsec hnak_pos
  let bal := ExactRat.reduce rawNum nakshatraArcsec hnak_pos
  constructor
  · have hrhs_pos : 0 < rawNum * bal.den := Nat.mul_pos hnum_pos bal.den_pos
    rw [← heq] at hrhs_pos
    exact Nat.pos_of_mul_pos_right hrhs_pos
  · have hmul : bal.num * nakshatraArcsec ≤ (mahadashaYears (nakshatraLord moon.nakshatraOf) * bal.den) * nakshatraArcsec := by
      rw [heq]
      calc rawNum * bal.den
          ≤ (mahadashaYears (nakshatraLord moon.nakshatraOf) * nakshatraArcsec) * bal.den :=
            Nat.mul_le_mul_right _ hnum_le
        _ = (mahadashaYears (nakshatraLord moon.nakshatraOf) * bal.den) * nakshatraArcsec := by
            simp only [Nat.mul_assoc, Nat.mul_comm nakshatraArcsec bal.den]
    exact Nat.le_of_mul_le_mul_right hmul hnak_pos

/-- Universal containment & width soundness theorem for `findDashaBucket`. -/
theorem findDashaBucket_contains (startIdx cursor pos unitScale k : Nat)
    (hk : 0 < k) (hlo : cursor ≤ pos)
    (hhi : pos < cursor + sumBaseYears startIdx k * unitScale) :
    let res := findDashaBucket startIdx cursor pos unitScale k
    res.2.1 ≤ pos ∧
    pos < res.2.1 + res.2.2 ∧
    res.2.1 + res.2.2 ≤ cursor + sumBaseYears startIdx k * unitScale ∧
    res.2.2 = mahadashaYears (lordAtIndex res.1) * unitScale := by
  induction k generalizing startIdx cursor with
  | zero => omega
  | succ k ih =>
    unfold findDashaBucket sumBaseYears
    simp only [sumBaseYears] at hhi
    have hsum_eq :
        cursor + (mahadashaYears (lordAtIndex startIdx) + sumBaseYears (startIdx + 1) k) * unitScale
        = (cursor + mahadashaYears (lordAtIndex startIdx) * unitScale) + sumBaseYears (startIdx + 1) k * unitScale := by
      rw [Nat.add_mul, Nat.add_assoc]
    rw [hsum_eq] at hhi
    simp only
    by_cases hhit : pos < cursor + mahadashaYears (lordAtIndex startIdx) * unitScale
    · have hcond : (pos < cursor + mahadashaYears (lordAtIndex startIdx) * unitScale || k == 0) = true := by
        simp [hhit]
      simp only [hcond, ↓reduceIte]
      have hlid : lordAtIndex (startIdx % 9) = lordAtIndex startIdx := by
        simp [lordAtIndex]
      refine ⟨hlo, hhit, ?_, ?_⟩
      · rw [Nat.add_mul]; omega
      · rw [hlid]
    · cases k with
      | zero =>
        simp only [sumBaseYears, Nat.zero_mul, Nat.add_zero] at hhi
        exact absurd hhi hhit
      | succ k' =>
        have hcond : (pos < cursor + mahadashaYears (lordAtIndex startIdx) * unitScale || (k' + 1) == 0) = false := by
          simp [hhit]
        simp only [hcond, Bool.false_eq_true, ↓reduceIte]
        have hlo' : cursor + mahadashaYears (lordAtIndex startIdx) * unitScale ≤ pos := Nat.le_of_not_lt hhit
        have hres := ih (startIdx + 1) (cursor + mahadashaYears (lordAtIndex startIdx) * unitScale)
          (Nat.zero_lt_succ k') hlo' hhi
        refine ⟨hres.1, hres.2.1, ?_, hres.2.2.2⟩
        rw [Nat.add_mul, ← Nat.add_assoc]
        exact hres.2.2.1

/-- Fast abstracted nesting lemma so Lean never unfolds `86400 * basis.daysNum` in `whnf`. -/
private theorem nesting_core (startIdx firstElapsedTicks elapsedSeconds secDenBase yearTicks : Nat)
    (hyt : 0 < yearTicks) (hsdb : 0 < secDenBase)
    (hbase_eq : elapsedSeconds * secDenBase + firstElapsedTicks =
      elapsedSeconds * secDenBase + firstElapsedTicks) :
    let cycleTicks := 120 * yearTicks
    let totalTicks := elapsedSeconds * secDenBase + firstElapsedTicks
    let cycleNum := totalTicks / cycleTicks
    let pos := totalTicks % cycleTicks
    let md := findDashaBucket startIdx 0 pos yearTicks 9
    let mdYrs := mahadashaYears (lordAtIndex md.1)
    let adPos := (pos - md.2.1) * 120
    let ad := findDashaBucket md.1 0 adPos (mdYrs * yearTicks) 9
    let adYrs := mahadashaYears (lordAtIndex ad.1)
    let pdPos := (adPos - ad.2.1) * 120
    let pd := findDashaBucket ad.1 0 pdPos (mdYrs * adYrs * yearTicks) 9
    let cycleBase := cycleNum * cycleTicks
    let mdEndTicks := cycleBase + md.2.1 + md.2.2 - firstElapsedTicks
    let adEndTicks120 := (cycleBase + md.2.1) * 120 + ad.2.1 + ad.2.2 - firstElapsedTicks * 120
    let pdEndTicks14400 :=
      ((cycleBase + md.2.1) * 120 + ad.2.1) * 120 + pd.2.1 + pd.2.2 - firstElapsedTicks * 14400
    elapsedSeconds ≤ pdEndTicks14400 / (secDenBase * 14400) ∧
    pdEndTicks14400 / (secDenBase * 14400) ≤ adEndTicks120 / (secDenBase * 120) ∧
    adEndTicks120 / (secDenBase * 120) ≤ mdEndTicks / secDenBase := by
  have _ := hbase_eq
  dsimp only
  have hcy : 0 < 120 * yearTicks := Nat.mul_pos (by decide) hyt
  have hmd_hi : (elapsedSeconds * secDenBase + firstElapsedTicks) % (120 * yearTicks) < 0 + sumBaseYears startIdx 9 * yearTicks := by
    rw [Nat.zero_add, sumBaseYears_9_eq_120]
    exact Nat.mod_lt _ hcy
  have hmd := findDashaBucket_contains startIdx 0
    ((elapsedSeconds * secDenBase + firstElapsedTicks) % (120 * yearTicks)) yearTicks 9
    (by decide) (Nat.zero_le _) hmd_hi
  generalize hmd_eq : findDashaBucket startIdx 0
    ((elapsedSeconds * secDenBase + firstElapsedTicks) % (120 * yearTicks)) yearTicks 9 = md at hmd ⊢
  generalize hpos_eq : (elapsedSeconds * secDenBase + firstElapsedTicks) % (120 * yearTicks) = pos at hmd ⊢
  generalize hcn_eq : (elapsedSeconds * secDenBase + firstElapsedTicks) / (120 * yearTicks) = cn
  have htot_eq : cn * (120 * yearTicks) + pos = elapsedSeconds * secDenBase + firstElapsedTicks := by
    rw [← hcn_eq, ← hpos_eq, Nat.mul_comm]
    exact Nat.div_add_mod _ _

  have hmd_lo : md.2.1 ≤ pos := hmd.1
  have hmd_lt : pos < md.2.1 + md.2.2 := hmd.2.1
  have hmd_w : md.2.2 = mahadashaYears (lordAtIndex md.1) * yearTicks := hmd.2.2.2

  have had_hi : (pos - md.2.1) * 120 < 0 + sumBaseYears md.1 9 * (mahadashaYears (lordAtIndex md.1) * yearTicks) := by
    rw [Nat.zero_add, sumBaseYears_9_eq_120, ← hmd_w, Nat.mul_comm 120 md.2.2]
    exact Nat.mul_lt_mul_of_pos_right (by omega) (by decide)
  have had := findDashaBucket_contains md.1 0 ((pos - md.2.1) * 120) (mahadashaYears (lordAtIndex md.1) * yearTicks) 9
    (by decide) (Nat.zero_le _) had_hi
  generalize had_eq : findDashaBucket md.1 0 ((pos - md.2.1) * 120) (mahadashaYears (lordAtIndex md.1) * yearTicks) 9 = ad at had ⊢
  have had_lo : ad.2.1 ≤ (pos - md.2.1) * 120 := had.1
  have had_lt : (pos - md.2.1) * 120 < ad.2.1 + ad.2.2 := had.2.1
  have had_bound : ad.2.1 + ad.2.2 ≤ 120 * md.2.2 := by
    have h := had.2.2.1
    rw [Nat.zero_add, sumBaseYears_9_eq_120, ← hmd_w] at h
    exact h
  have had_w : ad.2.2 = mahadashaYears (lordAtIndex md.1) * mahadashaYears (lordAtIndex ad.1) * yearTicks := by
    rw [had.2.2.2]
    simp only [Nat.mul_assoc, Nat.mul_left_comm]

  have hpd_hi : ((pos - md.2.1) * 120 - ad.2.1) * 120 <
      0 + sumBaseYears ad.1 9 * (mahadashaYears (lordAtIndex md.1) * mahadashaYears (lordAtIndex ad.1) * yearTicks) := by
    rw [Nat.zero_add, sumBaseYears_9_eq_120, ← had_w, Nat.mul_comm 120 ad.2.2]
    exact Nat.mul_lt_mul_of_pos_right (by omega) (by decide)
  have hpd := findDashaBucket_contains ad.1 0 (((pos - md.2.1) * 120 - ad.2.1) * 120)
    (mahadashaYears (lordAtIndex md.1) * mahadashaYears (lordAtIndex ad.1) * yearTicks) 9
    (by decide) (Nat.zero_le _) hpd_hi
  generalize hpd_eq : findDashaBucket ad.1 0 (((pos - md.2.1) * 120 - ad.2.1) * 120)
    (mahadashaYears (lordAtIndex md.1) * mahadashaYears (lordAtIndex ad.1) * yearTicks) 9 = pd at hpd ⊢
  have hpd_lt : ((pos - md.2.1) * 120 - ad.2.1) * 120 < pd.2.1 + pd.2.2 := hpd.2.1
  have hpd_bound : pd.2.1 + pd.2.2 ≤ 120 * ad.2.2 := by
    have h := hpd.2.2.1
    rw [Nat.zero_add, sumBaseYears_9_eq_120, ← had_w] at h
    exact h

  have h1 :
      elapsedSeconds * (secDenBase * 14400) ≤
      ((cn * (120 * yearTicks) + md.2.1) * 120 + ad.2.1) * 120 + pd.2.1 + pd.2.2 - firstElapsedTicks * 14400 := by
    have hs1 : (cn * (120 * yearTicks) + pos) * 120 = (cn * (120 * yearTicks) + md.2.1) * 120 + (pos - md.2.1) * 120 := by
      rw [← Nat.add_mul]; congr 1; omega
    have hs2 : ((cn * (120 * yearTicks) + pos) * 120) * 120 =
        ((cn * (120 * yearTicks) + md.2.1) * 120 + ad.2.1) * 120 + ((pos - md.2.1) * 120 - ad.2.1) * 120 := by
      rw [hs1, ← Nat.add_mul]; congr 1; omega
    have htot144 : (elapsedSeconds * secDenBase + firstElapsedTicks) * 14400 =
        ((cn * (120 * yearTicks) + pos) * 120) * 120 := by
      rw [htot_eq, Nat.mul_assoc]
    rw [hs2] at htot144
    rw [Nat.add_mul, Nat.mul_assoc elapsedSeconds secDenBase 14400] at htot144
    omega

  have h2 :
      ((cn * (120 * yearTicks) + md.2.1) * 120 + ad.2.1) * 120 + pd.2.1 + pd.2.2 - firstElapsedTicks * 14400
      ≤ ((cn * (120 * yearTicks) + md.2.1) * 120 + ad.2.1 + ad.2.2 - firstElapsedTicks * 120) * 120 := by
    rw [Nat.sub_mul, Nat.mul_assoc firstElapsedTicks 120 120]
    apply Nat.sub_le_sub_right
    have hrhs :
        ((cn * (120 * yearTicks) + md.2.1) * 120 + ad.2.1 + ad.2.2) * 120 =
        ((cn * (120 * yearTicks) + md.2.1) * 120 + ad.2.1) * 120 + 120 * ad.2.2 := by
      rw [Nat.add_mul, Nat.mul_comm ad.2.2 120]
    rw [hrhs]
    omega

  have h3 :
      (cn * (120 * yearTicks) + md.2.1) * 120 + ad.2.1 + ad.2.2 - firstElapsedTicks * 120
      ≤ (cn * (120 * yearTicks) + md.2.1 + md.2.2 - firstElapsedTicks) * 120 := by
    rw [Nat.sub_mul]
    apply Nat.sub_le_sub_right
    have hrhs :
        (cn * (120 * yearTicks) + md.2.1 + md.2.2) * 120 =
        (cn * (120 * yearTicks) + md.2.1) * 120 + 120 * md.2.2 := by
      rw [Nat.add_mul, Nat.mul_comm md.2.2 120]
    rw [hrhs]
    omega

  refine ⟨?_, ?_, ?_⟩
  · exact (Nat.le_div_iff_mul_le (Nat.mul_pos hsdb (by decide))).2 h1
  · have hden : secDenBase * 14400 = (secDenBase * 120) * 120 := by rw [Nat.mul_assoc]
    have hdiv_eq :
        (((cn * (120 * yearTicks) + md.2.1) * 120 + ad.2.1 + ad.2.2 - firstElapsedTicks * 120) * 120) / (secDenBase * 14400) =
        ((cn * (120 * yearTicks) + md.2.1) * 120 + ad.2.1 + ad.2.2 - firstElapsedTicks * 120) / (secDenBase * 120) := by
      rw [hden]; exact Nat.mul_div_mul_right _ _ (by decide)
    rw [← hdiv_eq]
    exact Nat.div_le_div_right h2
  · have hdiv_eq :
        ((cn * (120 * yearTicks) + md.2.1 + md.2.2 - firstElapsedTicks) * 120) / (secDenBase * 120) =
        (cn * (120 * yearTicks) + md.2.1 + md.2.2 - firstElapsedTicks) / secDenBase :=
      Nat.mul_div_mul_right _ _ (by decide)
    rw [← hdiv_eq]
    exact Nat.div_le_div_right h3

/-- Universal MD/AD/PD nesting & no-underflow guarantee for **every** Moon longitude,
    elapsed time (including >120-year wraparound), and `DashaYearBasis`. -/
theorem computeVimshottariAt_nesting (moon : Arcsec) (elapsedSeconds : Nat)
    (basis : DashaYearBasis) :
    let res := computeVimshottariAt moon elapsedSeconds basis
    elapsedSeconds ≤ res.pdEndElapsedSeconds ∧
    res.pdEndElapsedSeconds ≤ res.adEndElapsedSeconds ∧
    res.adEndElapsedSeconds ≤ res.mdEndElapsedSeconds := by
  unfold computeVimshottariAt
  dsimp only
  have hbd : 0 < basis.daysNum := (dashaYearBasis_pos basis).1
  have hbdd : 0 < basis.daysDen := (dashaYearBasis_pos basis).2
  have hnak : 0 < nakshatraArcsec := by decide
  have hyt : 0 < nakshatraArcsec * (86400 * basis.daysNum) :=
    Nat.mul_pos hnak (Nat.mul_pos (by decide) hbd)
  have hsdb : 0 < nakshatraArcsec * basis.daysDen := Nat.mul_pos hnak hbdd
  have hcomm : elapsedSeconds * basis.daysDen * nakshatraArcsec =
      elapsedSeconds * (nakshatraArcsec * basis.daysDen) := by
    rw [Nat.mul_assoc, Nat.mul_comm basis.daysDen nakshatraArcsec]
  rw [hcomm]
  exact nesting_core
    (moon.nakshatraOf.val % 9)
    (mahadashaYears (lordAtIndex (moon.nakshatraOf.val % 9)) * (moon.val % nakshatraArcsec) * (86400 * basis.daysNum))
    elapsedSeconds
    (nakshatraArcsec * basis.daysDen)
    (nakshatraArcsec * (86400 * basis.daysNum))
    hyt hsdb rfl

/-- Universal birth-boundary identity: at `elapsedSeconds = 0`, `mahadasha = birthLord` and
    `mdEndAgeYears` is rationally equal to `birthBalanceYears moon`. -/
theorem computeVimshottariAt_birth_balance (moon : Arcsec) (basis : DashaYearBasis) :
    let res := computeVimshottariAt moon 0 basis
    res.mahadasha = res.birthLord ∧
    res.mdEndAgeYears.num * res.birthBalanceYears.den =
      res.birthBalanceYears.num * res.mdEndAgeYears.den := by
  unfold computeVimshottariAt
  dsimp only
  have hbd : 0 < basis.daysNum := (dashaYearBasis_pos basis).1
  have hnak : 0 < nakshatraArcsec := by decide
  have htDen : 0 < 86400 * basis.daysNum := Nat.mul_pos (by decide) hbd
  have hyt : 0 < nakshatraArcsec * (86400 * basis.daysNum) := Nat.mul_pos hnak htDen
  have hel : moon.val % nakshatraArcsec < nakshatraArcsec := Nat.mod_lt _ hnak
  have hfy_le : mahadashaYears (lordAtIndex (moon.nakshatraOf.val % 9)) ≤ 20 := by
    unfold lordAtIndex
    have hlt : moon.nakshatraOf.val % 9 < 9 := Nat.mod_lt _ (by decide)
    match h : moon.nakshatraOf.val % 9 with
    | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 => decide
    | _ + 9 => omega
  have hpos_lt_first :
      mahadashaYears (lordAtIndex (moon.nakshatraOf.val % 9)) * (moon.val % nakshatraArcsec) * (86400 * basis.daysNum)
      < mahadashaYears (lordAtIndex (moon.nakshatraOf.val % 9)) * (nakshatraArcsec * (86400 * basis.daysNum)) := by
    rw [Nat.mul_assoc]
    exact Nat.mul_lt_mul_of_pos_left (Nat.mul_lt_mul_of_pos_right hel htDen) (mahadasha_years_pos _)
  have hpos_lt_cycle :
      mahadashaYears (lordAtIndex (moon.nakshatraOf.val % 9)) * (moon.val % nakshatraArcsec) * (86400 * basis.daysNum)
      < 120 * (nakshatraArcsec * (86400 * basis.daysNum)) :=
    Nat.lt_of_lt_of_le hpos_lt_first (Nat.mul_le_mul_right _ (by omega))
  simp only [Nat.zero_mul, Nat.zero_add, Nat.div_eq_of_lt hpos_lt_cycle, Nat.mod_eq_of_lt hpos_lt_cycle]
  unfold findDashaBucket
  simp only [Nat.zero_add, hpos_lt_first, decide_true, Bool.true_or, ↓reduceIte]
  have hlid : lordAtIndex (moon.nakshatraOf.val % 9 % 9) = lordAtIndex (moon.nakshatraOf.val % 9) := by
    simp [lordAtIndex]
  constructor
  · exact hlid
  · have hlord : lordAtIndex (moon.nakshatraOf.val % 9) = nakshatraLord moon.nakshatraOf := by
      simp [lordAtIndex, nakshatraLord]
    have hticks :
        mahadashaYears (lordAtIndex (moon.nakshatraOf.val % 9)) * (nakshatraArcsec * (86400 * basis.daysNum)) -
        mahadashaYears (lordAtIndex (moon.nakshatraOf.val % 9)) * (moon.val % nakshatraArcsec) * (86400 * basis.daysNum)
        = (mahadashaYears (nakshatraLord moon.nakshatraOf) * (nakshatraArcsec - moon.val % nakshatraArcsec)) * (86400 * basis.daysNum) := by
      rw [hlord, ← Nat.mul_assoc, ← Nat.sub_mul, ← Nat.mul_sub]
    rw [hticks]
    unfold birthBalanceYears
    dsimp only
    let A := mahadashaYears (nakshatraLord moon.nakshatraOf) * (nakshatraArcsec - moon.val % nakshatraArcsec)
    let tD := 86400 * basis.daysNum
    have heq1 := exactRat_reduce_equiv (A * tD) (nakshatraArcsec * tD) hyt
    have heq2 := exactRat_reduce_equiv A nakshatraArcsec hnak
    let r1 := ExactRat.reduce (A * tD) (nakshatraArcsec * tD) hyt
    let r2 := ExactRat.reduce A nakshatraArcsec hnak
    have hmul : (r1.num * r2.den) * (nakshatraArcsec * tD) = (r2.num * r1.den) * (nakshatraArcsec * tD) := by
      calc (r1.num * r2.den) * (nakshatraArcsec * tD)
          = (r1.num * (nakshatraArcsec * tD)) * r2.den := by rw [Nat.mul_right_comm]
        _ = ((A * tD) * r1.den) * r2.den := by rw [heq1]
        _ = (A * r2.den) * (r1.den * tD) := by
              simp only [Nat.mul_assoc, Nat.mul_left_comm, Nat.mul_comm]
        _ = (r2.num * nakshatraArcsec) * (r1.den * tD) := by rw [← heq2]
        _ = (r2.num * r1.den) * (nakshatraArcsec * tD) := by
              simp only [Nat.mul_assoc, Nat.mul_left_comm, Nat.mul_comm]
    exact Nat.eq_of_mul_eq_mul_right hyt hmul

/-- Boundary regression: at 0°00'00" Aries (start of Ashwini), birth lord is Ketu with full 7-year balance
    and MD/AD/PD at birth (`elapsedSeconds = 0`) is Ketu / Ketu / Ketu. -/
theorem ashwini_zero_start_balance :
    let m : Arcsec := ⟨0, by decide⟩
    let res := computeVimshottariAt m 0
    res.birthLord = .ketu ∧
    res.birthBalanceYears.num = 7 ∧
    res.birthBalanceYears.den = 1 ∧
    res.mahadasha = .ketu ∧
    res.antardasha = .ketu ∧
    res.pratyantardasha = .ketu := by decide

/-- Boundary regression: at 26°40'00" Aries (start of Krittika, matching BPHS Ch. 46 literal opening),
    birth lord is Sun with full 6-year balance. -/
theorem krittika_zero_start_balance :
    let m : Arcsec := ⟨96000, by decide⟩
    let res := computeVimshottariAt m 0
    res.birthLord = .sun ∧
    res.birthBalanceYears.num = 6 ∧
    res.birthBalanceYears.den = 1 ∧
    res.mahadasha = .sun ∧
    res.antardasha = .sun ∧
    res.pratyantardasha = .sun := by decide

end TheoryOfLight.Proofs.Timing