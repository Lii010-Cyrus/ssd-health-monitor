#include "NVMeHealth.h"
#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/IOKitLib.h>
#include <IOKit/storage/nvme/NVMeSMARTLibExternal.h>
#include <string.h>

_Static_assert(sizeof(NVMeSMARTData) == 512, "Unexpected NVMe SMART data size");

static CFTypeRef property(io_registry_entry_t entry, CFStringRef key) {
    return IORegistryEntryCreateCFProperty(entry, key, kCFAllocatorDefault, 0);
}

static int flag(io_registry_entry_t entry, CFStringRef key) {
    CFTypeRef value = property(entry, key);
    int present = value && CFEqual(value, kCFBooleanTrue);
    if (value) CFRelease(value);
    return present;
}

static void copyString(CFTypeRef value, char *output, size_t size) {
    if (value && CFGetTypeID(value) == CFStringGetTypeID()) {
        CFStringGetCString((CFStringRef)value, output, (CFIndex)size, kCFStringEncodingUTF8);
    }
}

static CFTypeRef dictionaryValue(CFTypeRef dictionary, CFStringRef key) {
    return dictionary && CFGetTypeID(dictionary) == CFDictionaryGetTypeID()
        ? CFDictionaryGetValue((CFDictionaryRef)dictionary, key) : NULL;
}

static int internalDevice(io_registry_entry_t entry) {
    CFTypeRef protocol = property(entry, CFSTR("Protocol Characteristics"));
    CFTypeRef location = dictionaryValue(protocol, CFSTR("Physical Interconnect Location"));
    int isInternal = location && CFEqual(location, CFSTR("Internal"));
    if (protocol) CFRelease(protocol);
    return isInternal;
}

static IOReturn readLog(io_service_t device, uint8_t output[512]) {
    IOCFPlugInInterface **plugin = NULL;
    SInt32 score = 0;
    IOReturn status = IOCreatePlugInInterfaceForService(
        device, kIONVMeSMARTUserClientTypeID, kIOCFPlugInInterfaceID, &plugin, &score);
    if (status != kIOReturnSuccess || !plugin) {
        return status ? status : kIOReturnUnsupported;
    }

    IONVMeSMARTInterface **smart = NULL;
    HRESULT result = (*plugin)->QueryInterface(
        plugin, CFUUIDGetUUIDBytes(kIONVMeSMARTInterfaceID), (LPVOID *)&smart);
    if (result == S_OK && smart) {
        NVMeSMARTData data = {0};
        status = (*smart)->SMARTReadData(smart, &data);
        if (status == kIOReturnSuccess) {
            const uint8_t zero[512] = {0};
            if (memcmp(&data, zero, sizeof(data)) != 0) {
                memcpy(output, &data, sizeof(data));
            } else {
                status = kIOReturnBadMedia;
            }
        }
        (*smart)->Release(smart);
    } else {
        status = kIOReturnUnsupported;
    }
    IODestroyPlugInInterface(plugin);
    return status;
}

static void describe(io_registry_entry_t media, io_registry_entry_t device, NVMeSnapshot *snapshot) {
    CFTypeRef characteristics = property(device, CFSTR("Device Characteristics"));
    copyString(dictionaryValue(characteristics, CFSTR("Product Name")),
               snapshot->name, sizeof(snapshot->name));
    if (characteristics) CFRelease(characteristics);
    if (!snapshot->name[0]) {
        io_name_t name = {0};
        if (IORegistryEntryGetName(media, name) == kIOReturnSuccess) {
            strlcpy(snapshot->name, name, sizeof(snapshot->name));
        }
    }

    CFTypeRef bsdName = property(media, CFSTR("BSD Name"));
    copyString(bsdName, snapshot->bsdName, sizeof(snapshot->bsdName));
    if (bsdName) CFRelease(bsdName);
    CFTypeRef size = property(media, CFSTR("Size"));
    if (size && CFGetTypeID(size) == CFNumberGetTypeID()) {
        int64_t capacity = 0;
        if (CFNumberGetValue((CFNumberRef)size, kCFNumberSInt64Type, &capacity) && capacity > 0) {
            snapshot->capacity = (uint64_t)capacity;
        }
    }
    if (size) CFRelease(size);
}

int readInternalNVMe(NVMeSnapshot *snapshot) {
    memset(snapshot, 0, sizeof(*snapshot));
    io_iterator_t mediaList = IO_OBJECT_NULL;
    kern_return_t status = IOServiceGetMatchingServices(
        kIOMainPortDefault, IOServiceMatching("IOMedia"), &mediaList);
    if (status != kIOReturnSuccess) {
        snapshot->ioStatus = (uint32_t)status;
        return NVMeReadFailed;
    }

    int result = NVMeNotFound;
    io_registry_entry_t media;
    while (result != NVMeReadOK && (media = IOIteratorNext(mediaList))) {
        if (flag(media, CFSTR("Whole"))) {
            io_registry_entry_t device = IO_OBJECT_NULL;
            IORegistryEntryGetParentEntry(media, kIOServicePlane, &device);
            while (device) {
                if (flag(device, CFSTR(kIOPropertyNVMeSMARTCapableKey)) && internalDevice(device)) {
                    status = readLog(device, snapshot->log);
                    if (status == kIOReturnSuccess) {
                        describe(media, device, snapshot);
                        result = NVMeReadOK;
                    } else {
                        result = NVMeReadFailed;
                        snapshot->ioStatus = (uint32_t)status;
                    }
                    IOObjectRelease(device);
                    break;
                }
                io_registry_entry_t parent = IO_OBJECT_NULL;
                IORegistryEntryGetParentEntry(device, kIOServicePlane, &parent);
                IOObjectRelease(device);
                device = parent;
            }
        }
        IOObjectRelease(media);
    }
    IOObjectRelease(mediaList);
    return result;
}
