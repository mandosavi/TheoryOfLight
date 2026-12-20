import TheoryOfLight.Core.Basic
import TheoryOfLight.Core.Provenance
import TheoryOfLight.Core.Philosophy

/-!
# Chart Snapshot, Dasha, Transits & Query Types

Decouples continuous ephemeris computation (done outside Lean) from discrete,
exact rule verification inside Lean.
-/

namespace TheoryOfLight.Core

/-- Discrete natal chart snapshot with explicit metadata. -/
structure ChartSnapshot where
  chartId : String
  config : SchoolConfig
  lagna : Rashi
  positions : Graha → Rashi
  longitudes : Graha → Arcsec

/-- Helper extracting a classical planet's sign from a chart snapshot. -/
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

/-- Life-area query evaluated by the 4-layer analytical engine. -/
structure Query where
  id : String
  label : String
  primaryHouses : List Bhava
  karakas : List Graha
  purushartha : PurusharthaInput
  deriving Repr, DecidableEq, Inhabited

end TheoryOfLight.Core
