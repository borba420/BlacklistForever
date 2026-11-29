# Releases and CurseForge setup

The GitHub release workflow tests the addon and uses [BigWigs packager](https://github.com/BigWigsMods/packager) to publish an installable ZIP for Forever. `.pkgmeta` puts the addon in the `BlacklistForever` folder and excludes developer tools, test fixtures, and artwork source files. `Media/Emblem.tga` is included.

## CurseForge project

1. The project is **Blacklisted: Forever**, ID **1838938**, in the [CurseForge author dashboard](https://authors.curseforge.com/). Use the MIT license and Forever game version; use this repository for source and issues.
2. `CURSEFORGE_PROJECT_ID` is configured as `1838938` in this repository's Actions variables. The TOC also contains the matching `X-Curse-Project-ID`.
3. Generate an upload token in the [CurseForge API token settings](https://authors.curseforge.com/#/settings/api-tokens). Store it in **Actions → Secrets** as `CF_API_KEY`. Do not commit or paste the token into source files or chat.
4. For the next release, update `## Version` in `BlacklistForever.toc` and `CHANGELOG.md`, commit, and push a matching tag, for example `v0.4.3`.

The project ID is configured. Automatic CurseForge uploads additionally require the `CF_API_KEY` repository secret. Without a token the packager still publishes GitHub releases. Initial project/file approval remains controlled by CurseForge.

To upload the renamed 0.4.2 version manually, download its ZIP from GitHub Releases and submit it through the project's Files page. Once the upload token is configured, use the workflow for subsequent versions. The install folder and saved variables retain the `BlacklistForever` identity so existing saved data is preserved.

## Verification

Run locally:

```powershell
npx --yes luaparse BlacklistForever.lua > $null
npx --yes --package fengari-node-cli fengari tests/blacklist-smoke.lua
```

CI checks the explicit test-suite success line because Fengari can report a Lua exception without a nonzero process exit code. Release jobs also require the tag version to match the TOC.
