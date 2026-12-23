## 2.0.0-dev.56
- Add Where Next, the stone and gold look, a movable quest tracker and bag window, and one bag window with the reagent bag.
- Add Keep the normal WoW look. It starts on for new characters and for characters coming from a version before 2.0.
- The updater has one Update button for Evergreen and QuestieDB, never replaces a newer copy by itself, and brings over settings and bank counts saved under the name Elostirion.
- License Evergreen under the GPLv3, because Where Next uses quest lists from Questie.

## 2.0.0-dev.46
- Introduce shared 900 x 600 major windows, reorganize settings by player-facing categories, and restore regular quest filters after the class quest shortcut.

## 2.0.0-dev.45
- Simplify Quest Discovery header with grouped Filters dropdown, combined sort order selector and search clear X.

## 2.0.0-dev.44
- Add an independent Include repeatable quests filter, off by default, and arrange Quest Discovery filters in two rows.

## 2.0.0-dev.43
- Hide PvP quests in Quest Discovery by default, with a saved Include PvP quests checkbox.

## 2.0.0-dev.42
- Show a muted gold Zzz indicator above the replacement player frame while resting.

## 2.0.0-dev.41
- Show target buffs above and debuffs below the replacement target frame, and hunter pet buffs below its health bar. Use compact native aura icons with duration sweeps.

## 2.0.0-dev.40
- Mark elite, rare, rare elite and boss enemies beside nameplate levels and replacement target names.

## 2.0.0-dev.39
- Attach a clickable hunter pet health bar below the replacement player frame.

## 2.0.0-dev.38
- Add Mouse 4 and Mouse 5 to group frame click casting with normal, Shift, Ctrl and Alt bindings. New slots start unassigned.

## 2.0.0-dev.37
- Show a faction crest on the replacement player frame while flagged for PvP.

## 2.0.0-dev.36
- Prevent native coordinates from overlapping the square minimap money display. Restore the original coordinate visibility when returning to the round map.

## 2.0.0-dev.35
- Add live coordinates and character money to the square minimap. Keep the lower edge clear of the Evergreen button.

## 2.0.0-dev.34
- Add an optional square Evergreen minimap under Map. Retain native controls and use the original compass when rotation is enabled.

## 2.0.0-dev.33
- Use Philosopher Regular for everyday text across Evergreen and Evergreen UI. Keep headings and active tabs bold.

## 2.0.0-dev.32
- Style docked Readable chat tabs with rounded backgrounds and a brass selection underline. Use Philosopher for tab labels and chat messages.

## 2.0.0-dev.31
- Add Chat > Readable chat for docked tabs. Use a rounded dark background, 15-point text and a height based on 14 lines of the native chat font.

## 2.0.0-dev.30
- Add optional compact satchel and compass buttons under Inventory. Toggle all bags, check free slots and open the native menu and equipped bag controls.

## 2.0.0-dev.29
- Optional Evergreen quest tracker under Map. Group watched quests by quest log heading with saved collapse state, zone entry expansion and a dark scrolling panel.

## 2.0.0-dev.28
- Track Mark of the Wild, Gift of the Wild and Thorns from any caster on rounded party frames. Keep personal healing effects in their own slots.

## 2.0.0-dev.27
- Add an independently movable target replacement under Nameplates. Show current and maximum health and power on both standalone frames.

## 2.0.0-dev.26
- Fit smaller party buffs and dispel indicators inside the rounded party frame. Reduce minimum dark party row height to 74.

## 2.0.0-dev.25
- Add independent Hide target frame and Replace player frame options under Nameplates. Drag the replacement outside combat. Position and settings are saved per character.

## 2.0.0-dev.24
- Show five combo diamonds above the current enemy name when points are available. Keep personal debuffs above them and collapse the space at zero points.

## 2.0.0-dev.23
- Match enemy plates and dark party frames to the rounded Evergreen UI styling. The core addon renders these independently of the optional UI.

## 2.0.0-dev.22
- Move tracking and calendar controls into the minimap footer and keep the addon compartment clear of the quest tracker.

## 2.0.0-dev.21
- Enlarge the minimap and add zone, coordinates, money and free bag slots. Bags opens inventory. Menu toggles native shortcuts and equipped bags.

## 2.0.0-dev.20
- Space player and target frames farther apart and restore a dark backing with rounded corners.

## 2.0.0-dev.19
- Place slimmer player and target frames beside the stance buttons. Add a player combat label and event-driven target combo diamonds.

## 2.0.0-dev.18
- Move the native action containers under a secure visibility parent. Keep the menu and bag controls grouped in opposite corners. Add watched faction progress below XP.

## 2.0.0-dev.17
- Fix XP bar creation disabling the dock and restoring duplicate native bars.

## 2.0.0-dev.16
- Arrange 36 slots in two rows with a six-column block on the right. Move menus and bags to opposite corners, replace the native artwork and put XP under the buttons.

## 2.0.0-dev.15
- Always build three rows in dock mode, including action slots 49–60. Comparison mode retains two rows.
- Place target buffs closest to the frame, then personal debuffs and cast progress.

