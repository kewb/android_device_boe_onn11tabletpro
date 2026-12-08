#!/bin/bash
# Build and package TWRP for the onn. 11 Tablet Pro.
#
#   scripts/build.sh [twrp_tree] [out_dir]
#     twrp_tree  synced twrp-14.1 minimal manifest (default ~/android/twrp)
#     out_dir    where recovery_twrp.img goes (default <repo>/out)
#   STOCK=<stock recovery.img>  optional: also compare the header with a stock recovery dump
#
# Host-only. Flashes nothing.
set -euo pipefail
DEV=$(cd "$(dirname "$0")/.." && pwd)
T=${1:-$HOME/android/twrp}
DEST=${2:-$DEV/out}    # not OUT: lunch overwrites $OUT
DEST=$(mkdir -p "$DEST" && cd "$DEST" && pwd)
STOCK=${STOCK:-}
PRODUCT_OUT=out/target/product/onn11TabletPro

# The product lookup does not follow symlinks: copy the tree in (without .git and out/).
mkdir -p "$T/device/boe/onn11TabletPro"
rsync -a --delete --exclude .git --exclude out "$DEV/" "$T/device/boe/onn11TabletPro/"

# Some build helpers call unversioned `python`; shim it instead of touching the host.
SHIM=$(mktemp -d)
ln -s "$(command -v python3)" "$SHIM/python"
export PATH=$SHIM:$PATH

cd "$T"
set +u
export ALLOW_MISSING_DEPENDENCIES=true LC_ALL=C
source build/envsetup.sh
lunch twrp_onn11TabletPro-ap2a-eng || { echo "lunch failed"; exit 1; }

# TWRP's relink step (bootable/recovery/prebuilt/Android.mk) copies system/lib64 libraries into
# the recovery root without depending on them, so incremental builds keep stale copies
# (libminuitwrp.so from a first build shipped in every later image). Rebuild the root each time.
rm -rf "$PRODUCT_OUT/recovery" "$PRODUCT_OUT/ramdisk-recovery."* "$PRODUCT_OUT/recovery.img" \
       "$PRODUCT_OUT/obj/PACKAGING/recovery_intermediates" \
       "$PRODUCT_OUT/obj/FAKE/twrp_ramdisk_intermediates"
find "$PRODUCT_OUT/obj" -maxdepth 3 -name '*relink*' -exec rm -rf {} + 2>/dev/null || true

# twrp_ramdisk copies system/etc/task_profiles.json without depending on it: build it first.
mka -j"$(nproc)" task_profiles.json || { echo "build failed"; exit 1; }
mka -j"$(nproc)" recoveryimage || { echo "build failed"; exit 1; }
set -u

P=$T/$PRODUCT_OUT
MKB=$T/system/tools/mkbootimg
rm -rf "$DEST/unpack" "$DEST/check"
python3 "$MKB/unpack_bootimg.py" --boot_img "$P/recovery.img" --out "$DEST/unpack" > "$DEST/built-header.txt"

# Repack like the stock recovery: header v4, no kernel, no os_version/os_patch_level,
# no AVB footer, padded to the 100 MiB partition.
python3 "$MKB/mkbootimg.py" --header_version 4 --ramdisk "$DEST/unpack/ramdisk" \
    --output "$DEST/recovery_twrp.img"
truncate -s 104857600 "$DEST/recovery_twrp.img"

python3 "$MKB/unpack_bootimg.py" --boot_img "$DEST/recovery_twrp.img" --out "$DEST/check" > "$DEST/final-header.txt"
grep -q 'kernel_size: 0' "$DEST/final-header.txt"
grep -q 'os patch level: None' "$DEST/final-header.txt"
grep -q 'boot image header version: 4' "$DEST/final-header.txt"
file "$DEST/check/ramdisk" | grep -q 'LZ4 compressed data (v0.1-v0.9)'
if [ -n "$STOCK" ]; then
  python3 "$MKB/unpack_bootimg.py" --boot_img "$STOCK" --out "$DEST/stock" > "$DEST/stock-header.txt"
  diff <(grep -v ramdisk "$DEST/stock-header.txt") <(grep -v ramdisk "$DEST/final-header.txt")
  rm -rf "$DEST/stock"
fi
rm -rf "$DEST/check" "$SHIM"

cd "$DEST"
sha256sum recovery_twrp.img > SHA256SUMS
{
  echo "TWRP for onn11TabletPro"
  echo "built:   $(date -u +%FT%TZ)"
  echo "device:  $(git -C "$DEV" describe --always --dirty 2>/dev/null || echo unknown)"
  echo "twrp:    $(git -C "$T/bootable/recovery" describe --always --tags 2>/dev/null) (bootable/recovery, twrp-14.1)"
  echo "image:   ramdisk-only, header v4; kernel from boot_<slot>, modules from vendor_boot_<slot>"
  [ -n "$STOCK" ] && echo "stock:   $STOCK sha256 $(sha256sum "$STOCK" | cut -d' ' -f1)"
  cat SHA256SUMS
} > INFO.txt
cat INFO.txt
