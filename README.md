# TWRP device tree: onn. 11 Tablet Pro (BOE 100146660, `onn11TabletPro`)

TWRP 3.7.1 (twrp-14.1) for the onn. 11 Tablet Pro: Qualcomm SM6225 (`khaje`, platform `bengal`),
GKI 5.15 (android13-5.15), boot header v4, Virtual A/B with a separate `recovery_a/b` partition.
It is meant as a debugging and log-collection recovery.

## Part of the onn11TabletPro project

| Repository | Branch | Contents |
|---|---|---|
| [android_manifest](https://github.com/kewb/android_manifest) | twrp-14.1 | local manifest for this TWRP build |
| [android_device_boe_onn11tabletpro](https://github.com/kewb/android_device_boe_onn11tabletpro) | twrp-14.1 | this TWRP device tree |
| [android_vendor_boe_onn11tabletpro](https://github.com/kewb/android_vendor_boe_onn11tabletpro) | lineage-23.2 | vendor tree |
| [android_kernel_boe_sm6225](https://github.com/kewb/android_kernel_boe_sm6225) | lineage-23.2 | kernel source |
| [onn11tabletpro_firmware_tools](https://github.com/kewb/onn11tabletpro_firmware_tools) | main | firmware tools |

The TWRP image carries no kernel: it boots with the kernel from `boot_<slot>`, so no kernel
source is owed for it.

## Status (tested on the device, 2026-12-08)

| | |
|---|---|
| Boots from `recovery_b` | yes |
| Display | yes (rotation 180, see below) |
| Touch | yes |
| adb (root) | yes, stays up; no key prompt (`ro.adb.secure=0`, recovery only) |
| Logical partitions from super | mount read-only: system, system_ext, product, vendor, vendor_dlkm, system_dlkm, odm and the ColorOS `my_*` partitions (product, engineering, stock, heytap, carrier, region, bigball, manifest) |
| `/persist`, `/metadata` | mount read-only on purpose |
| `/data` | **no**: FBE + metadata encryption (`wrappedkey_v0`, QTI KeyMint) not supported yet |
| Backup-only raw partitions | boot, init_boot, vendor_boot, recovery, dtbo, vbmeta(_system), misc, modem, dsp, bluetooth, EFS (modemst1/2, fsg, fsc) |
| logcat | yes (logd runs) |
| Battery | yes (health 2.1 HAL) |
| Boot control HAL | yes: QTI `android.hardware.boot@1.2` impl built from source (`Android.bp`) |
| fastbootd | yes: `adb reboot fastboot` or TWRP's fastboot button; `getvar` slot info verified |
| Slot switching | HAL in place; **not exercised** (a switch writes GPT attributes; slot a is unbootable) |
| MTP | off (adb only; see USB) |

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
- **Daemons from the ramdisk.** Files in the recovery ramdisk carry the `rootfs` label, so init's
  domain transitions for `logd`, `servicemanager`, `hwservicemanager` and `fastbootd` are denied
  (`entrypoint`). Those domains are permissive in `sepolicy/recovery.te` (recovery only).
  `servicemanager` and `hwservicemanager` are bootstrap binaries, so the ramdisk carries
  `system/bin/bootstrap/linker64 -> ../linker64`. A14 installs `hwservicemanager` in `system_ext`,
  which TWRP's relink list misses (`TW_RECOVERY_ADDITIONAL_RELINK_BINARY_FILES`). logd needs
  `task_profiles.json`, which TWRP ships only with crypto, so `device.mk` copies it.
- **VINTF.** `vintf/manifest.xml` becomes `/vendor/etc/vintf/manifest.xml` in the ramdisk and
  declares the boot HAL; without a base manifest libvintf ignores the fragment directory. With it,
  IHealth resolves to hwbinder, so `init.recovery.onn11.rc` starts `health-hal-2-1`.
- **fastbootd USB.** TWRP sets `sys.usb.config` to `none` and then the new mode back to back, so
  init.rc's teardown never matches and the old function stays bound. `init.recovery.onn11.rc`
  tears the gadget down and restarts the daemon on every adb/fastboot switch.
  `adb reboot fastboot` writes the bootloader message to `misc`, which `sepolicy/file_contexts`
  labels `misc_block_device` so init may write it.
- **Fstab.** `TW_SKIP_ADDITIONAL_FSTAB` keeps `recovery.fstab` authoritative; otherwise TWRP
  re-reads `/data` and `/metadata` from the vendor fstab and `/metadata` loses `ro`.
- **Slots.** Only slot b is populated (`slot-unbootable:a` = yes). Do not switch to slot a.
- **Backlight** is `/sys/class/backlight/mp3314` in recovery (max 4095), not `panel0-backlight`.
- **Security patch** props in this image: 2026-09-05 / vendor 2025-05-05. They do not matter
  while KeyMint is not run in recovery. For decryption they must equal what Android's KeyMint
  sees (on the ColorOS port: release 17, OS and vendor patch 2026-11-01 from `my_manifest`),
  never higher.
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

## Vendor blobs (decryption, work in progress)

`proprietary-files.txt` lists the QSEE, KeyMint and Gatekeeper files decryption will need.
`scripts/extract-files.sh` copies them from the device (root adb, read-only) into
`recovery/root/vendor/`, which is gitignored. Blobs are never committed:
`scripts/hooks/pre-commit` rejects ELF files and that path
(`ln -sf ../../scripts/hooks/pre-commit .git/hooks/pre-commit`).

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