## 2.0.0-dev.14
- Hide the duplicate Blizzard target frame in dock mode. Add combo points, casts, buffs and personal debuffs above Evergreen's target panel.
- Raise both panels clear of the remaining native action row on two-row layouts.

## 2.0.0-dev.13
- Keep Cat actions on slots 73–84 when entering Prowl with bonus bar 1. Follow actual bonus bar changes.

## 2.0.0-dev.12
- Include the enabled bottom-right action row in the dock and slot check. Hide duplicate stance controls when all forms are represented.
- Leave room for coordinates above the minimap zone label.

## 2.0.0-dev.11
- Dock the action rows and player/target panels. Keep empty slots visible. Hide duplicate native action buttons and player frame during ordinary play.
- Return to native actions in special modes. /egui compare toggles the side-by-side layout. /egui bars still toggles the action interface.
- Remove additional minimap artwork and duplicate zone text when available.

## 2.0.0-dev.10
- Download the new EvergreenUpdater.exe once. Development installs now include Evergreen UI alongside Evergreen. Close WoW before installing and restart it afterward.
- Use /egui to enable the optional interface, then /egui bars for the preview. /egui check compares action slots.
- Restore previous now handles both managed folders.

## 2.0.0-dev.9 (development only)
- Add a form selector and Druid Prowl paging to the action preview.
- Resolve vehicle, possession, override and temporary pages from client APIs. Hide preview controls for unsupported modes.
- Compare current action slots with native bars using /egui check. Native bindings remain unchanged.

## 2.0.0-dev.8 (development only)
- Retire the embedded UI prototype. The optional EvergreenUI companion owns /egui and supports /egui bars for a separate action preview. Native hotkeys remain active.

## 1.0.3
- Restore secure targeting button remapping while retaining the general secure action template.

## 1.0.2
- Use Blizzard's general secure action button template for frame clicks to address targeting and unit menu failures.

## 1.0.1
- Simplify secure group-frame targeting bindings and disable implicit self/focus cast modifiers on those frames.
- Increase default dark party width to 260 and raid width to 200; migrate unchanged old defaults once.

## 1.0.0
- Rename Elostirion to Evergreen, including saved variables and updater.
- Enable quest sparkles by default; group frames and nameplates opt-in.
- Preserve existing functionality and move the legacy installation outside AddOns during upgrade.

## 0.7.1
- Remove the enemy nameplate module and its settings; leave nameplates to dedicated addons.
- Preserve healing frames, inventory, map and Quest Discovery.

## 0.7.0.1
- Remove restricted native aura measurement and reparenting. Fall back to native nameplate layout with threat and health labels.

## 0.7.0
- Rebuild enemy plates with independent health, identity, threat, cast and native aura updates.
- Preserve native aura artwork and sweep; suppress countdown numbers using the native aura lifecycle.
- Restore native plates if required aura holder or health display cannot be preserved.

## 0.6.7.3
- Hide native nameplate aura countdown numbers where accessible; retain radial sweep.

## 0.6.7.1
- Remove custom enemy aura layer pending native aura layout verification; move targeting text beyond native level badge.

## 0.6.7
- Enlarge native enemy plates; add tank target and personal aggro labels where readable.
- Hide friendly nameplates while module enabled; add personal debuff icons with separate countdowns.
- Preserve native health and cast bars.

## 0.6.6.3
- Remove experimental periodic healing forecast and diagnostics. Retain native direct-heal prediction, aura countdowns and dispel indicators.

## 0.6.6.2
- Request spell data and resolve personal HoT casts using readable cast targets or mouseover.

## 0.6.6
- Experimental personal Rejuvenation and Regrowth forecast from readable spell descriptions and successful casts.
- Letter-based dispel indicators and separate HoT countdowns.

## 0.6.5
- Remember character-specific discovery locations, levels, filters, sorting, collapsed sections and window position.

## 0.6.4
- Replace detail navigation buttons with clickable coordinate and quest text; retain Back navigation.

## 0.6.3.1
- Restrict dungeon menu to Classic and Forever candidates and split into short alphabetical submenus.

## 0.6.3
- Add dungeon selection and match quests by category, starters, finishers and objective sources, including Forever dungeon categories without map IDs.

## 0.6.2
- Rebuild threat plates as native nameplate enhancements, retaining native names, health bars, levels and cast bars. Add health and threat percentages and tapped-mob coloring.

## 0.6.1.1
- Correct level shortcut button positions in compact toolbar.

## 0.6.1
- Compact toolbar and enlarge both quest panes.
- Search quest names, starters and objectives; sort by level, name or XP within availability groups.

## 0.6.0.2
- Replace problematic background artwork with solid warm brown surfaces, cream text and bronze trim.

## 0.6.0.1
- Crop parchment texture to its filled region, adjust dark surfaces, remove text shadows and improve reading typography.

## 0.6.0
- Restyle Quest Discovery with warm dark index, parchment reading pane, bronze borders and ink-colored text. Existing controls and navigation retained.

