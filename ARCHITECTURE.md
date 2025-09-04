# A/B Boot System Architecture

## Overview

This A/B boot system implements a robust dual-partition boot mechanism for Intel Core i7 64-bit systems using Yocto Linux. The system ensures high availability and safe updates by maintaining two complete system images that can be switched between.

## System Components

### 1. Partition Layout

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

### 2. Boot Flow

```mermaid
graph TD
    A[System Power On] --> B[UEFI/BIOS]
    B --> C[GRUB Bootloader]
    C --> D[Load Kernel + Initramfs]
    D --> E[Initramfs Init]
    E --> F[Mount Boot Control Partition]
    F --> G[Read Boot Control Data]
    G --> H{Check Active Slot}
    H -->|Slot A| I[Mount RootFS A]
    H -->|Slot B| J[Mount RootFS B]
    I --> K[Switch Root to A]
    J --> L[Switch Root to B]
    K --> M[System Init]
    L --> M
    M --> N[Mark Boot Success]
```

### 3. Boot Control Structure

The boot control partition contains metadata about the boot slots:

```c
typedef struct {
    uint32_t magic;              // Magic number for validation
    uint32_t version;            // Structure version
    uint32_t active_slot;        // Currently active slot (0=A, 1=B)
    uint32_t boot_attempts;      // Current boot attempt count
    uint32_t max_boot_attempts;  // Maximum attempts before failover
    
    struct {
        slot_state_t state;      // ACTIVE, INACTIVE, UNBOOTABLE
        uint32_t priority;       // Boot priority
        uint32_t tries_remaining; // Remaining boot attempts
        uint32_t successful_boot; // Last boot was successful
        char name[16];           // Slot name ("slot-a", "slot-b")
    } slots[2];
    
    uint32_t crc32;             // Data integrity checksum
} boot_control_t;
```

## Key Features

### 1. Atomic Updates

- Updates are applied to the inactive partition while the system runs
- No interruption to running services during updates
- Rollback capability if update fails

### 2. Boot Failure Recovery

- Automatic failover to alternate slot after 3 failed boot attempts
- Corruption detection and recovery
- Manual slot switching capability

### 3. Integrity Verification

- CRC32 checksums for boot control data
- Filesystem integrity checks
- Kernel and rootfs validation

### 4. Update Management

- Transactional updates with rollback
- Update verification before activation
- Incremental and full update support

## Software Components

### 1. Initramfs (`abboot-initramfs`)

Custom initramfs that handles:
- Boot slot selection logic
- Partition mounting and validation
- Root filesystem switching
- Error handling and recovery

**Key Files:**
- `/init` - Main init script
- `/sbin/abboot-init.sh` - A/B boot logic
- `/sbin/switch-root.sh` - Root switching

### 2. Boot Control Tools (`abboot-tools`)

Management utilities for A/B boot system:

**Tools:**
- `boot-control` - Low-level boot control manipulation
- `abboot-status` - Display current boot status
- `abboot-switch` - Switch between boot slots
- `abboot-update` - Perform system updates

### 3. GRUB Configuration

GRUB bootloader with A/B boot menu entries:
- Normal A/B boot (automatic slot selection)
- Debug mode with verbose logging
- Force boot from specific slot
- Recovery options

### 4. Systemd Integration

- `abboot-mark-success.service` - Marks successful boot
- Automatic mounting of shared data partition
- Integration with system startup

## Update Process

### 1. Update Workflow

```mermaid
sequenceDiagram
    participant U as User/System
    participant T as abboot-update
    participant BC as Boot Control
    participant FS as File System
    
    U->>T: Start update
    T->>BC: Read current slot
    BC-->>T: Active slot info
    T->>FS: Write to inactive slot
    FS-->>T: Update complete
    T->>BC: Mark slot ready
    U->>T: Switch slots
    T->>BC: Update active slot
    Note over U,BC: Reboot required
```

### 2. Update Safety

- **Verification**: Updates are verified before activation
- **Rollback**: Failed updates automatically rollback
- **Atomicity**: Updates are all-or-nothing operations
- **Testing**: New slot can be tested before making permanent

## Failure Scenarios

### 1. Boot Failure Handling

| Scenario | Detection | Recovery |
|----------|-----------|----------|
| Corrupted RootFS | Mount failure | Switch to alternate slot |
| Kernel panic | Boot attempt timeout | Increment attempts, retry |
| Init failure | No successful boot mark | Failover after max attempts |
| Hardware failure | Multiple slot failures | Emergency shell |

### 2. Update Failure Handling

| Scenario | Detection | Recovery |
|----------|-----------|----------|
| Download failure | Checksum mismatch | Retry download |
| Write failure | I/O errors | Abort update |
| Verification failure | Integrity check | Rollback update |
| Space shortage | Disk full | Clean up and retry |

## Security Considerations

### 1. Boot Security

- Secure boot support (can be enabled)
- Signed kernel and initramfs verification
- Boot control data integrity (CRC32)
- Partition access controls

### 2. Update Security

- Cryptographic signature verification
- Secure update channels (HTTPS/TLS)
- Update package integrity checks
- Rollback protection

## Performance Characteristics

### 1. Boot Time

- **Cold boot**: ~30-45 seconds (typical)
- **A/B overhead**: ~2-3 seconds additional
- **Failover time**: ~5-10 seconds additional

### 2. Storage Overhead

- **Duplicate storage**: 2x rootfs space required
- **Boot control**: 16MB overhead
- **Kernel storage**: 128MB total (64MB × 2)

### 3. Update Performance

- **Update time**: Depends on image size and I/O speed
- **Downtime**: Zero (updates applied to inactive slot)
- **Rollback time**: Single reboot cycle

## Monitoring and Diagnostics

### 1. Health Monitoring

- Boot success/failure tracking
- Partition health monitoring
- Update success rates
- Performance metrics

### 2. Logging

- Boot process logging to kernel log
- Update operation logging
- Error condition logging
- Debug mode with verbose output

### 3. Status Reporting

- Current slot status
- Boot attempt counters
- Partition usage and health
- Update history

## Customization Points

### 1. Partition Sizes

Modify in machine configuration:
```bitbake
ABBOOT_CONTROL_SIZE = "32"    # Increase boot control size
ABBOOT_KERNEL_SIZE = "128"    # Larger kernel partition
ABBOOT_ROOTFS_SIZE = "4096"   # Larger rootfs partition
```

### 2. Boot Behavior

Customize boot attempt limits:
```c
#define MAX_BOOT_ATTEMPTS 5   // Allow more attempts
```

### 3. Update Policies

- Automatic vs manual updates
- Update scheduling
- Rollback policies
- Verification requirements

## Integration with Other Systems

### 1. OTA Update Systems

- Integration with Mender, SWUpdate, etc.
- Custom update protocols
- Remote update management
- Update orchestration

### 2. Container Orchestration

- Docker/Podman integration
- Kubernetes node updates
- Container image updates
- Service migration during updates

### 3. Monitoring Systems

- Prometheus metrics export
- Grafana dashboards
- Alert integration
- Health check endpoints
