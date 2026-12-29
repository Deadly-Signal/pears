// SPDX-License-Identifier: MIT
// Generate and inspect small x86_64 Mach-O files for the load-command fix test.
#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum {
    MAGIC_64 = 0xfeedfacf,
    CPU_TYPE_X86_64 = 0x01000007,
    FILETYPE_DYLIB = 6,
    LC_LOAD_DYLIB = 0x0c,
    LC_CODE_SIGNATURE = 0x1d,
    LC_REEXPORT_DYLIB = 0x8000001f,
};

static const char install_name[] =
    "/System/Library/PrivateFrameworks/UIFoundation.framework/Versions/A/UIFoundation";

typedef struct {
    uint32_t magic;
    int32_t cpu_type;
    int32_t cpu_subtype;
    uint32_t file_type;
    uint32_t command_count;
    uint32_t command_bytes;
    uint32_t flags;
    uint32_t reserved;
} header64;

typedef struct {
    uint32_t command;
    uint32_t command_bytes;
    uint32_t name_offset;
    uint32_t timestamp;
    uint32_t current_version;
    uint32_t compatibility_version;
} dylib_command;

typedef struct {
    uint32_t command;
    uint32_t command_bytes;
    uint32_t data_offset;
    uint32_t data_bytes;
} signature_command;

static size_t
align8(size_t value)
{
    return (value + 7u) & ~(size_t)7u;
}

static int
write_fixture(const char *path, int duplicate, int signed_image, int malformed)
{
    const size_t dylib_bytes = align8(sizeof(dylib_command) + sizeof(install_name));
    const size_t sig_bytes = sizeof(signature_command);
    size_t count = 1u + (duplicate ? 1u : 0u) + (signed_image ? 1u : 0u);
    size_t commands_bytes = dylib_bytes * (duplicate ? 2u : 1u) +
        (signed_image ? sig_bytes : 0u);
    size_t file_bytes = sizeof(header64) + commands_bytes + 128u;
    unsigned char *file = calloc(1, file_bytes);
    if (file == NULL) return 1;
    header64 *header = (header64 *)file;
    header->magic = MAGIC_64;
    header->cpu_type = CPU_TYPE_X86_64;
    header->file_type = FILETYPE_DYLIB;
    header->command_count = (uint32_t)count;
    header->command_bytes = (uint32_t)commands_bytes;
    size_t offset = sizeof(*header);
    uint32_t commands[] = {LC_LOAD_DYLIB, LC_REEXPORT_DYLIB};
    size_t dylib_count = duplicate ? 2u : 1u;
    for (size_t i = 0; i < dylib_count; ++i) {
        dylib_command *command = (dylib_command *)(file + offset);
        command->command = commands[duplicate ? i : 1u];
        command->command_bytes = malformed && i == 0 ? 0u : (uint32_t)dylib_bytes;
        command->name_offset = (uint32_t)sizeof(*command);
        memcpy(file + offset + sizeof(*command), install_name, sizeof(install_name));
        offset += dylib_bytes;
    }
    if (signed_image) {
        signature_command *command = (signature_command *)(file + offset);
        command->command = LC_CODE_SIGNATURE;
        command->command_bytes = (uint32_t)sig_bytes;
    }
    FILE *output = fopen(path, "wb");
    if (output == NULL) {
        perror(path);
        free(file);
        return 1;
    }
    int failed = fwrite(file, 1, file_bytes, output) != file_bytes || fclose(output) != 0;
    free(file);
    if (failed) fprintf(stderr, "%s: failed to write fixture\n", path);
    return failed ? 1 : 0;
}

static int
check_fixture(const char *path, uint32_t expected_loads, uint32_t expected_reexports,
              uint32_t expected_count)
{
    FILE *input = fopen(path, "rb");
    if (input == NULL) {
        perror(path);
        return 1;
    }
    header64 header;
    if (fread(&header, sizeof(header), 1, input) != 1 || header.magic != MAGIC_64) {
        fprintf(stderr, "%s: invalid fixture header\n", path);
        fclose(input);
        return 1;
    }
    uint32_t loads = 0;
    uint32_t reexports = 0;
    size_t remaining = header.command_bytes;
    for (uint32_t i = 0; i < header.command_count; ++i) {
        dylib_command command;
        if (remaining < sizeof(command) || fread(&command, sizeof(command), 1, input) != 1 ||
            command.command_bytes < sizeof(command) || command.command_bytes > remaining ||
            command.name_offset < sizeof(command) || command.name_offset >= command.command_bytes) {
            fprintf(stderr, "%s: malformed command in checker\n", path);
            fclose(input);
            return 1;
        }
        size_t tail = command.command_bytes - sizeof(command);
        char *payload = malloc(tail == 0 ? 1 : tail);
        if (payload == NULL || fread(payload, 1, tail, input) != tail) {
            fprintf(stderr, "%s: failed to read command payload\n", path);
            free(payload);
            fclose(input);
            return 1;
        }
        const char *name = payload + command.name_offset - sizeof(command);
        size_t name_bytes = command.command_bytes - command.name_offset;
        int same_name = memchr(name, '\0', name_bytes) != NULL && strcmp(name, install_name) == 0;
        if (same_name && command.command == LC_LOAD_DYLIB) ++loads;
        if (same_name && command.command == LC_REEXPORT_DYLIB) ++reexports;
        free(payload);
        remaining -= command.command_bytes;
    }
    fclose(input);
    if (loads != expected_loads || reexports != expected_reexports ||
        header.command_count != expected_count || remaining != 0) {
        fprintf(stderr, "%s: got loads=%u reexports=%u commands=%u bytes-left=%zu\n",
                path, loads, reexports, header.command_count, remaining);
        return 1;
    }
    return 0;
}

int
main(int argc, char **argv)
{
    if (argc < 3) {
        fprintf(stderr, "usage: %s create|check <file> [expected-loads expected-reexports expected-count [signed malformed]]\n", argv[0]);
        return 2;
    }
    if (strcmp(argv[1], "create") == 0) {
        int duplicate = argc > 3 && strcmp(argv[3], "duplicate") == 0;
        int signed_image = argc > 3 && strcmp(argv[3], "signed") == 0;
        int malformed = argc > 3 && strcmp(argv[3], "malformed") == 0;
        return write_fixture(argv[2], duplicate, signed_image, malformed);
    }
    if (strcmp(argv[1], "check") == 0 && argc >= 6) {
        return check_fixture(argv[2], (uint32_t)strtoul(argv[3], NULL, 10),
            (uint32_t)strtoul(argv[4], NULL, 10),
            (uint32_t)strtoul(argv[5], NULL, 10));
    }
    return 2;
}
