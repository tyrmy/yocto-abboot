#!/bin/sh
#
# Switch Root Script
#
# This script performs the final switch from initramfs to the target rootfs
#

NEW_ROOT="$1"

if [ -z "$NEW_ROOT" ]; then
    echo "Usage: $0 <new_root>"
    exit 1
fi

log() {
    echo "[SWITCH-ROOT] $*"
}

log "Switching to new root: $NEW_ROOT"

# Verify new root exists and looks valid
if [ ! -d "$NEW_ROOT" ]; then
    log "ERROR: New root directory does not exist: $NEW_ROOT"
    exit 1
fi

if [ ! -d "$NEW_ROOT/bin" ] || [ ! -d "$NEW_ROOT/sbin" ]; then
    log "ERROR: New root does not appear to be a valid root filesystem"
    exit 1
fi

# Check for init in new root
INIT_CANDIDATES="/sbin/init /bin/init /usr/sbin/init /usr/bin/init"
INIT_FOUND=""

for init in $INIT_CANDIDATES; do
    if [ -x "$NEW_ROOT$init" ]; then
        INIT_FOUND="$init"
        log "Found init: $init"
        break
    fi
done

if [ -z "$INIT_FOUND" ]; then
    log "ERROR: No init found in new root"
    exit 1
fi

# Move mount points to new root
log "Moving mount points..."

# Create mount points in new root if they don't exist
mkdir -p "$NEW_ROOT/dev" "$NEW_ROOT/proc" "$NEW_ROOT/sys" "$NEW_ROOT/run"

# Move virtual filesystems
if mountpoint -q /dev; then
    mount --move /dev "$NEW_ROOT/dev" || log "Warning: Failed to move /dev"
fi

if mountpoint -q /proc; then
    mount --move /proc "$NEW_ROOT/proc" || log "Warning: Failed to move /proc"
fi

if mountpoint -q /sys; then
    mount --move /sys "$NEW_ROOT/sys" || log "Warning: Failed to move /sys"
fi

# Move run if it exists and is mounted
if mountpoint -q /run 2>/dev/null; then
    mount --move /run "$NEW_ROOT/run" || log "Warning: Failed to move /run"
fi

# Unmount boot control partition if still mounted
if mountpoint -q /mnt/boot-control 2>/dev/null; then
    umount /mnt/boot-control || log "Warning: Failed to unmount boot control"
fi

# Change to new root directory
cd "$NEW_ROOT" || {
    log "ERROR: Failed to change to new root directory"
    exit 1
}

# Switch root and exec init
log "Executing switch_root to $NEW_ROOT with init $INIT_FOUND"

# Use switch_root if available, otherwise use chroot
if command -v switch_root >/dev/null 2>&1; then
    exec switch_root . "$INIT_FOUND"
else
    # Fallback to pivot_root + chroot method
    log "switch_root not available, using pivot_root method"
    
    # Create old root directory
    mkdir -p old_root
    
    # Pivot root
    if pivot_root . old_root; then
        # Change root
        if chroot . "$INIT_FOUND"; then
            log "Successfully switched root using pivot_root"
        else
            log "ERROR: chroot failed"
            exit 1
        fi
    else
        log "ERROR: pivot_root failed, trying direct chroot"
        # Last resort - direct chroot (not ideal but may work)
        exec chroot . "$INIT_FOUND"
    fi
fi

# If we get here, something went wrong
log "ERROR: Failed to switch root"
exit 1
