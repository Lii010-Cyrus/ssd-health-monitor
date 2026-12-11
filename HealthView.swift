import SwiftUI

@MainActor
final class HealthModel: ObservableObject {
    @Published private(set) var report: SSDReport?
    @Published private(set) var capacity: StorageReport?
    @Published private(set) var isRefreshing = false
    @Published private(set) var error: (any Error)?
    @Published private(set) var capacityError: (any Error)?

    func refresh() {
        guard !isRefreshing else { return }
        isRefreshing = true
        error = nil
        capacityError = nil
        Task {
            let smart = await Task.detached(priority: .userInitiated) { Result { try SSDReport.read() } }.value
            switch smart {
            case .success(let value):
                report = value
            case .failure(let error):
                self.error = error
            }
            if let disk = report?.disk {
                let storage = await Task.detached(priority: .userInitiated) {
                    Result { try StorageReport.read(disk: disk) }
                }.value
                switch storage {
                case .success(let value): capacity = value
                case .failure(let error): capacityError = error
                }
            }
            isRefreshing = false
        }
    }
}

private func number(_ value: Decimal, precision: Int = 0) -> String {
    value.formatted(.number.locale(AppLocalization.locale).precision(.fractionLength(precision)))
}

private func storage(_ bytes: Decimal, precision: Int = 2) -> (value: String, unit: String) {
    let units: [(Decimal, String)] = [
        (1_000_000_000_000, "TB"), (1_000_000_000, "GB"), (1_000_000, "MB"), (1_000, "KB")
    ]
    if let (scale, unit) = units.first(where: { bytes >= $0.0 }) {
        return (number(bytes / scale, precision: precision), unit)
    }
    return (number(bytes), "B")
}

private struct HealthColors {
    let paper: Color
    let ink: Color
    let secondary: Color
    let separator: Color
    let accent: Color
    let good: Color
    let warning: Color

    init(_ scheme: ColorScheme) {
        if scheme == .dark {
            paper = Color(hex: 0x182325)
            ink = Color(hex: 0xEEF6F4)
            secondary = Color(hex: 0xA9C0BD)
            separator = Color(hex: 0x3B5353)
            accent = Color(hex: 0x18796B)
            good = Color(hex: 0xA3EED1)
            warning = Color(hex: 0xFFD198)
        } else {
            paper = Color(hex: 0xEFF4F3)
            ink = Color(hex: 0x162B2C)
            secondary = Color(hex: 0x4C6664)
            separator = Color(hex: 0xCAD8D6)
            accent = Color(hex: 0x0D6E60)
            good = accent
            warning = Color(hex: 0x875219)
        }
    }
}

private extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 255) / 255,
                  green: Double((hex >> 8) & 255) / 255,
                  blue: Double(hex & 255) / 255)
    }
}

struct HealthView: View {
    @ObservedObject var model: HealthModel
    @Environment(\.colorScheme) private var scheme

