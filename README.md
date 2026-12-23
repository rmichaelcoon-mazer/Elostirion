# Evergreen

An adventurer's companion for WoW Forever.

Open settings with `/evergreen` or `/eg`, or use the minimap button.

## Installing and updating

Download [EvergreenUpdater.exe](https://github.com/rmichaelcoon-mazer/Elostirion/releases/latest/download/EvergreenUpdater.exe) once. Close WoW, open it and press **Update**. It finds WoW Forever, then installs Evergreen and QuestieDB, which Where Next needs. Open it again whenever there's an update.

Settings and bank counts are kept, including those saved when the addon was called Elostirion. The old Elostirion folder is moved out of AddOns. Characters coming from a version before 2.0 start with "Keep the normal WoW look" turned on.

A version newer than the newest release is never replaced unless you choose Reinstall under More options.

## Releasing

Run the "Package Evergreen" workflow. On `2.0-dev` it publishes a test version (`2.0.0-dev.N`) with Evergreen UI. On `main` it publishes a stable version (`2.0.0`) with Evergreen only, which is what the updater offers unless Development is chosen. The version comes from `Evergreen.toc`.

## License

GPLv3, see [LICENSE](LICENSE). Credits are in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
