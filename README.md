# Yocto A/B Boot System

This project implements a robust A/B boot system using Yocto for Intel Core i7 64-bit systems with GRUB bootloader. The system provides atomic updates, automatic failover, and zero-downtime updates for embedded and server applications.

## Features

- **Dual Boot Slots**: Complete A and B partitions with independent kernel and rootfs
- **Atomic Updates**: Safe updates with automatic rollback on failure
- **Zero Downtime**: Updates applied to inactive partition while system runs
- **Automatic Failover**: Boot failure detection and automatic slot switching
- **Boot Control**: Persistent boot state tracking and management
- **Shared Storage**: Common data partition accessible by both slots
- **GRUB Integration**: Bootloader support with recovery options
- **Management Tools**: Command-line utilities for status and updates

## System Architecture

The system uses a dual-partition layout with intelligent boot control:

- **Partition A**: Primary kernel + rootfs (2GB)
- **Partition B**: Secondary kernel + rootfs (2GB)  
- **Boot Control**: Tracks active partition and boot attempts (16MB)
- **Shared Data**: Common data partition accessible by both A and B
- **EFI System**: GRUB bootloader and EFI support (100MB)

## Partition Layout

```
┌─────────────────────────────────────────────────────────────┐
│                        GPT Disk Layout                       │
├─────────────────────────────────────────────────────────────┤
│ /dev/sda1 │ EFI System Partition (ESP)    │ 100MB │ FAT32  │
│ /dev/sda2 │ Boot Control Partition        │ 16MB  │ ext4   │
│ /dev/sda3 │ Kernel A Partition           │ 64MB  │ ext4   │
│ /dev/sda4 │ RootFS A Partition           │ 2GB   │ ext4   │
│ /dev/sda5 │ Kernel B Partition           │ 64MB  │ ext4   │
│ /dev/sda6 │ RootFS B Partition           │ 2GB   │ ext4   │
│ /dev/sda7 │ Shared Data Partition        │ Rest  │ ext4   │
└─────────────────────────────────────────────────────────────┘
```

## Quick Start

### 1. Setup Build Environment

```bash
# Clone and setup
git clone <this-repo> yocto-abboot
cd yocto-abboot

# Run setup script (downloads Yocto and configures build)
./build-setup.sh
```

### 2. Build the System

```bash
# Enter build environment
cd build

# Build the complete A/B boot image
bitbake abboot-image

# Build takes 1-3 hours depending on hardware
```

### 3. Deploy and Test

```bash
# Flash to USB/SSD for testing
sudo dd if=tmp/deploy/images/intel-corei7-64/abboot-image-intel-corei7-64.wic \
        of=/dev/sdX bs=1M status=progress

# Or test with QEMU
qemu-system-x86_64 \
    -drive file=tmp/deploy/images/intel-corei7-64/abboot-image-intel-corei7-64.wic,format=raw \
    -m 2048 -serial stdio -display none
```

## Boot Flow

```mermaid
graph TD
    A[Power On] --> B[GRUB Bootloader]
    B --> C[Load Kernel + Initramfs]
    C --> D[A/B Boot Logic]
    D --> E{Read Boot Control}
    E -->|Slot A Active| F[Mount RootFS A]
    E -->|Slot B Active| G[Mount RootFS B]
    F --> H[Switch Root A]
    G --> I[Switch Root B]
    H --> J[System Init]
    I --> J
    J --> K[Mark Boot Success]
```

## Usage

### Check Boot Status

```bash
# Show current boot status
abboot-status

# Show status in JSON format
abboot-status --json

# Show only active slot number
abboot-status --quiet
```

### Switch Boot Slots

```bash
# Switch to inactive slot and reboot
abboot-switch

# Switch without automatic reboot
abboot-switch --no-reboot

# Force switch even if target slot has issues
abboot-switch --force
```

### Perform Updates

```bash
# Update from package
abboot-update update-package.tar.gz

# Update from separate kernel and rootfs
abboot-update --kernel bzImage --rootfs rootfs.ext4

# Update and automatically switch slots
abboot-update --switch update-package.tar.gz
```

## A/B Update Process

1. **Download**: Update package downloaded to system
2. **Verify**: Package integrity and signature verification  
3. **Apply**: Update written to inactive partition
4. **Validate**: Updated partition verified for correctness
5. **Switch**: Boot control updated to use new partition
6. **Reboot**: System reboots into updated partition
7. **Confirm**: Successful boot marked, update complete

Updates are atomic - if any step fails, the system rolls back automatically.

## Development

### Project Structure

```
yocto-abboot/
├── meta-abboot/                 # Custom Yocto layer
│   ├── conf/                    # Layer and machine configuration
│   ├── recipes-core/
│   │   ├── images/              # Image recipes
│   │   ├── initramfs/           # Custom initramfs
│   │   └── abboot-tools/        # A/B boot management tools
│   ├── recipes-bsp/             # Board support packages
│   └── classes/                 # Helper classes
├── build-setup.sh               # Build environment setup
├── ARCHITECTURE.md              # Detailed architecture docs
├── TESTING.md                   # Testing procedures
└── README.md                    # This file
```

### Building Individual Components

```bash
# Build just the management tools
bitbake abboot-tools

# Build custom initramfs
bitbake abboot-initramfs

# Build kernel
bitbake linux-yocto

# Clean and rebuild
bitbake -c clean abboot-image
bitbake abboot-image
```

### Customization

Modify partition sizes in `meta-abboot/conf/machine/intel-corei7-64.conf`:

```bash
# Increase rootfs size to 4GB
ABBOOT_ROOTFS_SIZE = "4096"

# Increase kernel partition size
ABBOOT_KERNEL_SIZE = "128"
```

## Testing

See [TESTING.md](TESTING.md) for comprehensive testing procedures including:

- QEMU testing setup
- Physical hardware testing
- A/B switching tests
- Update and rollback testing
- Failure recovery testing

## Architecture

See [ARCHITECTURE.md](ARCHITECTURE.md) for detailed system architecture including:

- Component interactions
- Boot control data structures
- Security considerations
- Performance characteristics
- Integration points

## Requirements

### Build Requirements

- Linux host system (Ubuntu 20.04+ recommended)
- 50GB+ free disk space
- 8GB+ RAM
- Internet connection for downloads

### Target Requirements

- Intel Core i7 64-bit processor (or compatible)
- 8GB+ storage device
- UEFI firmware support
- Serial console (optional, for debugging)

## Troubleshooting

### Build Issues

```bash
# Clean build environment
rm -rf build/tmp build/sstate-cache

# Rebuild from scratch
bitbake -c clean abboot-image
bitbake abboot-image
```

### Boot Issues

1. Check GRUB menu appears
2. Try debug boot option
3. Check serial console output
4. Verify partition labels exist

### Update Issues

1. Check available disk space
2. Verify update package format
3. Run as root user
4. Check system logs

## Contributing

1. Fork the repository
2. Create feature branch
3. Make changes and test
4. Submit pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

- Issues: GitHub Issues
- Documentation: See docs/ directory
- Architecture: ARCHITECTURE.md
- Testing: TESTING.md
