// SPDX-License-Identifier: MIT
#define _POSIX_C_SOURCE 200809L
#include "NSPasteboardService.h"

#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#ifndef PATH_MAX
#define PATH_MAX 4096
#endif
#ifndef O_NOFOLLOW
#define O_NOFOLLOW 0
#endif

#define PB_NAME_LIMIT 200u
#define PB_HEADER_SIZE 32u

static const unsigned char pb_magic[8] = {'P','B','S','V','C','0','1',0};
static pthread_mutex_t pb_process_lock = PTHREAD_MUTEX_INITIALIZER;

static int set_lock(int descriptor, short lock_type, int wait)
{
    struct flock lock = {0};
    lock.l_type = lock_type;
    lock.l_whence = SEEK_SET;
    int operation = wait ? F_SETLKW : F_SETLK;
    while (fcntl(descriptor, operation, &lock) != 0) {
        if (errno != EINTR || !wait)
            return errno;
    }
    return 0;
}

static int valid_name(const char *name)
{
    size_t length;
    if (name == NULL || (length = strlen(name)) == 0 || length > PB_NAME_LIMIT ||
        strcmp(name, ".") == 0 || strcmp(name, "..") == 0)
        return 0;
    for (size_t i = 0; i < length; ++i) {
        unsigned char c = (unsigned char)name[i];
        if (!((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') ||
              (c >= '0' && c <= '9') || c == '-' || c == '_' || c == '.'))
            return 0;
    }
    return 1;
}

static int make_paths(const char *base, uid_t uid, const char *name,
                      char *directory, size_t directory_size,
                      char *record, size_t record_size,
                      char *lock, size_t lock_size)
{
    int n;
    if (base == NULL || base[0] != '/' || !valid_name(name))
        return EINVAL;
    n = snprintf(directory, directory_size, "%s/pears-pasteboard-%u",
                 base, (unsigned)uid);
    if (n < 0 || (size_t)n >= directory_size)
        return ENAMETOOLONG;
    n = snprintf(record, record_size, "%s/%s.pbs", directory, name);
    if (n < 0 || (size_t)n >= record_size)
        return ENAMETOOLONG;
    n = snprintf(lock, lock_size, "%s/%s.lock", directory, name);
    if (n < 0 || (size_t)n >= lock_size)
        return ENAMETOOLONG;
    return 0;
}

static int ensure_directory(const char *path, uid_t uid)
{
    struct stat st;
    if (mkdir(path, 0700) != 0 && errno != EEXIST)
        return errno;
    if (lstat(path, &st) != 0)
        return errno;
    if (!S_ISDIR(st.st_mode) || st.st_uid != uid || (st.st_mode & 0077) != 0)
        return EPERM;
    return 0;
}

static int lock_name(const char *base, uid_t uid, const char *name,
                     int *descriptor, char *record, size_t record_size)
{
    if (pthread_mutex_lock(&pb_process_lock) != 0)
        return EBUSY;
    char directory[PATH_MAX];
    char lock[PATH_MAX];
    int error = make_paths(base, uid, name, directory, sizeof(directory),
                           record, record_size, lock, sizeof(lock));
    if (error != 0) {
        pthread_mutex_unlock(&pb_process_lock);
        return error;
    }
    error = ensure_directory(directory, uid);
    if (error != 0) {
        pthread_mutex_unlock(&pb_process_lock);
        return error;
    }
    int fd = open(lock, O_CREAT | O_RDWR | O_NOFOLLOW, 0600);
    if (fd < 0) {
        error = errno;
        pthread_mutex_unlock(&pb_process_lock);
        return error;
    }
    error = set_lock(fd, F_WRLCK, 1);
    if (error != 0) {
        close(fd);
        pthread_mutex_unlock(&pb_process_lock);
        return error;
    }
    *descriptor = fd;
    return 0;
}

static void unlock_name(int descriptor)
{
    (void)set_lock(descriptor, F_UNLCK, 0);
    close(descriptor);
    (void)pthread_mutex_unlock(&pb_process_lock);
}

static void put_u32(unsigned char *p, uint32_t value)
{
    for (unsigned i = 0; i < 4; ++i)
        p[i] = (unsigned char)(value >> (i * 8));
}

static uint32_t get_u32(const unsigned char *p)
{
    uint32_t value = 0;
    for (unsigned i = 0; i < 4; ++i)
        value |= (uint32_t)p[i] << (i * 8);
    return value;
}

static void put_u64(unsigned char *p, uint64_t value)
{
    for (unsigned i = 0; i < 8; ++i)
        p[i] = (unsigned char)(value >> (i * 8));
}

static uint64_t get_u64(const unsigned char *p)
{
    uint64_t value = 0;
    for (unsigned i = 0; i < 8; ++i)
        value |= (uint64_t)p[i] << (i * 8);
    return value;
}

static int read_locked(const char *path, PBServiceRecord *record)
{
    memset(record, 0, sizeof(*record));
    int fd = open(path, O_RDONLY | O_NOFOLLOW);
    if (fd < 0)
        return errno == ENOENT ? 0 : errno;
    struct stat st;
    if (fstat(fd, &st) != 0) {
        int error = errno;
        close(fd);
        return error;
    }
    if (!S_ISREG(st.st_mode) || st.st_size < (off_t)PB_HEADER_SIZE ||
        st.st_size > (off_t)(PB_HEADER_SIZE + PB_SERVICE_MAX_BYTES)) {
        close(fd);
        return EBADMSG;
    }
    unsigned char header[PB_HEADER_SIZE];
    size_t got = 0;
    while (got < sizeof(header)) {
        ssize_t n = read(fd, header + got, sizeof(header) - got);
        if (n <= 0) {
            int error = n < 0 ? errno : EBADMSG;
            close(fd);
            return error;
        }
        got += (size_t)n;
    }
    uint32_t payload_size = get_u32(header + 20);
    uint32_t type_count = get_u32(header + 24);
    if (memcmp(header, pb_magic, sizeof(pb_magic)) != 0 ||
        payload_size > PB_SERVICE_MAX_BYTES || type_count > PB_SERVICE_MAX_TYPES ||
        st.st_size != (off_t)(PB_HEADER_SIZE + payload_size)) {
        close(fd);
        return EBADMSG;
    }
    unsigned char *payload = payload_size == 0 ? NULL : malloc(payload_size);
    if (payload_size != 0 && payload == NULL) {
        close(fd);
        return ENOMEM;
    }
    got = 0;
    while (got < payload_size) {
        ssize_t n = read(fd, payload + got, payload_size - got);
        if (n <= 0) {
            int error = n < 0 ? errno : EBADMSG;
            free(payload);
            close(fd);
            return error;
        }
        got += (size_t)n;
    }
    close(fd);
    record->generation = get_u64(header + 8);
    record->type_count = type_count;
    record->payload = payload;
    record->payload_size = payload_size;
    return 0;
}

static int write_locked(const char *path, uint64_t generation, uint32_t types,
                        const unsigned char *payload, size_t payload_size)
{
    if (payload_size > PB_SERVICE_MAX_BYTES || types > PB_SERVICE_MAX_TYPES ||
        (payload_size != 0 && payload == NULL))
        return EFBIG;
    unsigned char header[PB_HEADER_SIZE] = {0};
    memcpy(header, pb_magic, sizeof(pb_magic));
    put_u64(header + 8, generation);
    put_u32(header + 20, (uint32_t)payload_size);
    put_u32(header + 24, types);
    char temporary[PATH_MAX];
    int n = snprintf(temporary, sizeof(temporary), "%s.%u.%u.tmp",
                     path, (unsigned)getpid(), (unsigned)rand());
    if (n < 0 || (size_t)n >= sizeof(temporary))
        return ENAMETOOLONG;
    int fd = open(temporary, O_CREAT | O_EXCL | O_WRONLY | O_NOFOLLOW, 0600);
    if (fd < 0)
        return errno;
    const unsigned char *parts[] = {header, payload};
    size_t lengths[] = {sizeof(header), payload_size};
    int error = 0;
    for (unsigned part = 0; part < 2 && error == 0; ++part) {
        size_t offset = 0;
        while (offset < lengths[part]) {
            ssize_t count = write(fd, parts[part] + offset, lengths[part] - offset);
            if (count < 0 && errno == EINTR)
                continue;
            if (count <= 0) {
                error = count < 0 ? errno : EIO;
                break;
            }
            offset += (size_t)count;
        }
    }
    if (error == 0 && fsync(fd) != 0)
        error = errno;
    if (close(fd) != 0 && error == 0)
        error = errno;
    if (error == 0 && rename(temporary, path) != 0)
        error = errno;
    if (error == 0) {
        char directory[PATH_MAX];
        size_t path_length = strlen(path);
        if (path_length >= sizeof(directory))
            error = ENAMETOOLONG;
        else {
            memcpy(directory, path, path_length + 1);
            char *separator = strrchr(directory, '/');
            if (separator != NULL) {
                *separator = '\0';
                int directory_fd = open(directory, O_RDONLY);
                if (directory_fd < 0)
                    error = errno;
                else {
                    if (fsync(directory_fd) != 0)
                        error = errno;
                    close(directory_fd);
                }
            }
        }
    }
    if (error != 0)
        unlink(temporary);
    return error;
}

int pb_service_read(const char *temporary_directory, uid_t uid,
                    const char *name, PBServiceRecord *record)
{
    if (record == NULL)
        return EINVAL;
    char path[PATH_MAX];
    int fd;
    int error = lock_name(temporary_directory, uid, name, &fd, path, sizeof(path));
    if (error != 0)
        return error;
    error = read_locked(path, record);
    unlock_name(fd);
    return error;
}

int pb_service_transact(const char *temporary_directory, uid_t uid,
                        const char *name, PBServiceTransform transform,
                        void *context, uint64_t *generation)
{
    if (transform == NULL)
        return EINVAL;
    char path[PATH_MAX];
    int fd;
    int error = lock_name(temporary_directory, uid, name, &fd, path, sizeof(path));
    if (error != 0)
        return error;
    PBServiceRecord current;
    error = read_locked(path, &current);
    if (error == 0) {
        unsigned char *replacement = NULL;
        size_t replacement_size = 0;
        uint32_t replacement_types = 0;
        uint64_t next_generation = current.generation + 1;
        if (next_generation == 0)
            error = EOVERFLOW;
        else
            error = transform(context, current.payload, current.payload_size,
                current.generation, &replacement, &replacement_size,
                &replacement_types, &next_generation);
        if (error == 0)
            error = write_locked(path, next_generation, replacement_types,
                                 replacement, replacement_size);
        free(replacement);
        if (error == 0 && generation != NULL)
            *generation = next_generation;
    }
    pb_service_record_dispose(&current);
    unlock_name(fd);
    return error;
}

int pb_service_remove(const char *temporary_directory, uid_t uid, const char *name)
{
    char path[PATH_MAX];
    int fd;
    int error = lock_name(temporary_directory, uid, name, &fd, path, sizeof(path));
    if (error != 0)
        return error;
    if (unlink(path) != 0 && errno != ENOENT)
        error = errno;
    unlock_name(fd);
    return error;
}

void pb_service_record_dispose(PBServiceRecord *record)
{
    if (record == NULL)
        return;
    free(record->payload);
    memset(record, 0, sizeof(*record));
}
