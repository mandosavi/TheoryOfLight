import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Provenance
import TheoryOfLight.Core.Philosophy

/-!
# Chart Snapshot, Dasha, Transits & Query Types

Decouples continuous ephemeris computation (done outside Lean) from discrete,
exact rule verification inside Lean.

Single source of truth: only exact `Arcsec` longitudes are stored; `lagna` and
`positions` are derived via `Arcsec.rashiOf`, making contradictory
`(longitude, sign)` states unrepresentable.
-/

namespace TheoryOfLight.Core

/-- Discrete natal chart snapshot with explicit metadata and single-source longitudes. -/
structure ChartSnapshot where
  chartId : String
  config : SchoolConfig
  lagnaLon : Arcsec
  longitudes : Graha → Arcsec

/-- Derived Lagna sign guaranteed consistent with `lagnaLon`. -/
def ChartSnapshot.lagna (c : ChartSnapshot) : Rashi :=
  c.lagnaLon.rashiOf

/-- Derived planet sign guaranteed consistent with `longitudes`. -/
def ChartSnapshot.positions (c : ChartSnapshot) (g : Graha) : Rashi :=
  (c.longitudes g).rashiOf

/-- Helper extracting a classical contributor's sign from a chart snapshot. -/
def ChartSnapshot.contributorSign (c : ChartSnapshot) : Contributor → Rashi
  | .planet g => c.positions g.toGraha
  | .lagna    => c.lagna

/-- Active Vimshottari Dasha chain at the time of evaluation. -/
structure DashaState where
  mahadasha : Graha
  antardasha : Graha
  pratyantardasha : Option Graha := none
  deriving Repr, DecidableEq, Inhabited

/-- Slow-moving transit snapshot (*Gochara*) at the time of evaluation. -/
structure TransitSnapshot where
  saturn : Rashi
  jupiter : Rashi
  rahu : Rashi
  ketu : Rashi
  deriving Repr, DecidableEq, Inhabited

/-- Life-area query evaluated by the 4-layer analytical engine.
    - `primaryHouses`: supporting blueprint houses used for Layer 1 (`Potential`) & Layer 2 (`Strength`).
    - `focalHouse`: optional single focal house used for sharp timing (e.g., `H7` for marriage, `H10` for career)
      when the active lineage enables `useFocalHouseForTiming`. -/
structure Query where
  id : String
  label : String
  primaryHouses : List Bhava
  karakas : List Graha
  purushartha : PurusharthaInput
  focalHouse : Option Bhava := none
  deriving Repr, DecidableEq, Inhabited

/-- Houses inspected by Layer 3 (`Timing`) given whether focal-house narrowing is enabled. -/
def Query.timingHouses (q : Query) (useFocal : Bool) : List Bhava :=
  if useFocal then
    match q.focalHouse with
    | some fh => [fh]
    | none    => q.primaryHouses
  else
    q.primaryHouses

end TheoryOfLight.Core
