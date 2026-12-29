// SPDX-License-Identifier: MIT
// Remove ld64.lld's duplicate regular load for a dylib already reexported.
#define _POSIX_C_SOURCE 200809L

#include <errno.h>
#include <fcntl.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <unistd.h>

enum {
    MACHO_MAGIC_64 = 0xfeedfacf,
    MACHO_CPU_TYPE_X86_64 = 0x01000007,
    MACHO_FILETYPE_DYLIB = 6,
    MACHO_LC_LOAD_DYLIB = 0x0c,
    MACHO_LC_CODE_SIGNATURE = 0x1d,
    MACHO_LC_REEXPORT_DYLIB = 0x8000001f,
};

typedef struct {
    uint32_t magic;
    int32_t cpu_type;
    int32_t cpu_subtype;
    uint32_t file_type;
    uint32_t command_count;
    uint32_t command_bytes;
    uint32_t flags;
    uint32_t reserved;
} macho_header_64;

typedef struct {
    uint32_t command;
    uint32_t command_bytes;
} macho_load_command;

typedef struct {
    uint32_t command;
    uint32_t command_bytes;
    uint32_t name_offset;
    uint32_t timestamp;
    uint32_t current_version;
    uint32_t compatibility_version;
} macho_dylib_command;

static bool
write_all(int fd, const uint8_t *bytes, size_t length)
{
    size_t offset = 0;
    while (offset < length) {
        ssize_t written = write(fd, bytes + offset, length - offset);
        if (written < 0 && errno == EINTR) continue;
        if (written <= 0) return false;
        offset += (size_t)written;
    }
    return true;
}

static bool
matches_name(const uint8_t *command, size_t command_bytes,
             const char *wanted)
{
    if (command_bytes < sizeof(macho_dylib_command)) return false;
    const macho_dylib_command *dylib = (const macho_dylib_command *)command;
    if (dylib->name_offset < sizeof(*dylib) ||
        dylib->name_offset >= command_bytes) return false;
    const char *name = (const char *)command + dylib->name_offset;
    size_t remaining = command_bytes - dylib->name_offset;
    const char *terminator = memchr(name, '\0', remaining);
    return terminator != NULL &&
        (size_t)(terminator - name) == strlen(wanted) &&
        memcmp(name, wanted, strlen(wanted)) == 0;
}

static int
rewrite_image(uint8_t *image, size_t image_bytes, const char *wanted,
              bool *changed, char *error, size_t error_bytes)
{
    *changed = false;
    if (image_bytes < sizeof(macho_header_64)) {
        snprintf(error, error_bytes, "file is shorter than a 64-bit Mach-O header");
        return -1;
    }
    macho_header_64 *header = (macho_header_64 *)image;
    if (header->magic != MACHO_MAGIC_64 ||
        header->cpu_type != MACHO_CPU_TYPE_X86_64 ||
        header->file_type != MACHO_FILETYPE_DYLIB) {
        snprintf(error, error_bytes, "expected a little-endian x86_64 Mach-O dylib");
        return -1;
    }
    if ((size_t)header->command_bytes > image_bytes - sizeof(*header)) {
        snprintf(error, error_bytes, "load-command area extends past end of file");
        return -1;
    }

    size_t offset = sizeof(*header);
    size_t command_end = offset + header->command_bytes;
    size_t duplicate_offset = 0;
    uint32_t reexport_count = 0;
    uint32_t load_count = 0;
    for (uint32_t i = 0; i < header->command_count; ++i) {
        if (command_end - offset < sizeof(macho_load_command)) {
            snprintf(error, error_bytes, "truncated load command header");
            return -1;
        }
        macho_load_command *command = (macho_load_command *)(image + offset);
        if (command->command_bytes < sizeof(*command) ||
            command->command_bytes > command_end - offset ||
            (command->command_bytes & 3u) != 0) {
            snprintf(error, error_bytes, "invalid load-command size");
            return -1;
        }
        if (command->command == MACHO_LC_CODE_SIGNATURE) {
            snprintf(error, error_bytes, "refusing to edit a code-signed Mach-O");
            return -1;
        }
        if (command->command == MACHO_LC_LOAD_DYLIB ||
            command->command == MACHO_LC_REEXPORT_DYLIB) {
            if (matches_name(image + offset, command->command_bytes, wanted)) {
                if (command->command == MACHO_LC_LOAD_DYLIB) {
                    ++load_count;
                    duplicate_offset = offset;
                } else {
                    ++reexport_count;
                }
            }
        }
        offset += command->command_bytes;
    }
    if (offset != command_end) {
        snprintf(error, error_bytes, "load-command count does not cover its declared byte size");
        return -1;
    }
    if (reexport_count != 1 || load_count > 1) {
        snprintf(error, error_bytes,
                 "expected one reexport and at most one duplicate load (found %" PRIu32 ", %" PRIu32 ")",
                 reexport_count, load_count);
        return -1;
    }
    if (load_count == 0) return 0;

    macho_load_command *duplicate = (macho_load_command *)(image + duplicate_offset);
    size_t removed_bytes = duplicate->command_bytes;
    size_t tail_offset = duplicate_offset + removed_bytes;
    memmove(image + duplicate_offset, image + tail_offset, command_end - tail_offset);
    memset(image + command_end - removed_bytes, 0, removed_bytes);
    --header->command_count;
    header->command_bytes -= (uint32_t)removed_bytes;
    *changed = true;
    return 0;
}

