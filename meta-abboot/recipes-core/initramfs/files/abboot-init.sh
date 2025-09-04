#!/bin/sh
#
# A/B Boot Selection Logic
#
# This script reads the boot control partition and determines which slot to boot
#

BOOT_CONTROL_DEV="/dev/disk/by-label/boot-control"
BOOT_CONTROL_MOUNT="/mnt/boot-control"
BOOT_CONTROL_FILE="$BOOT_CONTROL_MOUNT/boot_control"

# Fallback devices if labels don't work
BOOT_CONTROL_FALLBACK="/dev/sda2"

# Function to log messages
log() {
    echo "[ABBOOT] $*"
}

# Function to handle fatal errors
fatal() {
    log "FATAL: $*"
    echo "A/B Boot failed: $*"
    echo "Dropping to emergency shell..."
    exec /bin/sh
}

# Function to wait for device
wait_for_device() {
    local device="$1"
    local timeout=15
    local count=0
    
    log "Waiting for device: $device"
    while [ $count -lt $timeout ]; do
        if [ -e "$device" ]; then
            log "Device found: $device"
            return 0
        fi
        sleep 1
        count=$((count + 1))
    done
    
    log "Device not found after ${timeout}s: $device"
    return 1
}

# Function to read boot control data
read_boot_control() {
    local bc_file="$1"
    
    if [ ! -f "$bc_file" ]; then
        log "Boot control file not found, initializing..."
        # Create initial boot control structure
        # This is a simplified version - in production you'd use the C tool
        echo "0" > "$bc_file"  # Active slot (0 = A, 1 = B)
        echo "0" >> "$bc_file" # Boot attempts
        echo "3" >> "$bc_file" # Max boot attempts
        return 0
    fi
    
    # Read the active slot (first line)
    ACTIVE_SLOT=$(head -n1 "$bc_file")
    BOOT_ATTEMPTS=$(sed -n '2p' "$bc_file")
    MAX_ATTEMPTS=$(sed -n '3p' "$bc_file")
    
    # Validate values
    if [ -z "$ACTIVE_SLOT" ] || [ "$ACTIVE_SLOT" -lt 0 ] || [ "$ACTIVE_SLOT" -gt 1 ]; then
        log "Invalid active slot: $ACTIVE_SLOT, defaulting to 0"
        ACTIVE_SLOT=0
    fi
    
    if [ -z "$BOOT_ATTEMPTS" ]; then
        BOOT_ATTEMPTS=0
    fi
    
    if [ -z "$MAX_ATTEMPTS" ]; then
        MAX_ATTEMPTS=3
    fi
    
    log "Active slot: $ACTIVE_SLOT"
    log "Boot attempts: $BOOT_ATTEMPTS/$MAX_ATTEMPTS"
}

# Function to update boot control data
update_boot_control() {
    local bc_file="$1"
    local slot="$2"
    local attempts="$3"
    local max_attempts="$4"
    
    echo "$slot" > "$bc_file"
    echo "$attempts" >> "$bc_file"
    echo "$max_attempts" >> "$bc_file"
    sync
}

# Function to mount rootfs and switch
mount_and_switch() {
    local slot="$1"
    local rootfs_dev="$2"
    local kernel_dev="$3"
    
    log "Mounting rootfs from slot $slot: $rootfs_dev"
    
    # Create mount point
    mkdir -p /mnt/rootfs
    
    # Mount the rootfs
    if ! mount -t ext4 "$rootfs_dev" /mnt/rootfs; then
        log "Failed to mount rootfs: $rootfs_dev"
        return 1
    fi
    
    # Verify the rootfs looks valid
    if [ ! -d /mnt/rootfs/bin ] || [ ! -d /mnt/rootfs/sbin ] || [ ! -d /mnt/rootfs/etc ]; then
        log "Rootfs appears corrupted: $rootfs_dev"
        umount /mnt/rootfs
        return 1
    fi
    
    # Copy kernel to rootfs if needed
    if [ -e "$kernel_dev" ]; then
        mkdir -p /mnt/kernel
        if mount -t ext4 "$kernel_dev" /mnt/kernel; then
            if [ -f /mnt/kernel/bzImage ]; then
                mkdir -p /mnt/rootfs/boot
                cp /mnt/kernel/bzImage /mnt/rootfs/boot/
                log "Copied kernel to rootfs"
            fi
            umount /mnt/kernel
        fi
    fi
    
    # Mark successful boot in boot control
    BOOT_ATTEMPTS=0
    update_boot_control "$BOOT_CONTROL_FILE" "$slot" "$BOOT_ATTEMPTS" "$MAX_ATTEMPTS"
    
    # Switch to the new rootfs
    log "Switching to rootfs..."
    /sbin/switch-root.sh /mnt/rootfs
}

