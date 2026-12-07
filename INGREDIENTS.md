# Build ingredients

Everything Mavergreen/pi (`dev.mavergreen.pi`, installed at `/usr/local/mavergreen/pi`) depends on, and how a change to it reaches a release.

Pi itself is never shipped: the launcher seeds it on the user's Mac into Pi's own managed-install tree. The package carries the launcher, a 10.9 build of Pi's native addon, the addon-source-id and the requires list.

## Runtime requires

Verified present before launch (`share/pi/requires`); a missing one fails with its release URL.

- node24
- fd
- rg

## Build ingredients

| Ingredient | Pinned in | Renovate | On a bump |
|---|---|---|---|
| Pi (`@earendil-works/pi-coding-agent`, npm), the upstream the launcher seeds | `UPSTREAM_VERSION` | ✅ custom manager, `npm` datasource on `@earendil-works/pi-coding-agent` | the push to `main` cuts `<new>-mavericks.1`; the nightly reconcile is the backstop |
| pi-tui tarball, derived: its native sources build the 10.9 addon | Pi's installer release manifest for `UPSTREAM_VERSION`, verified by npm `dist.integrity` | ✅ follows Pi: re-derived whenever `UPSTREAM_VERSION` moves | the addon-source-id is recomputed; a source change rebuilds the addon |
| MacOSX10.9 SDK, CMake modules, compat guard, packaging and signing scripts | `Mavergreen/shipyard@v1` | ✅ github-actions manager tracks the tag | `@v1` moves without the pin changing, so nothing repackages by itself |
| Sparkle, in the updater | shipyard's `fetch_sparkle_framework.sh`, pinned by hash there | ❌ untrackable here: shipyard owns that pin | follows shipyard |
| clang22, the compiler `build/build-addon.sh` builds Pi's 10.9 addon with | `components/clang22/version`, a `Mavergreen/clang-22` release tag, verified against that release's `SHA256SUMS` by `fetch_clang22.sh` | ✅ custom manager, `github-releases` with `-mavericks.N` versioning | the addon is rebuilt with it; `repackage-on-ingredient-bump.yml` dispatches a `-mavericks.N+1` |
| node24, CI only: the runtime `tests/smoke-mavericks.sh` loads the installed addon with in the 10.9 guest | `components/node24/version`, a `Mavergreen/nodejs-24` release tag | ✅ custom manager, `github-releases` with `-mavericks.N` versioning | CI tests against the new node24; nothing is shipped from it, so nothing republishes |
| fd and rg, CI only: installed in the 10.9 guest before pi, which requires them | `components/fd/version`, `components/rg/version`, `Mavergreen/fd` and `Mavergreen/rg` release tags | ✅ custom managers, `github-releases` with `-mavericks.N` versioning | CI installs the new one; nothing is shipped from it, so nothing republishes |

The pi-tui source the addon is built from follows `UPSTREAM_VERSION`, and the rest comes with shipyard. `components/clang22/version` pins the compiler that builds the shipped addon, so it is declared state: `repackage-on-ingredient-bump.yml` dispatches the release when a bump merges, and it publishes the rebuilt addon as `-mavericks.N+1`. `components/node24`, `fd` and `rg` pin only what CI tests with, so they stay out of the declared state. A packaging-only release is a `workflow_dispatch` with `repackage`.

## Versioning

- port

## Declared state

- upstream: UPSTREAM_VERSION
- clang22: components/clang22/version

## Trust

- trust: deviates: runs on node24 and inherits its bundled roots (QUEUE: pi trusts node24's bundled roots, not the keychain)

## Upstream release notes

Pi's notes for a version live at `https://github.com/earendil-works/pi/releases/tag/v<version>`; `build/upstream-release-notes-url.sh` prints that link.
