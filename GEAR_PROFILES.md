# Elostirion Gear Profiles — v0.4.3 design

Status: proposed methodology; not yet implemented or validated.

## Goals
- Independently derived numerical profiles, not transformations of existing third-party scales.
- Solo Leveling, Dungeon and Raid modes, with optional character-specific adjustments.
- Preserve the existing comparison interface and saved settings where practical.
- Support 27 talent specializations, with separate Feral damage and tank roles (28 role profiles).

## Method
Use a role-specific baseline character and representative combat or healing scenario. Estimate marginal benefit of each stat in its native units; normalize to a meaningful primary stat. Solo Leveling balances kill speed, self-sufficiency, survival and downtime. Dungeon emphasizes role effectiveness, short encounters, multi-target performance, threat and between-pull resource recovery. Raid emphasizes sustained role output, encounter-specific survival and boss-level stat caps. Model distinct scenarios rather than applying arbitrary multipliers to a shared profile. Solo Leveling is the proposed default; players can select any mode independently of specialization. This yields 84 role/mode combinations. Treat hit and expertise caps as context-dependent, not unlimited linear benefits. Distinguish weapon DPS from attack power and avoid double-counting unified hit/crit aliases. Label estimates as provisional and document assumptions. Do not score unsupported item effects as zero-value upgrades without a warning.

## Initial mechanics references
- https://www.wowhead.com/classic/news/updated-character-panel-ui-in-wow-forever-explains-stats-in-detail-383013 — unified hit and crit, character panel stat explanations.
- https://www.icy-veins.com/wow-forever/news/class-power-and-enemy-hp-increased-in-massive-class-tuning-wow-forever-development-notes-november-2nd/ — class tuning; further tuning expected.
- https://wowforevertalents.com/talent-changes/ — client-derived talent comparison; verify against current game.
- https://teamoverpowered.com/forever/guides/class-changes/ — historical class mechanics context; verify current values.

## Acceptance criteria
Replace active legacy numerical tables only after independently deriving profiles. Verify all supported role IDs, stat aliases, weapon comparisons, profile migration, and representative upgrade cases. Test in the live client before release. Retain accurate historical attribution; do not imply historical commits have been relicensed.
