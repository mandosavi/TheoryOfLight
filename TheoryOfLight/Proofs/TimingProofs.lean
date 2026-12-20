import TheoryOfLight.Core.Basic
import TheoryOfLight.Rules.Vimshottari

/-!
# Vimshottari Timing Proofs (*BPHS*, Santhanam 1984, Ch. 46)

Kernel-verified invariants for the 9-planet, 120-year Vimshottari cycle.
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

end TheoryOfLight.Proofs.Timing
