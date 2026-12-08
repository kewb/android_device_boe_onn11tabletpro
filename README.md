# TWRP device tree: onn. 11 Tablet Pro (BOE 100146660, `onn11TabletPro`)

TWRP 3.7.1 (twrp-14.1) for the onn. 11 Tablet Pro: Qualcomm SM6225 (`khaje`, platform `bengal`),
GKI 5.15 (android13-5.15), boot header v4, Virtual A/B with a separate `recovery_a/b` partition.
It is meant as a debugging and log-collection recovery.

## Status (tested on the device, 2026-12-08)

| | |
|---|---|
| Boots from `recovery_b` | yes |
| Display | yes (rotation 180, see below) |
| Touch | yes |
| adb (root) | yes, stays up; no key prompt (`ro.adb.secure=0`, recovery only) |
| Logical partitions from super | detected: system, system_ext, product, vendor, vendor_dlkm, system_dlkm, odm |
| `/persist`, `/metadata` | detected, mounted read-only on purpose |
| `/data` | **no**: FBE + metadata encryption (`wrappedkey_v0`, QTI KeyMint) not supported yet |
| MTP | off (adb only; see USB) |
| fastbootd / slot switching | no (needs a QTI boot-control HAL in recovery) |

## How the image works

The stock recovery images are boot header v4 with **no kernel** (`kernel_size: 0`), only a ramdisk.
On a recovery boot the bootloader takes the kernel from `boot_<slot>` and the first-stage ramdisk
from `vendor_boot_<slot>`, whose `modules.load.recovery` loads UFS, touch (`focaltech_fts`),
display (`msm_drm`, `boe_backlight`, `boe_bias_driver`) and charger drivers. This tree builds only
the ramdisk. `scripts/build.sh` repacks it the same way as stock: header v4, no os_version or
patch level, no AVB footer, LZ4-legacy ramdisk, 100 MiB.

`fastboot boot` cannot be used to try it: on a normal-mode boot this bootloader takes the ramdisk
from `init_boot`, so a boot image's ramdisk is ignored.

## Device-specific notes

- **SELinux.** Under the enforcing recovery policy TWRP cannot set its properties or create mount
  points, and aborts on `/etc/additional.fstab` in a 5-second restart loop with no UI. The policy
  also denies `init` `setenforce`. `sepolicy/recovery.te` therefore makes the `recovery` domain
  permissive. This policy exists only in the recovery ramdisk; Android is unaffected.
- **USB.** The GKI kernel has only configfs gadgets. TWRP's default `init.recovery.usb.rc` drives
  the legacy `android_usb` interface, and with MTP enabled TWRP switches to `mtp,adb`, for which
  recovery's `init.rc` has no configfs rule, so USB drops. MTP and the default USB rc are
  excluded; adb uses `init.rc`'s configfs rules.
- **Rotation.** The ft8206 panel is mounted 180° (DTBO: `qcom,mdss-dsi-panel-orientation = "180"`).
  TWRP's DRM backend does not apply it, and `TW_ROTATION` rotates only the picture, while
  `fts_ts` already reports upright touch coordinates: `TW_ROTATION := 180`, no touch flip.
- **Backlight** is `/sys/class/backlight/mp3314` in recovery (max 4095), not `panel0-backlight`.
- **Security patch** props follow the device's boot (2026-09-05) and vendor (2025-05-05) levels.
  KeyMint is bound to them; never set far-future values.
- **Build quirks (twrp-14.1).** lunch needs the release token (`twrp_onn11TabletPro-ap2a-eng`);
  `task_profiles.json` must be built before `recoveryimage`; TWRP's relink step leaves stale
  libraries in the recovery root on incremental builds, so the script clears the root each time.

## Debug helpers

`recovery/root/system/bin/onn11-lastlogs.sh` runs at boot and copies the previous boot's evidence
into `/tmp/onn11-logs`: pstore (if the RAM contents survived), `/proc/cmdline`, bootconfig,
boot-reason properties, the module list and dmesg. Logcat, `resetprop`, `magiskboot` and
`lptools` are included.

```sh
adb pull /tmp/onn11-logs
adb pull /tmp/recovery.log
adb shell dmesg > dmesg.txt
```

## Build

Sync the TWRP minimal manifest (about 50 GB):

```sh
mkdir -p ~/android/twrp && cd ~/android/twrp
repo init --depth=1 -u https://github.com/minimal-manifest-twrp/platform_manifest_twrp_aosp.git -b twrp-14.1 --git-lfs
repo sync -c --no-tags --no-clone-bundle -j4
```

Then, from this repository:

```sh
scripts/build.sh ~/android/twrp            # -> out/recovery_twrp.img, SHA256SUMS, INFO.txt
STOCK=/path/to/stock_recovery_b.img scripts/build.sh ~/android/twrp   # also compare with stock
```

The script copies this tree to `device/boe/onn11TabletPro` in the TWRP tree.

## Install

Back up the current recovery first (from Android, as root):

```sh
adb exec-out su -c "cat /dev/block/by-name/recovery_b" > recovery_b_backup.img
```

In the bootloader (check `fastboot getvar current-slot` and `snapshot-update-status` = `none`):

```sh
fastboot flash recovery_b out/recovery_twrp.img
fastboot reboot recovery
```

Rollback: `fastboot flash recovery_b recovery_b_backup.img`.

**Do not** use TWRP's *Install Recovery Ramdisk* or *Flash current TWRP*: both rewrite `boot`.
On this device `boot` carries a GKI kernel bound to the KeyMint boot patch level, and possibly a
Magisk ramdisk.

## Credits

[chickendrop89/device_xiaomi_unified-recovery](https://github.com/chickendrop89/device_xiaomi_unified-recovery)
(khaje, same image layout) was consulted for flag names only. No files were copied.
