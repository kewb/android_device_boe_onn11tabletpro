#!/system/bin/sh
# Copy the previous boot's logs into /tmp/onn11-logs as soon as recovery starts,
# before anything can overwrite them. Pull with:  adb pull /tmp/onn11-logs
# Read-only on the device: it only reads pstore / sysfs / procfs and writes to tmpfs.
OUT=/tmp/onn11-logs
mkdir -p $OUT
cp -a /sys/fs/pstore/. $OUT/pstore/ 2>/dev/null
cat /proc/cmdline       > $OUT/cmdline.txt 2>/dev/null
cat /proc/bootconfig    > $OUT/bootconfig.txt 2>/dev/null
cat /proc/last_kmsg     > $OUT/last_kmsg.txt 2>/dev/null
cat /sys/kernel/boot_stats/* > $OUT/boot_stats.txt 2>/dev/null
cat /proc/modules       > $OUT/modules_recovery.txt 2>/dev/null
getprop | grep -E 'ro.boot|reboot|bootreason' > $OUT/bootprops.txt
dmesg > $OUT/dmesg_recovery_start.txt
ls -la /sys/fs/pstore > $OUT/pstore_ls.txt 2>&1
