# Releases and CurseForge setup

The GitHub release workflow tests the addon and uses [BigWigs packager](https://github.com/BigWigsMods/packager) to publish an installable ZIP for Forever. `.pkgmeta` puts the addon in the `BlacklistForever` folder and excludes developer tools, test fixtures, and artwork source files. `Media/Emblem.tga` is included.

## Connect CurseForge after creating the project

1. Create a World of Warcraft addon project named **Blacklist Forever** in the [CurseForge author dashboard](https://authors.curseforge.com/). Use the MIT license and Forever game version; use this repository for source and issues.
2. In this repository's **Settings → Secrets and variables → Actions → Variables**, add `CURSEFORGE_PROJECT_ID` with the project's numeric ID.
3. Generate an upload token in the [CurseForge API token settings](https://authors.curseforge.com/#/settings/api-tokens). Store it in **Actions → Secrets** as `CF_API_KEY`. Do not commit or paste the token into source files or chat.
4. For the next release, update `## Version` in `BlacklistForever.toc` and `CHANGELOG.md`, commit, and push a matching tag, for example `v0.4.2`.

Before configuration, the workflow passes project ID `0`, so it publishes only on GitHub. No CurseForge project has been created or connected yet. Configure the ID and token before pushing the next release tag. GitHub receives a generated `release.json` and ZIP; the workflow is not dependent on CurseForge to provide GitHub releases.

To upload the existing 0.4.1 version first, download its ZIP from GitHub Releases and submit it through the project's Files page after creating the project. Use the workflow for subsequent versions. Initial project/file approval remains controlled by CurseForge.

## Verification

Run locally:

```powershell
npx --yes luaparse BlacklistForever.lua > $null
npx --yes --package fengari-node-cli fengari tests/blacklist-smoke.lua
```

CI checks the explicit test-suite success line because Fengari can report a Lua exception without a nonzero process exit code. Release jobs also require the tag version to match the TOC.
