#!/bin/bash
# Copy the blobs in proprietary-files.txt from the device into recovery/root.
# Read-only on the device. Needs a rooted adb shell (su) or adb root.
#   scripts/extract-files.sh [adb-serial]
# Output (recovery/root/vendor) is gitignored: never commit it.
set -euo pipefail
cd "$(dirname "$0")/.."
ADB=${ADB:-adb}
[ -n "${1:-}" ] && ADB="$ADB -s $1"
DEST=recovery/root
TMP=/data/local/tmp/onn11-blobs
LIST=$(grep -vE '^\s*(#|$)' proprietary-files.txt)
$ADB shell "su -c 'rm -rf $TMP && mkdir -p $TMP'"
for f in $LIST; do
  $ADB shell "su -c 'mkdir -p $TMP/$(dirname "$f") && cp -p /$f $TMP/$f && chmod 644 $TMP/$f'"
done
$ADB shell "su -c 'chmod -R a+rX $TMP'"
for f in $LIST; do
  mkdir -p "$DEST/$(dirname "$f")"
  $ADB pull "$TMP/$f" "$DEST/$f" >/dev/null
  case "$f" in */bin/*) chmod 755 "$DEST/$f";; *) chmod 644 "$DEST/$f";; esac
done
$ADB shell "su -c 'rm -rf $TMP'"
echo "extracted $(echo "$LIST" | wc -l) files into $DEST"
