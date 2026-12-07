# SnogMarryAvoid

The user's own addon, for WoW Forever only (16001), MIT licence. Friends install it from GitHub Releases. README.md is the user-facing manual.

- Changes go in through PRs on `origin` (icouldonlygetthisname/SnogMarryAvoid).
- A release means: bump `## Version`, build `dist/SnogMarryAvoid-<version>.zip` (it must contain the `SnogMarryAvoid\` folder), and publish a GitHub release. The in-game "newer version" notice compares versions between guild and group members, so a forgotten version bump means nobody is told.
- On Forever, player names carry a surname. Read names from units keeping the surname (see commit `db4ad5d`).
- `tools/make_faces.lua` generates the face textures in `Media/`.
- Deploy to `_forever_\Interface\AddOns\SnogMarryAvoid`.
