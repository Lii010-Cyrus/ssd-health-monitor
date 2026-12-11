import Foundation

struct StorageReport: Encodable, Sendable {
    let container: String
    let capacityBytes: UInt64
    let freeBytes: UInt64
    let dataBytes: UInt64
    let systemBytes: UInt64
    let otherBytes: UInt64

    var usedBytes: UInt64 { capacityBytes - freeBytes }

    static func read(disk: String) throws -> StorageReport {
        guard !disk.isEmpty else { throw StorageQueryError.noContainer }
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/diskutil")
        process.arguments = ["apfs", "list", "-plist"]
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        process.standardInput = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            throw StorageQueryError.readFailed
        }
        let timeout = DispatchWorkItem {
            if process.isRunning { process.terminate() }
        }
        DispatchQueue.global().asyncAfter(deadline: .now() + 8, execute: timeout)
        defer { timeout.cancel() }

        let bytes = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw StorageQueryError.readFailed }
        let inventory: APFSInventory
        do {
            inventory = try PropertyListDecoder().decode(APFSInventory.self, from: bytes)
        } catch {
            throw StorageQueryError.readFailed
        }

        let onDisk = inventory.containers.filter { entry in
            !entry.stores.isEmpty && entry.stores.allSatisfy { store in
                store.device == disk || store.device.hasPrefix(disk + "s")
            }
        }
        let systemContainers = onDisk.filter { entry in
            entry.volumes.contains { $0.roles.contains("Data") }
                && entry.volumes.contains { $0.roles.contains("System") }
        }
        guard let main = (systemContainers.isEmpty ? onDisk : systemContainers).max(by: { $0.capacity < $1.capacity })
        else { throw StorageQueryError.noContainer }
        guard main.capacity > 0, main.free <= main.capacity else { throw StorageQueryError.readFailed }
        let used = main.capacity - main.free
        let data = main.used(by: "Data")
        let system = main.used(by: "System")
        // APFS free space is shared. Count it once at the container level.
        guard data <= used, system <= used - data else { throw StorageQueryError.readFailed }
        return StorageReport(container: main.reference, capacityBytes: main.capacity,
                             freeBytes: main.free, dataBytes: data, systemBytes: system,
                             otherBytes: used - data - system)
    }
}

enum StorageQueryError: LocalizedError {
    case noContainer
    case readFailed

    var errorDescription: String? {
        switch self {
        case .noContainer: AppLocalization.text("error.noAPFS")
        case .readFailed: AppLocalization.text("error.apfsReadFailed")
        }
    }
}

private struct APFSInventory: Decodable {
    let containers: [Container]
    enum CodingKeys: String, CodingKey { case containers = "Containers" }

    struct Container: Decodable {
        let reference: String
        let capacity: UInt64
        let free: UInt64
        let stores: [Store]
        let volumes: [Volume]

        enum CodingKeys: String, CodingKey {
            case reference = "ContainerReference"
            case capacity = "CapacityCeiling"
            case free = "CapacityFree"
            case stores = "PhysicalStores"
            case volumes = "Volumes"
        }

        func used(by role: String) -> UInt64 {
            volumes.lazy.filter { $0.roles.contains(role) }.reduce(0) { $0 + $1.used }
        }
    }

    struct Store: Decodable {
        let device: String
        enum CodingKeys: String, CodingKey { case device = "DeviceIdentifier" }
    }

    struct Volume: Decodable {
        let used: UInt64
        let roles: [String]
        enum CodingKeys: String, CodingKey {
            case used = "CapacityInUse"
            case roles = "Roles"
        }
    }
}
