#ifndef NVME_HEALTH_H
#define NVME_HEALTH_H

#include <stdint.h>

typedef struct {
    char name[128];
    char bsdName[32];
    uint64_t capacity;
    uint32_t ioStatus;
    uint8_t log[512];
} NVMeSnapshot;

enum { NVMeReadOK, NVMeNotFound, NVMeReadFailed };
int readInternalNVMe(NVMeSnapshot *snapshot);

#endif
