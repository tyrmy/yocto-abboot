SUMMARY = "A/B Boot System Image"
DESCRIPTION = "Complete A/B boot system image with dual partitions and boot management"

LICENSE = "CLOSED"

# Base image
inherit core-image

# Image features
IMAGE_FEATURES += "ssh-server-openssh package-management"

# Essential packages for A/B boot system
IMAGE_INSTALL:append = " \
    abboot-tools \
    kernel-modules \
    e2fsprogs \
    util-linux \
    dosfstools \
    parted \
    gptfdisk \
    rsync \
    tar \
    gzip \
    openssh \
    systemd \
    systemd-serialgetty \
"

# Development and debugging tools (optional)
IMAGE_INSTALL:append = " \
    strace \
    gdb \
    tcpdump \
    htop \
    vim \
    less \
    file \
    which \
    lsof \
"

# Network tools
IMAGE_INSTALL:append = " \
    iproute2 \
    iputils \
    net-tools \
    wget \
    curl \
"

# Set root password for testing (change in production)
EXTRA_USERS_PARAMS = "usermod -P root root;"

# systemd configuration is handled in local.conf

# Image size configuration
IMAGE_ROOTFS_SIZE ?= "1048576"
IMAGE_ROOTFS_EXTRA_SPACE = "524288" 

# A/B boot specific configuration
IMAGE_FSTYPES = "ext4 tar.gz"

# Custom image post-processing
IMAGE_POSTPROCESS_COMMAND += "abboot_image_postprocess; "

abboot_image_postprocess() {
    # Create A/B boot specific directories and files
    install -d ${IMAGE_ROOTFS}/etc/abboot
    
    # Create boot slot identification file
    echo "A" > ${IMAGE_ROOTFS}/etc/abboot/slot
    
    # Create systemd service for boot success marking
    install -d ${IMAGE_ROOTFS}${systemd_unitdir}/system
    cat > ${IMAGE_ROOTFS}${systemd_unitdir}/system/abboot-mark-success.service << 'EOF'
[Unit]
Description=Mark A/B boot as successful
After=multi-user.target
Wants=multi-user.target

[Service]
Type=oneshot
ExecStart=/sbin/boot-control mark-good /mnt/boot-control/boot_control 0
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF

    # Enable the service
    ln -sf ../abboot-mark-success.service ${IMAGE_ROOTFS}${systemd_unitdir}/system/multi-user.target.wants/abboot-mark-success.service
    
    # Create mount point for shared data
    install -d ${IMAGE_ROOTFS}/mnt/shared-data
    
    # Add fstab entries for A/B partitions
    cat >> ${IMAGE_ROOTFS}/etc/fstab << 'EOF'
# A/B Boot partitions
LABEL=shared-data    /mnt/shared-data    ext4    defaults,nofail    0    2
EOF

    # Create update directory
    install -d ${IMAGE_ROOTFS}/var/lib/abboot/updates
    
    # Set proper permissions
    chmod 755 ${IMAGE_ROOTFS}/etc/abboot
    chmod 644 ${IMAGE_ROOTFS}/etc/abboot/slot
}

# Ensure initramfs is built
do_rootfs[depends] += "abboot-initramfs:do_image_complete"
