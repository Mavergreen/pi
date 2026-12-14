#!/bin/sh
# platform: host-agnostic -- shipyard's stage_standalone.sh and check-standalone-archive.sh run on any host
#   usage: build-standalone.sh ADDON-DIR VERSION OUT-DIR
#          The standalone archive, the release's primary form: OUT-DIR/pi-VERSION-macos-x86_64.tar.gz,
#          whose path it prints. It holds tree/ as committed at HEAD, the 10.9 addon and its addon-source-id
#          from ADDON-DIR (what build/build-addon.sh printed), share/pi/seed-version from components/pi/version,
#          and the LICENSE, NOTICE and README. Unpacked anywhere, it runs Pi over the node24, fd, rg,
#          computer-use-macosx and agent-command-shims pkgs it requires; build-pkg.sh derives the pkg from it.
set -eu
usage='usage: build-standalone.sh ADDON-DIR VERSION OUT-DIR'
[ $# -eq 3 ] || { echo "$usage" >&2; exit 2; }
A=$1; V=$2; OUTDIR=$3
REPO=$(cd "$(dirname "$0")/.." && pwd)
die() { echo "build-standalone: $*" >&2; exit 1; }
# spec: shipyard scripts/source-date-epoch.sh -- the archive's mtime is this repo's commit time
MAVERICKS_ROOT="${MAVERICKS_ROOT:-$REPO}"
export MAVERICKS_ROOT
. "$REPO/build/msc.sh"
for f in darwin-platform.node addon-source-id; do
  [ -f "$A/$f" ] || die "no $A/$f; run build/build-addon.sh"
done
SEED=$(tr -d ' \t\r\n' < "$REPO/components/pi/version")
[ -n "$SEED" ] || die "components/pi/version is empty"
work=$(mktemp -d "${TMPDIR:-/tmp}/pi-standalone.XXXXXX")
trap 'rm -rf "$work"' EXIT
ROOT=$work/root
T=$ROOT/usr/local/mavergreen/pi
install -d "$T" "$T/share/pi" "$T/share/doc/pi"
if command -v git >/dev/null 2>&1 && git -C "$REPO" rev-parse --git-dir >/dev/null 2>&1; then
  if [ -n "$(git -C "$REPO" status --porcelain -- tree)" ]; then
    echo "build-standalone: tree/ has uncommitted changes, which this archive leaves out (it stages tree/ as committed at HEAD)" >&2
  fi
  git -C "$REPO" archive -o "$work/tree.tar" HEAD tree
  tar -xf "$work/tree.tar" -C "$work"
  rm -f "$work/tree.tar"
  cp -Rp "$work/tree/." "$T/"
  rm -rf "$work/tree"
else
  echo "build-standalone: no git here; staging tree/ as it is on disk, tracked or not" >&2
  cp -Rp "$REPO/tree/." "$T/"
fi
install -m 0644 "$A/darwin-platform.node" "$A/addon-source-id" "$T/share/pi/"
printf '%s\n' "$SEED" > "$T/share/pi/seed-version"
chmod 0644 "$T/share/pi/seed-version"
install -m 0644 "$REPO/LICENSE" "$REPO/NOTICE" "$REPO/README.md" "$T/share/doc/pi/"
find "$ROOT" -name '._*' -delete
mkdir -p "$OUTDIR"
OUT=$OUTDIR/pi-$V-macos-x86_64.tar.gz
sh "$SHIPYARD/stage_standalone.sh" "$ROOT" pi "$V" x86_64 "$OUT" >&2
echo "$OUT"
