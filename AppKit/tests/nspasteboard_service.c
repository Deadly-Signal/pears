// SPDX-License-Identifier: MIT
// Host coverage for durable, locked pasteboard service transactions.
#define _POSIX_C_SOURCE 200809L
#include "../src/NSPasteboardService.h"

#include <errno.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

typedef struct {
    const char *base;
    uid_t uid;
    unsigned iterations;
    int error;
} Writer;

static int replace_counter(void *context, const unsigned char *current,
    size_t current_size, uint64_t generation, unsigned char **replacement,
    size_t *replacement_size, uint32_t *types, uint64_t *next_generation)
{
    (void)context;
    uint64_t value = 0;
    if (current_size != 0) {
        if (current_size != sizeof(value))
            return EBADMSG;
        memcpy(&value, current, sizeof(value));
    }
    ++value;
    *replacement = malloc(sizeof(value));
    if (*replacement == NULL)
        return ENOMEM;
    memcpy(*replacement, &value, sizeof(value));
    *replacement_size = sizeof(value);
    *types = 1;
    *next_generation = generation + 1;
    return 0;
}

static int replace_bytes(void *context, const unsigned char *current,
    size_t current_size, uint64_t generation, unsigned char **replacement,
    size_t *replacement_size, uint32_t *types, uint64_t *next_generation)
{
    (void)current;
    (void)current_size;
    const char *text = context;
    *replacement_size = strlen(text);
    *replacement = malloc(*replacement_size);
    if (*replacement == NULL)
        return ENOMEM;
    memcpy(*replacement, text, *replacement_size);
    *types = 2;
    *next_generation = generation + 1;
    return 0;
}

static int too_many_types(void *context, const unsigned char *current,
    size_t current_size, uint64_t generation, unsigned char **replacement,
    size_t *replacement_size, uint32_t *types, uint64_t *next_generation)
{
    (void)context;
    (void)current;
    (void)current_size;
    *replacement = malloc(1);
    if (*replacement == NULL)
        return ENOMEM;
    **replacement = 0;
    *replacement_size = 1;
    *types = PB_SERVICE_MAX_TYPES + 1u;
    *next_generation = generation + 1;
    return 0;
}

static void *writer_main(void *opaque)
{
    Writer *writer = opaque;
    for (unsigned i = 0; i < writer->iterations; ++i) {
        writer->error = pb_service_transact(writer->base, writer->uid,
            "concurrent", replace_counter, NULL, NULL);
        if (writer->error != 0)
            break;
    }
    return NULL;
}

static int fail(const char *message, int line)
{
    fprintf(stderr, "nspasteboard_service:%d: %s\n", line, message);
    return 1;
}

#define CHECK(condition, message) do { if (!(condition)) return fail(message, __LINE__); } while (0)

int main(void)
{
    const char *tmp = getenv("TMPDIR");
    if (tmp == NULL || tmp[0] != '/')
        tmp = "/var/tmp";
    char base_template[4096];
    if (snprintf(base_template, sizeof(base_template), "%s/pb-service-test-XXXXXX", tmp) >=
        (int)sizeof(base_template))
        return fail("temporary path too long", __LINE__);
    char *base = mkdtemp(base_template);
    CHECK(base != NULL, "mkdtemp");
    CHECK(pb_service_read(base, getuid(), "../escape", &(PBServiceRecord){0}) == EINVAL,
          "reject traversal name");
    CHECK(pb_service_transact(base, getuid(), "too-many", too_many_types,
          NULL, NULL) == EFBIG, "reject excessive types");

    uint64_t generation = 0;
    CHECK(pb_service_transact(base, getuid(), "roundtrip", replace_bytes,
        "first payload", &generation) == 0, "write roundtrip");
    CHECK(generation == 1, "initial generation");
    PBServiceRecord record;
    CHECK(pb_service_read(base, getuid(), "roundtrip", &record) == 0,
          "read roundtrip");
    CHECK(record.generation == 1 && record.type_count == 2 &&
          record.payload_size == strlen("first payload") &&
          memcmp(record.payload, "first payload", record.payload_size) == 0,
          "roundtrip contents");
    pb_service_record_dispose(&record);
    CHECK(pb_service_transact(base, getuid(), "roundtrip", replace_bytes,
        "external update", &generation) == 0 && generation == 2,
        "external generation update");
    CHECK(pb_service_read(base, getuid(), "roundtrip", &record) == 0 &&
          record.generation == 2 &&
          memcmp(record.payload, "external update", record.payload_size) == 0,
          "external reload");
    pb_service_record_dispose(&record);

    enum { THREADS = 6, ITERATIONS = 80 };
    pthread_t threads[THREADS];
    Writer writers[THREADS];
    for (unsigned i = 0; i < THREADS; ++i) {
        writers[i] = (Writer){base, getuid(), ITERATIONS, 0};
        CHECK(pthread_create(&threads[i], NULL, writer_main, &writers[i]) == 0,
              "create writer");
    }
    for (unsigned i = 0; i < THREADS; ++i) {
        CHECK(pthread_join(threads[i], NULL) == 0, "join writer");
        CHECK(writers[i].error == 0, "concurrent transaction");
    }
    CHECK(pb_service_read(base, getuid(), "concurrent", &record) == 0,
          "read concurrent");
    uint64_t count = 0;
    CHECK(record.payload_size == sizeof(count), "concurrent payload size");
    memcpy(&count, record.payload, sizeof(count));
    CHECK(count == THREADS * ITERATIONS &&
          record.generation == THREADS * ITERATIONS,
          "lost concurrent update");
    pb_service_record_dispose(&record);

    char record_path[4096];
    char lock_path[4096];
    char service_dir[512];
    snprintf(service_dir, sizeof(service_dir), "%s/pears-pasteboard-%u",
             base, (unsigned)getuid());
    snprintf(record_path, sizeof(record_path), "%s/malformed.pbs", service_dir);
    snprintf(lock_path, sizeof(lock_path), "%s/malformed.lock", service_dir);
    FILE *file = fopen(record_path, "wb");
    CHECK(file != NULL, "create malformed record");
    CHECK(fwrite("bad", 1, 3, file) == 3, "write malformed record");
    fclose(file);
    CHECK(pb_service_read(base, getuid(), "malformed", &record) == EBADMSG,
          "reject truncated record");
    file = fopen(record_path, "wb");
    CHECK(file != NULL, "create oversized record");
    CHECK(ftruncate(fileno(file), (off_t)(PB_SERVICE_MAX_BYTES + 33u)) == 0,
          "size oversized record");
    fclose(file);
    CHECK(pb_service_read(base, getuid(), "malformed", &record) == EBADMSG,
          "reject oversized record");

    CHECK(pb_service_remove(base, getuid(), "roundtrip") == 0, "remove roundtrip");
    CHECK(pb_service_remove(base, getuid(), "concurrent") == 0, "remove concurrent");
    unlink(record_path);
    unlink(lock_path);
    char path[4096];
    snprintf(path, sizeof(path), "%s/roundtrip.lock", service_dir);
    unlink(path);
    snprintf(path, sizeof(path), "%s/concurrent.lock", service_dir);
    unlink(path);
    snprintf(path, sizeof(path), "%s/too-many.lock", service_dir);
    unlink(path);
    CHECK(rmdir(service_dir) == 0 && rmdir(base) == 0, "cleanup");
    puts("nspasteboard_service: roundtrip, sync, 480 locked updates, rejection, cleanup passed");
    return 0;
}