    private var colors: HealthColors { HealthColors(scheme) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 21) {
                header
                if let report = model.report {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .center, spacing: 31) {
                            dial(report).frame(minWidth: 288)
                            ledger(report).frame(minWidth: 238)
                        }
                        VStack(alignment: .leading, spacing: 24) {
                            dial(report)
                            ledger(report)
                        }
                    }
                    if let error = model.error {
                        Label(AppLocalization.text("status.refreshFailedStale"), systemImage: "exclamationmark.circle")
                            .font(.callout)
                            .foregroundStyle(colors.warning)
                            .help(error.localizedDescription)
                    }
                    if let capacity = model.capacity {
                        StorageSection(report: capacity, colors: colors, isStale: model.capacityError != nil)
                    } else if let capacityError = model.capacityError {
                        VStack(alignment: .leading, spacing: 8) {
                            rule
                            Text(AppLocalization.text("storage.title")).font(.system(size: 16, weight: .semibold))
                                .accessibilityAddTraits(.isHeader)
                            Label(capacityError.localizedDescription, systemImage: "exclamationmark.circle")
                                .font(.callout)
                                .foregroundStyle(colors.warning)
                        }
                    } else if model.isRefreshing {
                        HStack(spacing: 8) {
                            ProgressView().controlSize(.small)
                            Text(AppLocalization.text("status.loadingStorage")).font(.callout)
                        }
                        .foregroundStyle(colors.secondary)
                    }
                    footer(report)
                } else if let error = model.error {
                    emptyPanel(title: AppLocalization.text("status.ssdUnavailable"), symbol: "exclamationmark.circle") {
                        Text(error.localizedDescription)
                        if let reason = (error as? SSDQueryError)?.failureReason {
                            Text(reason).monospacedDigit()
                        }
                    }
                } else {
                    emptyPanel(title: AppLocalization.text("status.loadingSSD"), symbol: nil) {
                        Text(AppLocalization.text("status.readingSMART"))
                    }
                }
            }
            .padding(.horizontal, 31)
            .padding(.top, 13)
            .padding(.bottom, 21)
            .frame(maxWidth: 1020)
            .frame(maxWidth: .infinity)
        }
        .background(colors.paper)
        .foregroundStyle(colors.ink)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 18) {
            VStack(alignment: .leading, spacing: 5) {
                Text(AppLocalization.text("app.name"))
                    .font(.system(size: 31, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
                if let report = model.report {
                    let capacity = storage(Decimal(report.capacityBytes), precision: 1)
                    HStack(spacing: 11) {
                        Text(report.name.isEmpty ? AppLocalization.text("device.internalNVMe") : report.name)
                            .lineLimit(1)
                            .textSelection(.enabled)
                        if report.capacityBytes > 0 {
                            Rectangle().fill(colors.separator).frame(width: 1, height: 12)
                                .accessibilityHidden(true)
                            Text("\(capacity.value) \(capacity.unit)").monospacedDigit()
                                .fixedSize()
                        }
                    }
                    .font(.callout)
                    .foregroundStyle(colors.secondary)
                }
            }
            Spacer(minLength: 0)
            Button(action: model.refresh) {
                Label(model.isRefreshing ? AppLocalization.text("action.refreshing") : AppLocalization.text("action.refresh"), systemImage: "arrow.clockwise")
                    .font(.system(size: 13, weight: .semibold))
                    .padding(.vertical, 3)
                    .frame(minWidth: 82)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(colors.accent)
            .disabled(model.isRefreshing)
            .help(AppLocalization.text("action.refreshHelp"))
            .accessibilityIdentifier("refresh-smart")
        }
    }

    private func dial(_ report: SSDReport) -> some View {
        let foreground = Color(hex: 0xF2FBF7)
        let muted = Color(hex: 0xABC9C4)
        let scaleColor = report.attentionNeeded ? Color(hex: 0xFFD198) : Color(hex: 0x86E6C5)
        let wear = report.usedPercent == 255 ? AppLocalization.text("health.moreThan255") : "\(report.usedPercent)%"
        return VStack(spacing: 0) {
            ZStack {
                DurabilityScale(remaining: report.remainingPercent, color: scaleColor)
                    .accessibilityHidden(true)
                VStack(spacing: 3) {
                    Text(AppLocalization.text("health.remainingEndurance"))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(muted)
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text(report.remainingPercent.formatted())
                            .font(.custom("AvenirNext-DemiBold", size: 76, relativeTo: .largeTitle))
                            .tracking(-3.5)
                            .monospacedDigit()
                        Text("%")
                            .font(.custom("AvenirNext-Medium", size: 31, relativeTo: .title2))
                            .foregroundStyle(scaleColor)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    Text("\(AppLocalization.text("health.enduranceUsed")) \(wear)")
                        .font(.system(size: 13))
                        .monospacedDigit()
                        .foregroundStyle(muted)
                        .padding(.top, 2)
                }
                .offset(y: 1)
            }
            .frame(width: 247, height: 237)
        }
        .frame(maxWidth: .infinity, minHeight: 308)
        .foregroundStyle(foreground)
        .background(Color(hex: 0x142F31), in: RoundedRectangle(cornerRadius: 18))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(AppLocalization.text("health.remainingEndurance"))
        .accessibilityValue("\(report.remainingPercent)% · \(AppLocalization.text("health.enduranceUsed")) \(wear)")
        .accessibilityIdentifier("ssd-endurance")
    }

    private func ledger(_ report: SSDReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(report.condition, systemImage: report.attentionNeeded ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(report.attentionNeeded ? colors.warning : colors.good)
                .accessibilityIdentifier("ssd-condition")
                .padding(.bottom, 2)
            rule
            volumeMetric(AppLocalization.text("health.totalWritten"), bytes: report.lifetimeWrittenBytes, emphasis: true)
            rule
            volumeMetric(AppLocalization.text("health.totalRead"), bytes: report.lifetimeReadBytes, emphasis: false)
            rule
            VStack(spacing: 9) {
                detail(AppLocalization.text("health.availableSpare"), report.availableSparePercent.map { "\($0)%" } ?? AppLocalization.text("common.unavailable"))
                    .help(AppLocalization.text("health.availableSpareHelp"))
                detail(AppLocalization.text("health.mediaErrors"), number(report.mediaErrors))
                detail(AppLocalization.text("health.powerOnHours"), AppLocalization.format("health.hours", number(report.powerOnHours)))
                    .help(AppLocalization.text("health.powerOnHoursHelp"))
            }
        }
        .frame(maxWidth: 405, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func volumeMetric(_ title: String, bytes: Decimal, emphasis: Bool) -> some View {
        let value = storage(bytes)
        let reported = bytes > 0
        return VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(colors.secondary)
            if reported {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(value.value)
                        .font(.custom("AvenirNext-DemiBold", size: emphasis ? 38 : 30, relativeTo: .title))
                        .monospacedDigit()
                    Text(value.unit)
                        .font(.custom("AvenirNext-Medium", size: 15, relativeTo: .body))
                        .foregroundStyle(colors.secondary)
                }
                .textSelection(.enabled)
                .accessibilityHidden(true)
            } else {
                Text(AppLocalization.text("common.unavailable")).font(.title3).accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(reported ? "\(value.value) \(value.unit)" : AppLocalization.text("common.unavailable"))
        .help(AppLocalization.text(emphasis ? "health.hostWriteHelp" : "health.hostReadHelp"))
        .accessibilityIdentifier(emphasis ? "ssd-written" : "ssd-read")
    }

    private func detail(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).foregroundStyle(colors.secondary)
            Spacer(minLength: 9)
            Text(value).monospacedDigit().foregroundStyle(colors.ink)
        }
        .font(.system(size: 12))
        .accessibilityElement(children: .combine)
    }

    private func footer(_ report: SSDReport) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            rule
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                Text(AppLocalization.text("health.enduranceDisclaimer"))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                let timeStyle = Date.FormatStyle.dateTime.hour().minute().second().locale(AppLocalization.locale)
                let lastRead = report.measuredAt.formatted(Calendar.current.isDateInToday(report.measuredAt)
                                                          ? timeStyle : timeStyle.month().day())
                Text("\(AppLocalization.text("status.lastChecked")) \(lastRead)")
                    .monospacedDigit()
                    .fixedSize()
                    .accessibilityIdentifier("ssd-measured-at")
            }
            .font(.system(size: 12))
            .foregroundStyle(colors.secondary)
        }
    }

    private var rule: some View {
        Rectangle().fill(colors.separator).frame(height: 1).accessibilityHidden(true)
    }

    private func emptyPanel<Details: View>(title: String, symbol: String?, @ViewBuilder details: () -> Details) -> some View {
        VStack(spacing: 13) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: 23))
                    .foregroundStyle(colors.warning)
                    .accessibilityHidden(true)
            } else {
                ProgressView().controlSize(.regular)
            }
            Text(title).font(.title3.weight(.semibold))
            VStack(spacing: 5, content: details)
                .font(.callout)
                .foregroundStyle(colors.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(28)
        .frame(maxWidth: .infinity, minHeight: 308)
        .background {
            RoundedRectangle(cornerRadius: 18).strokeBorder(colors.separator, lineWidth: 1)
        }
    }
}

