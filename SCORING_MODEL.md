# Original scoring model (draft)

These are proposed design objectives, not simulated or validated stat weights. No third-party weight tables are used in this proposal.

| Role | Mode | Performance | Survival | Resource efficiency |
|---|---|---:|---:|---:|
| DPS | Solo | 60 | 25 | 15 |
| DPS | Dungeon | 80 | 10 | 10 |
| DPS | Raid | 90 | 5 | 5 |
| Tank | Solo | 55 | 35 | 10 |
| Tank | Dungeon | 45 | 45 | 10 |
| Tank | Raid | 25 | 70 | 5 |
| Healer | Solo | 60 | 15 | 25 |
| Healer | Dungeon | 60 | 10 | 30 |
| Healer | Raid | 65 | 5 | 30 |

Solo healer performance means damage, not healing throughput. Tank performance means threat in groups and damage solo. For each scenario, calculate dimensionless marginal changes in performance, survival and resource efficiency relative to a representative baseline, combine using objective coefficients, then normalize to a relevant primary stat. Resource-free or resource-insensitive scenarios must redistribute or explicitly omit the resource objective. Do not double-count resource effects already reflected in performance. These coefficients are subjective and need playtesting.

## Mechanics sources
- https://foreverdb.net/stats — client-derived stat conversions.
- https://foreverdb.net/sim — client-derived ability and rating mechanics.
- https://swingtimer.com/wow-forever/attack-power-per-strength/ — independent character-sheet conversion checks.
- https://www.warcrafttavern.com/forever/guides/stats/ — general stat mechanics.

Known conversion discrepancies: stamina health conversion and boss hit caps vary by source/date; verify against current client and hotfix notes before implementation. Rating units must match GetItemStats, and unified aliases must not be counted twice.

## Next
Define representative character baselines and rotations for all 28 roles, derive marginal stat effects for all three modes, validate and then replace legacy Weights.lua. This document does not replace the active weights.

## v0.4.3 implementation
GearModels.lua implements a provisional heuristic generator using shared archetype weights, role overrides and mode adjustments. It does not yet implement the marginal-effect simulation described above. Review these inputs after balance patches; validate in-game before release.