## 0.5.11
- Navigate related quests outside active filters using detail-pane buttons and Back history.

## 0.5.10
- Add clickable location buttons below quest details and a temporary gold map marker.

## 0.5.9.1
- Display Forever QuestieDB base XP for quests before acceptance, preferring live client XP for accepted quests when available.
- Label reference XP as base XP; do not assume server-specific level reductions.

## 0.5.9
- Add quest objective text, target locations and item sources to selected quest details.
- Organize details into labeled sections and show XP for accepted quests when available from the client.

## 0.5.8.1
- Parent map reference panel to the world map and synchronize its frame strata and level.
- Use normal window strata and raise Quest Discovery on opening or mouse interaction.

## 0.5.8
- Replace expandable quest rows with a two-pane quest browser and independently scrolling details.
- Preserve filters, section collapse and selection across refreshes where possible.

## 0.5.7
- Select multiple zones across continent submenus in Quest Discovery.
- Retain automatic current-zone and all-zone modes; show selected-zone count and names in a tooltip.

## 0.5.6.3
- Snapshot profession ranks once per discovery refresh and retry after opening; refresh on supported skill events.

## 0.5.6.2
- Explain unresolved prerequisite conditions and conflicting quest status.
- Recognize absent professions when the profession enumeration API is available.

## 0.5.6.1
- Interpret profession, reputation and required item conditions using available character APIs.
- Describe parent and breadcrumb relationships in plain language.
- Remove repetitive availability disclaimers; add a help tooltip.

## 0.5.6
- Enable conservative Solo only filtering using dungeon areas, NPC ranks, item sources, objectives and unfinished prerequisites.
- Exclude uncertain suitability when Solo only is enabled; show suitability notes in expanded details.
- Completed prerequisites are ignored; accepted prerequisites are evaluated for remaining group obstacles approximately.

## 0.5.5.2
- Suppress native nameplate health and name visuals while custom threat plates are active; restore original alpha on removal, disable or update failure. Preserve native cast bars and targeting frames.

## 0.5.5.1
- Show prerequisite quest levels and accepted status; stop tracing earlier prerequisites once an accepted quest is reached.
- Show ready-to-turn-in status when supported by the client.

## 0.5.5
- Replace All zones checkbox with current, all, or specific zone dropdown grouped by parent map.
- Resolve unmapped NPC locations using QuestieDB zone identifiers where available; apply map overrides.
- Clarify item-started quest wording.

## 0.5.4.1
- Improve expanded quest spacing, remove repeated titles and quest IDs, and clarify single prerequisites.
- Show item starter acquisition sources from QuestieDB, including NPC drops, objects, vendors, containers and quest rewards where recorded.
- Group/solo classification remains deferred; elite/boss source labels are advisory.

## 0.5.4
- Add estimated availability sections, locked quest toggle, and prerequisite explanations with starter locations where known.
- Solo-only remains disabled pending reliable group classification. Availability is not server verified.

## 0.5.3
- Quest Discovery filters by character race/class and starter zone, with independent accepted/completed and all-zone toggles.
- Requires QuestieDB contract 4. Prerequisites remain unchecked.

# Changelog

## 0.4.3 (development preview)

- Original heuristic gear profiles for 28 roles and three playstyles.
- Playstyle selection defaults to Solo Leveling.
- Legacy stat table removed from active source.
- Pending live-client validation.

## 0.4.2

Initial repository baseline: inventory conveniences, equipment evaluation, map reference, group frames and threat plates.

## Planned

- Known recipe indicators and quest object sparkles.
- Travel landmarks and flight countdown.
- Unlearned recipe display.

## 0.4.4
- Known recipe tooltip indicator using native learned status.
- Optional native object highlight mode (experimental; client support required).

## 0.4.5
- Optional world map landmark overlays for flight masters, dungeon entrances and transport departures using native client map APIs.
- Coverage depends on available client data; undiscovered flight paths and transport markers are not guaranteed.

## 0.4.6
- Add provisional Barrens landmark fallback and suppress nearby same-category duplicate pins.

## 0.4.7
- Render reference pins before native API queries; add /elomap diagnostics and canvas lookup fallback.

## 0.4.8
- Original Blizzard map provider test, native atlas detection, and client landmark API diagnostics.

## 0.4.9
- Remove experimental travel landmark overlays, settings and /elomap diagnostics; restore the original zone reference map.
- Preserve all other modules.

## 0.5.0
- Standalone Quest Discovery interface preview with explicitly labeled sample data, level filters, expandable sections and quest chain details.
- Open with /eloquests or right-click the minimap icon. QuestieDB integration is not yet implemented.

## 0.5.1
- Fix missing Discovery.lua in installation ZIP; validate and package Lua files listed in the TOC automatically.

## 0.5.2
- Live QuestieDB contract 1 discovery preview; level filtering and starter names. Eligibility and geography pending.
- Optional QuestieDB dependency and independent Forever package installation in updater.
