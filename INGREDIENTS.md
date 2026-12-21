# Build ingredients

Everything Mavergreen/pi (`dev.mavergreen.pi`, installed at `/usr/local/mavergreen/pi`) depends on, and how a change to it reaches a release.

This product is **its own upstream**: nothing external releases it.

Pi itself is never shipped: the launcher seeds it on the user's Mac into Pi's own managed-install tree. The package carries the launcher, a 10.9 build of Pi's native addon, the addon-source-id and the requires list.

## Runtime requires

Verified present before launch (`share/pi/requires`); a missing one fails with its release URL.

- node24
- fd
- rg
- computer-use-macosx: Pi's MCP server for driving the Mac. The launcher loads `share/pi/computer-use-macosx.js`, an extension that registers it for each session (as claude-code passes `--mcp-config`), so nothing is written to the user's files; an `mcp.json` entry of that name takes precedence, which is how a user turns it off.
- agent-command-shims: the GNU-style commands Pi's agent expects on 10.9 (`sed -i`, `head -n -1`, `timeout`). The launcher loads `share/pi/agent-command-shims.js`, an extension that starts every bash tool command by sourcing the shims' own `share/agent-command-shims/env.sh` (shared with the family's other agents; hence the floor, 20261214.2, its first release), which puts their `bin` first on PATH once, after the tool shell's own startup, so path_helper and dotfiles cannot reorder it; nothing else gets them on PATH. Deviation, decided by the maintainer on 2026-12-14 because pi has no users yet: the require is hard from the first release, so an existing pkg install's Sparkle update is refused until the shims are installed (`install.sh` installs both), against the shims design's anti-goal (`mavergreen-claude-code` `.superpowers/specs/2026-12-13-shims-product-design.md`).

## Build ingredients

| Ingredient | Pinned in | Renovate | On a bump |
|---|---|---|---|
| our own source (own upstream) | `UPSTREAM_VERSION`: the declared release intent, `YYYYMMDD`, bumped by hand | ❌ untrackable: nothing external releases it | bumping it on `main` is the decision to release |
| Pi (`@earendil-works/pi-coding-agent`, npm), the version a fresh install seeds; Pi then updates itself | `components/pi/version` | ✅ custom manager, `npm` datasource on `@earendil-works/pi-coding-agent` | declared state: the push to `main` publishes `YYYYMMDD.N+1`, keeping the date; the nightly reconcile is the backstop |
| pi-tui tarball, derived: its native sources build the 10.9 addon | Pi's installer release manifest for `components/pi/version`, verified by npm `dist.integrity` | ✅ follows Pi: re-derived whenever `components/pi/version` moves | the addon-source-id is recomputed; a source change rebuilds the addon |
| MacOSX10.9 SDK, CMake modules, compat guard, packaging and signing scripts | `Mavergreen/shipyard@v1` | ✅ github-actions manager tracks the tag | `@v1` moves without the pin changing, so nothing repackages by itself |
| Sparkle, in the updater | shipyard's `fetch_sparkle_framework.sh`, pinned by hash there | ❌ untrackable here: shipyard owns that pin | follows shipyard |
| clang22, the compiler `build/build-addon.sh` builds Pi's 10.9 addon with | `components/clang22/version`, a `Mavergreen/clang-22` release tag, verified against that release's `SHA256SUMS` by `fetch_clang22.sh` | ✅ custom manager, `github-releases` with `-mavericks.N` versioning | the addon is rebuilt with it; the push that bumps it publishes `YYYYMMDD.N+1` |
| node24, CI only: the runtime `tests/smoke-mavericks.sh` loads the installed addon with in the 10.9 guest | `components/node24/version`, a `Mavergreen/nodejs-24` release tag | ✅ custom manager, `github-releases` with `-mavericks.N` versioning | CI tests against the new node24; nothing is shipped from it, so nothing republishes |
| fd, rg, computer-use-macosx and agent-command-shims, CI only: installed in the 10.9 guest before pi, which requires them | `components/fd/version`, `components/rg/version`, `components/computer-use-macosx/version`, `components/agent-command-shims/version`, their `Mavergreen/` release tags | ✅ custom managers, `github-releases` with `-mavericks.N` versioning (computer-use-macosx's dated `YYYYMMDD.N`) | CI installs the new one; nothing is shipped from it, so nothing republishes |

The pi-tui source the addon is built from follows `components/pi/version`, and the rest comes with shipyard. `components/pi/version` and `components/clang22/version` change what ships (the seed and the addon), so they are declared state: the push that merges a bump publishes `YYYYMMDD.N+1` (shipyard's `release-decision.sh`). `components/node24`, `fd`, `rg`, `computer-use-macosx` and `agent-command-shims` pin only what CI tests with, so they stay out of the declared state. A packaging-only release is a `workflow_dispatch` with `repackage`.

## Versioning

- self-upstream-date

The date comes from the newest own-code commit through shipyard's `release-version.sh`; ingredient-only releases, a Pi or clang22 bump included, keep that date and advance N. The package carries a launcher, not Pi: a user's Pi updates itself past the seed, so a version that named Pi's would describe the seed and nothing they run (claude-code, codex-cli and antigravity-cli version the same way).

## Declared state

- upstream: UPSTREAM_VERSION
- pi: components/pi/version
- clang22: components/clang22/version

## Trust

- trust: deviates: QUEUE 286: runs on node24, whose TLS now trusts openssl35's keychain union, but ca-certs' consumer table has yet to pass through node24 (pi QUEUE: pi trusts node24's bundled roots, not the keychain)

## Upstream release notes

No upstream release notes: this repo is its own upstream; Pi's own notes, at `https://github.com/earendil-works/pi/releases`, are for the Pi a user runs, which updates itself apart from our releases.

## Conformance deviations

- unpinned:packaging/install.sh: the shared launcher prints the latest installer command for an account with no install. It fetches nothing itself. Reconsider if the README pins the install command.
- unpinned:tests/readme-test.sh: it asserts that the README gives the end-user install one-liner, which installs the newest release by design; the test fetches nothing. Reconsider if the README's install command ever pins a version.