private struct StorageSection: View {
    let report: StorageReport
    let colors: HealthColors
    let isStale: Bool
    @Environment(\.colorScheme) private var scheme

    private struct Segment: Identifiable {
        let id: String
        let bytes: UInt64
        let color: Color
    }

    private var segments: [Segment] {
        [
            Segment(id: AppLocalization.text("storage.dataVolume"), bytes: report.dataBytes, color: Color(hex: 0x1C7369)),
            Segment(id: AppLocalization.text("storage.systemVolume"), bytes: report.systemBytes, color: Color(hex: 0x437F9B)),
            Segment(id: AppLocalization.text("storage.otherSpace"), bytes: report.otherBytes, color: Color(hex: 0xB18959)),
            Segment(id: AppLocalization.text("storage.freeSpace"), bytes: report.freeBytes,
                    color: Color(hex: scheme == .dark ? 0xAFC8C1 : 0xC6DAD3))
        ]
    }

    private func size(_ value: UInt64) -> String {
        let amount = storage(Decimal(value), precision: 1)
        return amount.value + " " + amount.unit
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Rectangle().fill(colors.separator).frame(height: 1).accessibilityHidden(true)
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(AppLocalization.text("storage.title"))
                    .font(.system(size: 17, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
                if isStale {
                    Text(AppLocalization.text("status.showingPreviousReading")).font(.caption).foregroundStyle(colors.warning)
                }
                Spacer(minLength: 0)
                Text("\(AppLocalization.text("storage.available")) \(size(report.freeBytes))")
                    .font(.system(size: 17, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(colors.good)
                    .accessibilityIdentifier("ssd-free-space")
            }
            GeometryReader { size in
                HStack(spacing: 0) {
                    ForEach(segments) { segment in
                        Rectangle().fill(segment.color)
                            .frame(width: size.size.width * Double(segment.bytes) / Double(report.capacityBytes))
                    }
                }
            }
            .frame(height: 12)
            .clipShape(Capsule())
            .accessibilityHidden(true)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 0) {
                    ForEach(segments) { legend($0).frame(maxWidth: .infinity, alignment: .leading) }
                }
                LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading),
                                    GridItem(.flexible(), alignment: .leading)], spacing: 10) {
                    ForEach(segments) { legend($0) }
                }
            }
            Text("\(AppLocalization.text("storage.container")) \(size(report.capacityBytes)) · \(AppLocalization.text("storage.used")) \(size(report.usedBytes))")
                .font(.system(size: 12))
                .foregroundStyle(colors.secondary)
                .monospacedDigit()
                .accessibilityIdentifier("ssd-storage-scope")
                .help(AppLocalization.text("storage.breakdownHelp"))
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("ssd-storage")
    }

    private func legend(_ segment: Segment) -> some View {
        HStack(alignment: .top, spacing: 7) {
            RoundedRectangle(cornerRadius: 2).fill(segment.color)
                .frame(width: 8, height: 8)
                .overlay(RoundedRectangle(cornerRadius: 2).strokeBorder(colors.separator.opacity(0.55)))
                .padding(.top, 4)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(segment.id)
                    .foregroundStyle(colors.secondary)
                Text(size(segment.bytes))
                    .fontWeight(.semibold)
                    .monospacedDigit()
            }
        }
        .font(.system(size: 12))
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityElement(children: .combine)
    }
}

private struct DurabilityScale: View {
    let remaining: Int
    let color: Color

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let outer = min(size.width, size.height) * 0.46
            for index in 0..<100 {
                let angle = (146.0 + 248.0 * Double(index) / 99) * .pi / 180
                let major = index.isMultiple(of: 10) || index == 99
                let inner = outer - (major ? 12 : 7)
                func point(_ radius: Double) -> CGPoint {
                    CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                }
                var tick = Path()
                tick.move(to: point(inner))
                tick.addLine(to: point(outer))
                context.stroke(tick, with: .color(index < remaining ? color : Color(hex: 0x547371)),
                               style: StrokeStyle(lineWidth: major ? 1.7 : 1.15, lineCap: .round))
            }
        }
    }
}