# Function to try booting from a slot
try_boot_slot() {
    local slot="$1"
    
    if [ "$slot" = "0" ]; then
        ROOTFS_DEV="/dev/disk/by-label/rootfs-a"
        KERNEL_DEV="/dev/disk/by-label/kernel-a"
        ROOTFS_FALLBACK="/dev/sda4"
        KERNEL_FALLBACK="/dev/sda3"
        SLOT_NAME="A"
    else
        ROOTFS_DEV="/dev/disk/by-label/rootfs-b"
        KERNEL_DEV="/dev/disk/by-label/kernel-b"
        ROOTFS_FALLBACK="/dev/sda6"
        KERNEL_FALLBACK="/dev/sda5"
        SLOT_NAME="B"
    fi
    
    log "Trying to boot from slot $slot ($SLOT_NAME)"
    
    # Wait for rootfs device
    if ! wait_for_device "$ROOTFS_DEV"; then
        log "Rootfs device not found, trying fallback: $ROOTFS_FALLBACK"
        if ! wait_for_device "$ROOTFS_FALLBACK"; then
            log "Fallback rootfs device not found: $ROOTFS_FALLBACK"
            return 1
        fi
        ROOTFS_DEV="$ROOTFS_FALLBACK"
    fi
    
    # Check for kernel device (optional)
    if ! wait_for_device "$KERNEL_DEV"; then
        log "Kernel device not found, trying fallback: $KERNEL_FALLBACK"
        if wait_for_device "$KERNEL_FALLBACK"; then
            KERNEL_DEV="$KERNEL_FALLBACK"
        else
            log "No kernel device found, continuing without separate kernel"
            KERNEL_DEV=""
        fi
    fi
    
    # Try to mount and switch
    if mount_and_switch "$slot" "$ROOTFS_DEV" "$KERNEL_DEV"; then
        log "Successfully booted from slot $slot"
        return 0
    else
        log "Failed to boot from slot $slot"
        return 1
    fi
}

# Main boot logic starts here
log "Starting A/B boot selection..."

# Wait for boot control device
if ! wait_for_device "$BOOT_CONTROL_DEV"; then
    log "Boot control device not found, trying fallback: $BOOT_CONTROL_FALLBACK"
    if ! wait_for_device "$BOOT_CONTROL_FALLBACK"; then
        fatal "No boot control device found"
    fi
    BOOT_CONTROL_DEV="$BOOT_CONTROL_FALLBACK"
fi

# Mount boot control partition
log "Mounting boot control partition: $BOOT_CONTROL_DEV"
mkdir -p "$BOOT_CONTROL_MOUNT"
if ! mount -t ext4 "$BOOT_CONTROL_DEV" "$BOOT_CONTROL_MOUNT"; then
    fatal "Failed to mount boot control partition"
fi

# Read boot control data
read_boot_control "$BOOT_CONTROL_FILE"

# Increment boot attempts
BOOT_ATTEMPTS=$((BOOT_ATTEMPTS + 1))
log "Boot attempt: $BOOT_ATTEMPTS/$MAX_ATTEMPTS"

# Check if we've exceeded max attempts
if [ "$BOOT_ATTEMPTS" -gt "$MAX_ATTEMPTS" ]; then
    log "Max boot attempts exceeded for slot $ACTIVE_SLOT, switching slots"
    ACTIVE_SLOT=$((1 - ACTIVE_SLOT))
    BOOT_ATTEMPTS=1
    log "Switched to slot $ACTIVE_SLOT"
fi

# Update boot control with incremented attempts
update_boot_control "$BOOT_CONTROL_FILE" "$ACTIVE_SLOT" "$BOOT_ATTEMPTS" "$MAX_ATTEMPTS"

# Try to boot from the active slot
if try_boot_slot "$ACTIVE_SLOT"; then
    # Success - this shouldn't be reached as we switch root
    log "Boot successful"
else
    log "Failed to boot from slot $ACTIVE_SLOT"
    
    # Try the other slot
    OTHER_SLOT=$((1 - ACTIVE_SLOT))
    log "Trying alternate slot: $OTHER_SLOT"
    
    if try_boot_slot "$OTHER_SLOT"; then
        # Success with alternate slot, update boot control
        update_boot_control "$BOOT_CONTROL_FILE" "$OTHER_SLOT" "0" "$MAX_ATTEMPTS"
        log "Successfully booted from alternate slot $OTHER_SLOT"
    else
        # Both slots failed
        umount "$BOOT_CONTROL_MOUNT"
        fatal "Both boot slots failed"
    fi
fi

# Cleanup (shouldn't be reached)
umount "$BOOT_CONTROL_MOUNT"
fatal "Unexpected end of boot logic"
