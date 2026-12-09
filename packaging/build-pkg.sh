#!/bin/sh
# platform: host-agnostic
#   usage: build-pkg.sh BUILD-DIR ADDON-DIR VERSION OUT.pkg
#          Builds the standalone archive with build-standalone.sh, beside OUT.pkg, then derives the pkg from
#          it: shipyard's stage_pkg_from_archive.sh checks it and stages its tree under /usr/local/mavergreen/pi,
#          and BUILD-DIR's updater, the manifest and the install scripts join it in a 10.9.5-floored
#          product archive.
set -eu
usage='usage: build-pkg.sh BUILD-DIR ADDON-DIR VERSION OUT.pkg'
[ $# -eq 4 ] || { echo "$usage" >&2; exit 2; }
B=$1; A=$2; V=$3; OUT=$4
REPO=$(cd "$(dirname "$0")/.." && pwd)
die() { echo "build-pkg: $*" >&2; exit 1; }
. "$REPO/build/msc.sh"
MAVERICKS_ROOT="$REPO"
export MAVERICKS_ROOT
APPREL=$(sh "$SHIPYARD/product-name.sh" updater-app pi) || die "pi has no updater in shipyard's scripts/product-names"
APP="$B/${APPREL##*/}"
[ -d "$APP" ] || die "no updater at $APP; configure with -DPI_BUILD_UPDATER=ON"
for f in darwin-platform.node addon-source-id; do
  [ -f "$A/$f" ] || die "no $A/$f; run build/build-addon.sh"
done
work=$(mktemp -d "${TMPDIR:-/tmp}/pi-pkg.XXXXXX")
trap 'rm -rf "$work"' EXIT
ROOT=$work/root
mkdir -p "$ROOT"
# spec: SKILL.md "Standalone archive" -- archive first, and the pkg derived from it, beside it in OUT's directory
SA=$(sh "$REPO/packaging/build-standalone.sh" "$A" "$V" "$(dirname "$OUT")") || die "could not build the standalone archive"
set --
while read -r short _url || [ -n "$short" ]; do
  [ -n "$short" ] || continue
  set -- "$@" --requires "$short"
done < "$REPO/tree/share/pi/requires"
sh "$SHIPYARD/stage_pkg_from_archive.sh" --repo "$REPO" "$@" "$SA" "$REPO/packaging/pi.standalone-bundled" "$ROOT" >&2
sh "$SHIPYARD/stage_product.sh" --stage "$ROOT" --product pi --name "Mavericks Pi" \
  --version "$V" "$@" --scripts-out "$work/scripts" --updater-app "$APP" \
  --preinstall-hook "$REPO/packaging/preinstall-hook.sh"
sh "$SHIPYARD/build_component_pkg.sh" --root "$ROOT" --identifier dev.mavergreen.pi \
  --version "$V" --install-location / --scripts "$work/scripts" --out "$work/pi-component.pkg" >&2
mkdir -p "$(dirname "$OUT")"
sh "$SHIPYARD/set_install_floor.sh" --identifier dev.mavergreen.pi --title "Pi for Mavericks" \
  --component "$work/pi-component.pkg" --out "$OUT" --require-scripts --host-arch x86_64 >&2
echo "built $OUT"
