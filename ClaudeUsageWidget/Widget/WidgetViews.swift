import SwiftUI
import WidgetKit

struct ClaudeUsageWidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    var entry: UsageEntry

    var body: some View {
        switch family {
        case .systemSmall:
            SmallWidgetView(entry: entry)
        case .systemMedium:
            MediumWidgetView(entry: entry)
        case .systemLarge:
            LargeWidgetView(entry: entry)
        default:
            SmallWidgetView(entry: entry)
        }
    }
}

// MARK: - Small Widget

struct SmallWidgetView: View {
    let entry: UsageEntry

    var body: some View {
        if let error = entry.error {
            VStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.title2)
                    .foregroundStyle(.orange)
                Text("Setup Required")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        } else {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 4) {
                    Image(systemName: "sparkle")
                        .font(.caption)
                        .foregroundStyle(.purple)
                    Text("Claude")
                        .font(.system(.caption, weight: .semibold))
                }

                if let today = entry.todayUsage {
                    Text(today.formattedTotalTokens)
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .minimumScaleFactor(0.6)
                    Text("tokens today")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if let cost = entry.monthCost {
                    HStack {
                        Text(cost.formattedCost)
                            .font(.system(.caption, weight: .semibold, design: .rounded))
                            .foregroundStyle(.green)
                        Text("this month")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Medium Widget

struct MediumWidgetView: View {
    let entry: UsageEntry

    var body: some View {
        if let error = entry.error {
            HStack {
                Image(systemName: "exclamationmark.triangle")
                    .font(.title)
                    .foregroundStyle(.orange)
                VStack(alignment: .leading) {
                    Text("Claude Usage")
                        .font(.headline)
                    Text("Open app to configure API key")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } else {
            HStack(spacing: 16) {
                // Left: Today stats
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 4) {
                        Image(systemName: "sparkle")
                            .font(.caption)
                            .foregroundStyle(.purple)
                        Text("Claude Usage")
                            .font(.system(.caption, weight: .semibold))
                    }

                    if let today = entry.todayUsage {
                        Text(today.formattedTotalTokens)
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .minimumScaleFactor(0.6)
                        Text("tokens today")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    HStack(spacing: 12) {
                        if let today = entry.todayUsage {
                            MiniStat(label: "In", value: today.formattedInputTokens, color: .blue)
                            MiniStat(label: "Out", value: today.formattedOutputTokens, color: .orange)
                        }
                    }
                }

                Divider()

                // Right: Month stats + cost
                VStack(alignment: .leading, spacing: 6) {
                    Text("This Month")
                        .font(.system(.caption2, weight: .medium))
                        .foregroundStyle(.secondary)

                    if let month = entry.monthUsage {
                        Text(month.formattedTotalTokens)
                            .font(.system(.title2, weight: .bold, design: .rounded))
                        Text("tokens")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    if let cost = entry.monthCost {
                        HStack(spacing: 4) {
                            Image(systemName: "dollarsign.circle.fill")
                                .font(.caption2)
                                .foregroundStyle(.green)
                            Text(cost.formattedCost)
                                .font(.system(.caption, weight: .semibold, design: .rounded))
                        }
                    }

                    Text(entry.date.formatted(date: .omitted, time: .shortened))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }
}

// MARK: - Large Widget

struct LargeWidgetView: View {
    let entry: UsageEntry

    var body: some View {
        if let error = entry.error {
            VStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.largeTitle)
                    .foregroundStyle(.orange)
                Text("Setup Required")
                    .font(.headline)
                Text("Open the Claude Usage app and add your Admin API key in Settings.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding()
        } else {
            VStack(alignment: .leading, spacing: 12) {
                // Header
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkle")
                            .foregroundStyle(.purple)
                        Text("Claude Usage")
                            .font(.system(.headline, weight: .bold))
                    }
                    Spacer()
                    Text(entry.date.formatted(date: .omitted, time: .shortened))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }

                // Stats row
                HStack(spacing: 0) {
                    StatBlock(
                        title: "Today",
                        value: entry.todayUsage?.formattedTotalTokens ?? "--",
                        subtitle: "tokens",
                        color: .blue
                    )
                    Spacer()
                    StatBlock(
                        title: "This Month",
                        value: entry.monthUsage?.formattedTotalTokens ?? "--",
                        subtitle: "tokens",
                        color: .purple
                    )
                    Spacer()
                    StatBlock(
                        title: "Cost",
                        value: entry.monthCost?.formattedCost ?? "--",
                        subtitle: "this month",
                        color: .green
                    )
                }

                Divider()

                // Token breakdown
                if let today = entry.todayUsage {
                    HStack(spacing: 16) {
                        TokenBar(label: "Input", value: today.totalInputTokens, total: today.totalTokens, color: .blue)
                        TokenBar(label: "Output", value: today.totalOutputTokens, total: today.totalTokens, color: .orange)
                    }
                }

                Divider()

                // Model breakdown
                Text("Models")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if let models = entry.todayUsage?.modelBreakdown, !models.isEmpty {
                    ForEach(models.prefix(5)) { model in
                        HStack {
                            Circle()
                                .fill(colorForModel(model.model))
                                .frame(width: 8, height: 8)
                            Text(model.displayName)
                                .font(.system(.caption, design: .monospaced))
                                .lineLimit(1)
                            Spacer()
                            Text(model.formattedTokens)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(.secondary)
                        }
                    }
                } else {
                    Text("No model data yet")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }

                Spacer(minLength: 0)
            }
        }
    }

    private func colorForModel(_ model: String) -> Color {
        if model.contains("opus") { return .purple }
        if model.contains("sonnet") { return .blue }
        if model.contains("haiku") { return .green }
        return .gray
    }
}

// MARK: - Shared Components

struct MiniStat: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 3) {
                Circle().fill(color).frame(width: 4, height: 4)
                Text(label).font(.system(size: 9)).foregroundStyle(.tertiary)
            }
            Text(value)
                .font(.system(.caption2, weight: .semibold, design: .monospaced))
        }
    }
}

struct StatBlock: View {
    let title: String
    let value: String
    let subtitle: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(.title3, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .minimumScaleFactor(0.6)
            Text(subtitle)
                .font(.system(size: 9))
                .foregroundStyle(.tertiary)
        }
    }
}

struct TokenBar: View {
    let label: String
    let value: Int
    let total: Int
    let color: Color

    private var fraction: CGFloat {
        guard total > 0 else { return 0 }
        return CGFloat(value) / CGFloat(total)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(Int(fraction * 100))%")
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(color.opacity(0.15))
                        .frame(height: 6)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(color)
                        .frame(width: geo.size.width * fraction, height: 6)
                }
            }
            .frame(height: 6)
        }
    }
}

// MARK: - Previews

#Preview("Small", as: .systemSmall) {
    ClaudeUsageWidget()
} timeline: {
    UsageEntry.placeholder
}

#Preview("Medium", as: .systemMedium) {
    ClaudeUsageWidget()
} timeline: {
    UsageEntry.placeholder
}

#Preview("Large", as: .systemLarge) {
    ClaudeUsageWidget()
} timeline: {
    UsageEntry.placeholder
}
