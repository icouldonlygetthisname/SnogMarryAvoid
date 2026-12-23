# SnogMarryAvoid

The user's own addon, for WoW Forever only (16001), MIT licence. Friends install it from GitHub Releases. README.md is the user-facing manual.

- Changes go in through PRs on `origin` (icouldonlygetthisname/SnogMarryAvoid).
- A release means: bump `## Version`, build `dist/SnogMarryAvoid-<version>.zip` (it must contain the `SnogMarryAvoid\` folder), and publish a GitHub release. The in-game "newer version" notice compares versions between guild and group members, so a forgotten version bump means nobody is told.
- On Forever, player names carry a surname. Read names from units keeping the surname (see commit `db4ad5d`).
- `tools/make_faces.lua` generates the face textures in `Media/`.
- Deploy to `_forever_\Interface\AddOns\SnogMarryAvoid`, leaving out the repo-only folders: `robocopy <repo> <AddOns\SnogMarryAvoid> /E /XD .git dist tools tests /XF .gitignore .gitattributes CLAUDE.md`.

## Checking changes

- `lua tests/run.lua` from the repo root runs the offline tests (`-v` shows the addon's chat output). They load SnogMarryAvoid.lua into fake clients with a stubbed API (`tests/harness.lua`) and cover sharing, guild rules, surnames, the version notice, /who and players leaving a guild. Frames, nameplates and tooltips aren't covered, so check those in game. Add a test file for each new behaviour and list it in `tests/run.lua`.
- The tests live in the repo because a scratchpad copy was lost in December 2026. Not yet rebuilt from that loss: review/three-strike cooldowns, reporter codes across alts, guild-claim corroboration, the consent popup.
- `luac -p SnogMarryAvoid.lua`, then LuaLS as described in `E:\VScode\CLAUDE.md`. Known LuaLS noise here: `RegionalUniqueNamesEnabled`, `RaidWarningUtil`, ScrollBox `param-type-mismatch`.

## Pitfalls

- `Accessible(nil)` is false. Test `v ~= nil and not Accessible(v)` when nil is a meaningful answer (for example "no guild").
- `GetGuildInfo(unit)` returning nil only means "no guild" for a visible unit. A far-away group member or a nameplate that has just appeared may not have its guild loaded yet.
- Auto-added guild entries count as untouched while the face is :( and the note is still `Auto: guild <name>`. Saving or quick-tagging keeps `auto`, so `auto` alone doesn't mean untouched.
