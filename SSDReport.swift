import Foundation

struct SSDReport: Encodable, Sendable {
    let disk: String
    let name: String
    let capacityBytes: UInt64
    let measuredAt: Date
    let usedPercent: Int
    let remainingPercent: Int
    let criticalWarning: UInt8
    let availableSparePercent: Int?
    let spareThresholdPercent: Int?
    let lifetimeReadBytes: Decimal
    let lifetimeWrittenBytes: Decimal
    let mediaErrors: Decimal
    let powerOnHours: Decimal

    var attentionNeeded: Bool {
        criticalWarning != 0 || usedPercent >= 100 || mediaErrors > 0
    }

    var condition: String {
        if criticalWarning != 0 { return AppLocalization.text("health.conditionWarning") }
        if usedPercent >= 100 { return AppLocalization.text("health.conditionEnduranceReached") }
        if mediaErrors > 0 { return AppLocalization.text("health.conditionMediaErrors") }
        return AppLocalization.text("health.conditionNormal")
    }

    init(disk: String, name: String, capacityBytes: UInt64, measuredAt: Date, log: [UInt8]) {
        // The SDK guarantees a 512-byte log. The NVMe specification defines little-endian counters.
        func word(at offset: Int) -> UInt64 {
            log[offset..<(offset + 8)].reversed().reduce(0) { ($0 << 8) | UInt64($1) }
        }
        func counter(at offset: Int) -> Decimal {
            let high = word(at: offset + 8)
            let low = word(at: offset)
            let wordRange = Decimal(UInt64.max) + 1
            return Decimal(high) * wordRange + Decimal(low)
        }
        func spareValue(_ value: UInt8) -> Int? { value <= 100 ? Int(value) : nil }

        self.disk = disk
        self.name = name
        self.capacityBytes = capacityBytes
        self.measuredAt = measuredAt
        criticalWarning = log[0]
        availableSparePercent = spareValue(log[3])
        spareThresholdPercent = spareValue(log[4])
        usedPercent = Int(log[5])
        remainingPercent = max(0, 100 - usedPercent)
        lifetimeReadBytes = counter(at: 32) * 512_000
        lifetimeWrittenBytes = counter(at: 48) * 512_000
        powerOnHours = counter(at: 128)
        mediaErrors = counter(at: 160)
    }

    static func read() throws -> SSDReport {
        var device = NVMeSnapshot()
        switch Int(readInternalNVMe(&device)) {
        case NVMeReadOK:
            let disk = withUnsafeBytes(of: &device.bsdName) { bytes in
                String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
            }
            let name = withUnsafeBytes(of: &device.name) { bytes in
                String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
            }
            let log = withUnsafeBytes(of: &device.log) { Array($0) }
            return SSDReport(disk: disk, name: name, capacityBytes: device.capacity, measuredAt: Date(), log: log)
        case NVMeNotFound:
            throw SSDQueryError.notFound
        default:
            throw SSDQueryError.readFailed(device.ioStatus)
        }
    }
}

enum SSDQueryError: LocalizedError {
    case notFound
    case readFailed(UInt32)

    var errorDescription: String? {
        switch self {
        case .notFound: AppLocalization.text("error.noNVMe")
        case .readFailed: AppLocalization.text("error.smartReadFailed")
        }
    }

    var failureReason: String? {
        if case .readFailed(let status) = self, status != 0 { return String(format: "IOKit 0x%08X", status) }
        return nil
    }
}
