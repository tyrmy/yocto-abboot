# A/B Boot System Testing Guide

This document provides instructions for testing the A/B boot system.

## Prerequisites

- QEMU or physical x86-64 hardware
- Built A/B boot image
- Serial console access (recommended)

## Building the Test Image

1. Set up the build environment:
```bash
./build-setup.sh
```

2. Build the image:
```bash
cd build
bitbake abboot-image
```

3. The image will be available at:
```
tmp/deploy/images/intel-corei7-64/abboot-image-intel-corei7-64.wic
```

## Testing with QEMU

### Basic Boot Test

```bash
# Navigate to the image directory
cd tmp/deploy/images/intel-corei7-64/

# Boot with QEMU
qemu-system-x86_64 \
    -drive file=abboot-image-intel-corei7-64.wic,format=raw,if=virtio \
    -m 2048 \
    -smp 2 \
    -netdev user,id=net0 \
    -device virtio-net-pci,netdev=net0 \
    -serial stdio \
    -display none
```

### Expected Boot Sequence

1. GRUB bootloader appears with A/B boot options
2. Select "A/B Boot System" (default)
3. Initramfs loads and displays A/B boot messages
4. System boots from Slot A (initial boot)
5. Login prompt appears

### Login

- Username: `root`
- Password: `root` (for testing only)

## A/B Boot Testing Procedures

### 1. Check Initial Boot Status

```bash
# Check current boot status
abboot-status

# Expected output shows Slot A active
```

### 2. Test Slot Switching

```bash
# Switch to Slot B (will reboot)
abboot-switch

# After reboot, check status
abboot-status
# Should show Slot B active
```

### 3. Test Update Process

```bash
# Create a test update package
mkdir -p /tmp/update
cd /tmp/update

# Copy current kernel and rootfs (for testing)
cp /boot/bzImage ./
dd if=/dev/disk/by-label/rootfs-a of=rootfs.ext4 bs=1M count=100

# Create update package
tar -czf update.tar.gz bzImage rootfs.ext4

# Perform update to inactive slot
abboot-update update.tar.gz

# Switch to updated slot
abboot-switch
```

### 4. Test Boot Failure Recovery

```bash
# Corrupt the active slot to test failover
# WARNING: This will make the current slot unbootable

# Get current active slot
ACTIVE_SLOT=$(abboot-status -q)

if [ "$ACTIVE_SLOT" = "0" ]; then
    ROOTFS_DEV="/dev/disk/by-label/rootfs-a"
else
    ROOTFS_DEV="/dev/disk/by-label/rootfs-b"
fi

# Corrupt the rootfs (BE CAREFUL!)
dd if=/dev/zero of=$ROOTFS_DEV bs=1M count=1

# Reboot - system should automatically failover to other slot
reboot
```

### 5. Test Boot Attempt Limiting

The system will try to boot from a slot up to 3 times before switching to the alternate slot.

```bash
# Check boot attempts
abboot-status | grep "Boot Attempts"

# The system automatically increments boot attempts on each boot
# After 3 failed attempts, it switches slots
```

## Physical Hardware Testing

### Installation to Physical Hardware

1. Write the image to a USB drive or SSD:
```bash
sudo dd if=abboot-image-intel-corei7-64.wic of=/dev/sdX bs=1M status=progress
sync
```

2. Boot from the device
3. Follow the same testing procedures as QEMU

### Serial Console Setup

For physical hardware, connect a serial cable and use:
```bash
screen /dev/ttyUSB0 115200
```

## Troubleshooting

### Boot Fails to Start

1. Check GRUB menu appears
2. Try "A/B Boot System (Debug)" option
3. Check serial console for error messages

### Initramfs Drops to Shell

1. Check partition labels: `ls /dev/disk/by-label/`
2. Manually mount boot control: `mount /dev/sda2 /mnt`
3. Check boot control file: `cat /mnt/boot_control`

### A/B Tools Don't Work

1. Check partitions exist: `lsblk`
2. Check boot control partition is mounted
3. Verify tools are installed: `which abboot-status`

### Update Fails

1. Check available space: `df -h`
2. Verify update package format
3. Check permissions (must run as root)

## Performance Testing

### Boot Time Measurement

```bash
# Check systemd boot time
systemd-analyze

# Check A/B boot overhead
systemd-analyze blame | grep abboot
```

### Partition Usage

```bash
# Check partition sizes and usage
lsblk
df -h

# Check A/B partition health
fsck -n /dev/disk/by-label/rootfs-a
fsck -n /dev/disk/by-label/rootfs-b
```

## Automated Testing

For automated testing, you can create scripts that:

1. Boot the system
2. Check A/B status
3. Perform updates
4. Test failover scenarios
5. Verify system integrity

Example test script:
```bash
#!/bin/bash
# Basic A/B boot test

set -e

echo "Testing A/B boot system..."

# Check initial status
abboot-status

# Test switch
abboot-switch -n  # Don't reboot automatically

echo "A/B boot test completed successfully"
```
