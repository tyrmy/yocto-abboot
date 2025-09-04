#!/bin/bash
#
# A/B Boot Yocto Build Setup Script
#
# This script sets up the Yocto build environment for A/B boot system
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
YOCTO_VERSION="scarthgap"  # LTS version
POKY_REPO="https://git.yoctoproject.org/poky"
META_OE_REPO="https://git.openembedded.org/meta-openembedded"
META_INTEL_REPO="https://git.yoctoproject.org/meta-intel"

usage() {
    echo "Usage: $0 [OPTIONS]"
    echo "Set up Yocto build environment for A/B boot system"
    echo ""
    echo "Options:"
    echo "  -h, --help        Show this help message"
    echo "  -v, --version     Yocto version to use (default: $YOCTO_VERSION)"
    echo "  -c, --clean       Clean existing build directory"
    echo "  -b, --build-dir   Build directory (default: build)"
    echo ""
    echo "Examples:"
    echo "  $0                # Set up with defaults"
    echo "  $0 -c             # Clean and set up"
    echo "  $0 -v mickledore  # Use mickledore version"
}

BUILD_DIR="build"
CLEAN_BUILD=0

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            usage
            exit 0
            ;;
        -v|--version)
            YOCTO_VERSION="$2"
            shift 2
            ;;
        -c|--clean)
            CLEAN_BUILD=1
            shift
            ;;
        -b|--build-dir)
            BUILD_DIR="$2"
            shift 2
            ;;
        *)
            echo "Unknown option: $1"
            usage
            exit 1
            ;;
    esac
done

echo "Setting up Yocto A/B Boot build environment..."
echo "Yocto version: $YOCTO_VERSION"
echo "Build directory: $BUILD_DIR"

cd "$SCRIPT_DIR"

# Clean build directory if requested
if [[ $CLEAN_BUILD -eq 1 ]] && [[ -d "$BUILD_DIR" ]]; then
    echo "Cleaning existing build directory..."
    rm -rf "$BUILD_DIR"
fi

# Clone Poky if not exists
if [[ ! -d "poky" ]]; then
    echo "Cloning Poky repository..."
    git clone -b "$YOCTO_VERSION" "$POKY_REPO" poky
else
    echo "Poky repository already exists, updating..."
    cd poky
    git fetch origin
    git checkout "$YOCTO_VERSION"
    git pull origin "$YOCTO_VERSION"
    cd ..
fi

# Clone meta-openembedded if not exists
if [[ ! -d "meta-openembedded" ]]; then
    echo "Cloning meta-openembedded repository..."
    git clone -b "$YOCTO_VERSION" "$META_OE_REPO" meta-openembedded
else
    echo "meta-openembedded repository already exists, updating..."
    cd meta-openembedded
    git fetch origin
    git checkout "$YOCTO_VERSION"
    git pull origin "$YOCTO_VERSION"
    cd ..
fi

# Clone meta-intel if not exists
if [[ ! -d "meta-intel" ]]; then
    echo "Cloning meta-intel repository..."
    git clone -b "$YOCTO_VERSION" "$META_INTEL_REPO" meta-intel
else
    echo "meta-intel repository already exists, updating..."
    cd meta-intel
    git fetch origin
    git checkout "$YOCTO_VERSION"
    git pull origin "$YOCTO_VERSION"
    cd ..
fi

# Source the build environment
echo "Setting up build environment..."
source poky/oe-init-build-env "$BUILD_DIR"

# Configure bblayers.conf
echo "Configuring bblayers.conf..."
cat > conf/bblayers.conf << EOF
# POKY_BBLAYERS_CONF_VERSION is increased each time build/conf/bblayers.conf
# changes incompatibly
POKY_BBLAYERS_CONF_VERSION = "2"

BBPATH = "\${TOPDIR}"
BBFILES ?= ""

BBLAYERS ?= " \\
  $SCRIPT_DIR/poky/meta \\
  $SCRIPT_DIR/poky/meta-poky \\
  $SCRIPT_DIR/poky/meta-yocto-bsp \\
  $SCRIPT_DIR/meta-openembedded/meta-oe \\
  $SCRIPT_DIR/meta-openembedded/meta-python \\
  $SCRIPT_DIR/meta-openembedded/meta-networking \\
  $SCRIPT_DIR/meta-intel \\
  $SCRIPT_DIR/meta-abboot \\
  "
EOF

# Configure local.conf
echo "Configuring local.conf..."
cat > conf/local.conf << EOF
#
# A/B Boot System Configuration
#

# Machine configuration
MACHINE = "intel-corei7-64"

# Distribution configuration
DISTRO = "poky"

# Enable systemd and required features
DISTRO_FEATURES:append = " systemd usrmerge"
VIRTUAL-RUNTIME_init_manager = "systemd"
VIRTUAL-RUNTIME_initscripts = ""

# Package management
PACKAGE_CLASSES = "package_rpm"

# Extra image features
EXTRA_IMAGE_FEATURES ?= "debug-tweaks"

# Disk space monitoring
BB_DISKMON_DIRS ??= "\\
    STOPTASKS,\${TMPDIR},1G,100K \\
    STOPTASKS,\${DL_DIR},1G,100K \\
    STOPTASKS,\${SSTATE_DIR},1G,100K \\
    STOPTASKS,/tmp,100M,100K \\
    ABORT,\${TMPDIR},100M,1K \\
    ABORT,\${DL_DIR},100M,1K \\
    ABORT,\${SSTATE_DIR},100M,1K \\
    ABORT,/tmp,10M,1K"

# Hash equivalence and shared state
BB_HASHSERVE = "auto"
BB_SIGNATURE_HANDLER = "OEEquivHash"
SSTATE_MIRRORS ?= "file://.* file:///opt/yocto/sstate/PATH;downloadfilename=PATH"

# Parallelism configuration
BB_NUMBER_THREADS ?= "\${@oe.utils.cpu_count()}"
PARALLEL_MAKE ?= "-j \${@oe.utils.cpu_count()}"

# Network configuration
# Uncomment to use a network proxy
#export http_proxy = "http://proxy.example.com:8080/"
#export https_proxy = "http://proxy.example.com:8080/"
#export ftp_proxy = "http://proxy.example.com:8080/"
#export no_proxy = "localhost,127.0.0.1,.example.com"

# A/B Boot specific configuration
INITRAMFS_IMAGE = "abboot-initramfs"
INITRAMFS_IMAGE_BUNDLE = "1"

# Kernel configuration
PREFERRED_PROVIDER_virtual/kernel = "linux-yocto"
KERNEL_IMAGETYPE = "bzImage"

# Bootloader configuration  
EFI_PROVIDER = "grub-efi"

# Image configuration
IMAGE_FSTYPES += "wic"
WKS_FILE = "abboot-x86-64.wks.in"

# Development configuration (remove for production)
INHERIT += "rm_work"
RM_WORK_EXCLUDE += "abboot-image abboot-tools abboot-initramfs"

# Security configuration (enable for production)
# DISTRO_FEATURES:append = " security"
# require conf/distro/include/security_flags.inc

EOF

echo ""
echo "Build environment setup complete!"
echo ""
echo "To build the A/B boot image:"
echo "  cd $SCRIPT_DIR/$BUILD_DIR"
echo "  bitbake abboot-image"
echo ""
echo "To build individual components:"
echo "  bitbake abboot-tools      # A/B boot management tools"
echo "  bitbake abboot-initramfs  # Custom initramfs"
echo "  bitbake linux-yocto       # Kernel"
echo ""
echo "The final image will be in:"
echo "  tmp/deploy/images/intel-corei7-64/"
