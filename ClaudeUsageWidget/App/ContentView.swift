import SwiftUI

struct ContentView: View {
    @State private var todayUsage: AggregatedUsage?
    @State private var monthUsage: AggregatedUsage?
    @State private var monthCost: AggregatedCost?
    @State private var errorMessage: String?
    @State private var isLoading = false

    private let client = AnthropicClient()

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                headerSection
                if let error = errorMessage {
                    errorSection(error)
                } else if isLoading {
                    loadingSection
                } else {
                    usageCards
                }
            }
            .padding(24)
        }
        .frame(minWidth: 480, minHeight: 520)
        .background(Color(.windowBackgroundColor))
        .task {
            await fetchData()
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Claude Usage")
                    .font(.system(size: 28, weight: .bold))
                Text("Live utilization across Chat, Code & Co-work")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(action: { Task { await fetchData() } }) {
                Image(systemName: "arrow.clockwise")
                    .font(.title3)
            }
            .buttonStyle(.borderless)
            .disabled(isLoading)
        }
    }

    // MARK: - Error

    private func errorSection(_ error: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 40))
                .foregroundStyle(.orange)
            Text(error)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Text("Configure your Admin API key in Settings (\u{2318},)")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(32)
    }

    // MARK: - Loading

    private var loadingSection: some View {
        VStack(spacing: 12) {
            ProgressView()
                .scaleEffect(1.2)
            Text("Fetching usage data...")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(32)
    }

    // MARK: - Usage Cards

    private var usageCards: some View {
        VStack(spacing: 16) {
            // Top row: Today + Month cost
            HStack(spacing: 16) {
                if let today = todayUsage {
                    StatCard(
                        title: "Today",
                        value: today.formattedTotalTokens,
                        subtitle: "tokens",
                        icon: "clock.fill",
                        color: .blue
                    )
                }
                if let cost = monthCost {
                    StatCard(
                        title: "Month Cost",
                        value: cost.formattedCost,
                        subtitle: "USD",
                        icon: "dollarsign.circle.fill",
                        color: .green
                    )
                }
            }

            // Month usage card
            if let month = monthUsage {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "chart.bar.fill")
                            .foregroundStyle(.purple)
                        Text("This Month")
                            .font(.headline)
                        Spacer()
                        Text(month.formattedTotalTokens + " tokens")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    HStack(spacing: 24) {
                        TokenLabel(label: "Input", value: month.formattedInputTokens, color: .blue)
                        TokenLabel(label: "Output", value: month.formattedOutputTokens, color: .orange)
                    }

                    if !month.modelBreakdown.isEmpty {
                        Divider()
                        Text("By Model")
                            .font(.caption)
                            .foregroundStyle(.tertiary)

                        ForEach(month.modelBreakdown) { model in
                            HStack {
                                Circle()
                                    .fill(colorForModel(model.model))
                                    .frame(width: 8, height: 8)
                                Text(model.displayName)
                                    .font(.system(.caption, design: .monospaced))
                                Spacer()
                                Text(model.formattedTokens)
                                    .font(.system(.caption, design: .monospaced))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .padding(16)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            }

            // Last updated
            Text("Last updated: \(Date().formatted(date: .omitted, time: .standard))")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
    }

    // MARK: - Helpers

    private func fetchData() async {
        isLoading = true
        errorMessage = nil

        do {
            async let today = client.fetchTodayUsage()
            async let month = client.fetchMonthUsage()
            async let cost = client.fetchMonthCost()

            todayUsage = try await today
            monthUsage = try await month
            monthCost = try await cost

            // Cache for widget
            if let data = try? JSONEncoder().encode(monthUsage) {
                AppGroupConstants.sharedDefaults?.set(data, forKey: AppGroupConstants.lastUsageDataKey)
            }
            if let data = try? JSONEncoder().encode(monthCost) {
                AppGroupConstants.sharedDefaults?.set(data, forKey: AppGroupConstants.lastCostDataKey)
            }
            AppGroupConstants.sharedDefaults?.set(Date(), forKey: AppGroupConstants.lastFetchDateKey)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    private func colorForModel(_ model: String) -> Color {
        if model.contains("opus") { return .purple }
        if model.contains("sonnet") { return .blue }
        if model.contains("haiku") { return .green }
        return .gray
    }
}

// MARK: - Subviews

struct StatCard: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.system(size: 32, weight: .bold, design: .rounded))
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct TokenLabel: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.system(.caption, design: .monospaced)).bold()
        }
    }
}
