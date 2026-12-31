// SPDX-License-Identifier: MIT
#ifndef PEAROS_NSPASTEBOARD_SERVICE_H
#define PEAROS_NSPASTEBOARD_SERVICE_H

#include <stddef.h>
#include <stdint.h>
#include <sys/types.h>

#define PB_SERVICE_MAX_BYTES (16u * 1024u * 1024u)
#define PB_SERVICE_MAX_TYPES 256u

typedef struct {
    uint64_t generation;
    uint32_t type_count;
    unsigned char *payload;
    size_t payload_size;
} PBServiceRecord;

typedef int (*PBServiceTransform)(void *context,
    const unsigned char *current, size_t current_size, uint64_t generation,
    unsigned char **replacement, size_t *replacement_size,
    uint32_t *replacement_type_count, uint64_t *replacement_generation);

int pb_service_read(const char *temporary_directory, uid_t uid,
    const char *name, PBServiceRecord *record);
int pb_service_transact(const char *temporary_directory, uid_t uid,
    const char *name, PBServiceTransform transform, void *context,
    uint64_t *generation);
int pb_service_remove(const char *temporary_directory, uid_t uid,
    const char *name);
void pb_service_record_dispose(PBServiceRecord *record);

#endif
