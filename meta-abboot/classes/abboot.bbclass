# A/B Boot helper class
#
# This class provides helper functions for A/B boot system integration

# A/B Boot partition sizes (in MB)
ABBOOT_CONTROL_SIZE ??= "16"
ABBOOT_KERNEL_SIZE ??= "64"  
ABBOOT_ROOTFS_SIZE ??= "2048"

# A/B Boot device labels
ABBOOT_CONTROL_LABEL ??= "boot-control"
ABBOOT_KERNEL_A_LABEL ??= "kernel-a"
ABBOOT_KERNEL_B_LABEL ??= "kernel-b"
ABBOOT_ROOTFS_A_LABEL ??= "rootfs-a"
ABBOOT_ROOTFS_B_LABEL ??= "rootfs-b"
ABBOOT_SHARED_LABEL ??= "shared-data"

# Function to create A/B boot control partition
abboot_create_control_partition() {
    local device="$1"
    local mount_point="/tmp/abboot-control-$$"
    
    # Format the partition
    mkfs.ext4 -F -L "${ABBOOT_CONTROL_LABEL}" "${device}"
    
    # Mount and initialize
    mkdir -p "${mount_point}"
    mount "${device}" "${mount_point}"
    
    # Create initial boot control file
    cat > "${mount_point}/boot_control" << 'EOF'
0
0
3
EOF
    
    sync
    umount "${mount_point}"
    rmdir "${mount_point}"
}

# Function to prepare A/B partitions
abboot_prepare_partitions() {
    bbnote "Preparing A/B boot partitions"
    
    # This would be called during image creation to set up
    # the partition structure properly
}

# Add A/B boot tools to image
ABBOOT_TOOLS_INSTALL = "abboot-tools"

# Export functions for use in recipes
EXPORT_FUNCTIONS abboot_create_control_partition abboot_prepare_partitions