static int
fix_file(const char *path, const char *wanted)
{
    int input_fd = open(path, O_RDONLY | O_CLOEXEC | O_NOFOLLOW);
    if (input_fd < 0) {
        perror(path);
        return 1;
    }
    struct stat input_stat;
    if (fstat(input_fd, &input_stat) != 0 || !S_ISREG(input_stat.st_mode) ||
        input_stat.st_size < 0 || (uintmax_t)input_stat.st_size > SIZE_MAX) {
        fprintf(stderr, "%s: expected a regular file with a representable size\n", path);
        close(input_fd);
        return 1;
    }
    size_t image_bytes = (size_t)input_stat.st_size;
    uint8_t *image = malloc(image_bytes == 0 ? 1 : image_bytes);
    if (image == NULL) {
        perror("malloc");
        close(input_fd);
        return 1;
    }
    size_t read_offset = 0;
    while (read_offset < image_bytes) {
        ssize_t amount = read(input_fd, image + read_offset, image_bytes - read_offset);
        if (amount < 0 && errno == EINTR) continue;
        if (amount <= 0) {
            fprintf(stderr, "%s: short read\n", path);
            free(image);
            close(input_fd);
            return 1;
        }
        read_offset += (size_t)amount;
    }

    bool changed = false;
    char error[192];
    if (rewrite_image(image, image_bytes, wanted, &changed, error, sizeof(error)) != 0) {
        fprintf(stderr, "%s: %s\n", path, error);
        free(image);
        close(input_fd);
        return 1;
    }
    if (!changed) {
        printf("%s: already has one UIFoundation reexport and no duplicate load\n", path);
        free(image);
        close(input_fd);
        return 0;
    }

    size_t template_bytes = strlen(path) + sizeof(".macho-fix.XXXXXX");
    char *temporary_path = malloc(template_bytes);
    if (temporary_path == NULL) {
        perror("malloc");
        free(image);
        close(input_fd);
        return 1;
    }
    snprintf(temporary_path, template_bytes, "%s.macho-fix.XXXXXX", path);
    int output_fd = mkstemp(temporary_path);
    if (output_fd < 0) {
        perror(temporary_path);
        free(temporary_path);
        free(image);
        close(input_fd);
        return 1;
    }
    bool ok = fchmod(output_fd, input_stat.st_mode & 07777) == 0 &&
        write_all(output_fd, image, image_bytes) && fsync(output_fd) == 0;
    int saved_errno = errno;
    struct stat current_stat;
    if (ok && (lstat(path, &current_stat) != 0 ||
               current_stat.st_dev != input_stat.st_dev ||
               current_stat.st_ino != input_stat.st_ino)) {
        ok = false;
        saved_errno = EBUSY;
    }
    if (close(output_fd) != 0 && ok) {
        ok = false;
        saved_errno = errno;
    }
    if (ok && rename(temporary_path, path) != 0) {
        ok = false;
        saved_errno = errno;
    }
    if (!ok) {
        unlink(temporary_path);
        fprintf(stderr, "%s: atomic rewrite failed: %s\n", path, strerror(saved_errno));
    } else {
        printf("%s: removed duplicate UIFoundation LC_LOAD_DYLIB\n", path);
    }
    free(temporary_path);
    free(image);
    close(input_fd);
    return ok ? 0 : 1;
}

int
main(int argc, char **argv)
{
    if (argc != 3) {
        fprintf(stderr, "usage: %s <x86_64-AppKit-dylib> <duplicate-install-name>\n", argv[0]);
        return 2;
    }
    return fix_file(argv[1], argv[2]);
}
