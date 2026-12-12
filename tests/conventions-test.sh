#!/bin/sh
# platform: host-agnostic
set -eu
# platform: 10.9 without the Command Line Tools (the on-mavericks guest) has only a stub git, and the gate reads the tree with git ls-files
git --version >/dev/null 2>&1 || { echo "conventions-test: no working git here; the family gate needs one" >&2; exit 77; }
. "$(dirname "$0")/../build/msc.sh"
cd "$(dirname "$0")/.."
fails=0
ok()  { printf 'ok: %s\n' "$1"; }
bad() { printf 'FAIL: %s\n' "$1" >&2; fails=1; }

if sh "$SHIPYARD_SCRIPTS/check-family-conventions.sh"; then ok "family gate exits 0"; else bad "family gate exits 0"; fi

# spec: INGREDIENTS.md "Versioning" -- self-upstream-date: UPSTREAM_VERSION is the release intent's date; Pi's pin is its own
case "$(cat UPSTREAM_VERSION)" in
  [0-9][0-9][0-9][0-9][0-1][0-9][0-3][0-9]) ok "UPSTREAM_VERSION is a YYYYMMDD date" ;;
  *) bad "UPSTREAM_VERSION is a YYYYMMDD date" ;;
esac
case "$(cat components/pi/version)" in
  ''|*[!0-9.]*|.*|*.|*..*) bad "components/pi/version is a bare dotted version" ;;
  *.*.*) ok "components/pi/version is a bare dotted version" ;;
  *) bad "components/pi/version is a bare dotted version" ;;
esac
grep -q '^- self-upstream-date$' INGREDIENTS.md && ok "INGREDIENTS declares self-upstream-date" || bad "INGREDIENTS declares self-upstream-date"
grep -q '^- pi: components/pi/version$' INGREDIENTS.md && ok "INGREDIENTS declares the Pi pin as state" || bad "INGREDIENTS declares the Pi pin as state"
cmp -s build/msc.sh "$SHIPYARD_SCRIPTS/templates/msc.sh" && ok "msc.sh matches the template" || bad "msc.sh matches the template"
grep -q '^- upstream: UPSTREAM_VERSION$' INGREDIENTS.md && ok "INGREDIENTS declares upstream state" || bad "INGREDIENTS declares upstream state"
if node -e '
const c = JSON.parse(require("fs").readFileSync(".github/renovate.json", "utf8"));
const m = (c.customManagers || []).filter((x) => x.depNameTemplate === "@earendil-works/pi-coding-agent");
if (m.length !== 1) { console.error("want one manager for @earendil-works/pi-coding-agent, found " + m.length); process.exit(1); }
if (m[0].datasourceTemplate !== "npm") { console.error("its datasource is " + m[0].datasourceTemplate + ", not npm"); process.exit(1); }
if (JSON.stringify(m[0].managerFilePatterns) !== JSON.stringify(["/^components/pi/version$/"])) { console.error("it does not watch components/pi/version alone"); process.exit(1); }
'; then ok "renovate tracks Pi on npm, in components/pi/version"; else bad "renovate tracks Pi on npm, in components/pi/version"; fi
printf 'platform\nspec\n' | cmp -s - comment-reasons && ok "comment-reasons" || bad "comment-reasons"
exit "$fails"
