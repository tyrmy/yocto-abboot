#ifndef BOOT_CONTROL_H
#define BOOT_CONTROL_H

#include <stdint.h>

#define BOOT_CONTROL_MAGIC 0x42434F4E  // "BCON"
#define BOOT_CONTROL_VERSION 1
#define MAX_SLOT_NAME_LEN 16

typedef enum {
    SLOT_INACTIVE = 0,
    SLOT_ACTIVE = 1,
    SLOT_UNBOOTABLE = 2
} slot_state_t;

typedef struct {
    uint32_t magic;
    uint32_t version;
    uint32_t active_slot;        // 0 for A, 1 for B
    uint32_t boot_attempts;      // Current boot attempts
    uint32_t max_boot_attempts;  // Max attempts before marking unbootable
    
    struct {
        slot_state_t state;
        uint32_t priority;       // Higher number = higher priority
        uint32_t tries_remaining;
        uint32_t successful_boot;
        char name[MAX_SLOT_NAME_LEN];
    } slots[2];
    
    uint32_t crc32;             // CRC32 of the structure (excluding this field)
} boot_control_t;

// Function prototypes
int boot_control_read(const char *device, boot_control_t *bc);
int boot_control_write(const char *device, const boot_control_t *bc);
int boot_control_init(boot_control_t *bc);
uint32_t calculate_crc32(const void *data, size_t len);
int boot_control_validate(const boot_control_t *bc);
void boot_control_print(const boot_control_t *bc);

#endif /* BOOT_CONTROL_H */
