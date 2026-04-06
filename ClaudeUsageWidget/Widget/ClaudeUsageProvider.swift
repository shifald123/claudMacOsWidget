import WidgetKit
import SwiftUI

struct UsageEntry: TimelineEntry {
    let date: Date
    let todayUsage: AggregatedUsage?
    let monthUsage: AggregatedUsage?
    let monthCost: AggregatedCost?
    let error: String?

    static var placeholder: UsageEntry {
        UsageEntry(
            date: Date(),
            todayUsage: AggregatedUsage(
                date: Date(),
                totalInputTokens: 1_250_000,
                totalOutputTokens: 830_000,
                totalTokens: 2_080_000,
                modelBreakdown: [
                    ModelUsage(model: "claude-sonnet-4-6", inputTokens: 800_000, outputTokens: 500_000),
                    ModelUsage(model: "claude-opus-4-6", inputTokens: 450_000, outputTokens: 330_000)
                ],
                periodLabel: "Today"
            ),
            monthUsage: AggregatedUsage(
                date: Date(),
                totalInputTokens: 45_000_000,
                totalOutputTokens: 28_000_000,
                totalTokens: 73_000_000,
                modelBreakdown: [],
                periodLabel: "This Month"
            ),
            monthCost: AggregatedCost(totalCostDollars: 142.57, periodLabel: "This Month"),
            error: nil
        )
    }
}

struct ClaudeUsageProvider: TimelineProvider {
    private let client = AnthropicClient()

    func placeholder(in context: Context) -> UsageEntry {
        .placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping (UsageEntry) -> Void) {
        if context.isPreview {
            completion(.placeholder)
            return
        }
        // Try cached data first for snappy snapshot
        if let entry = loadCachedEntry() {
            completion(entry)
        } else {
            completion(.placeholder)
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<UsageEntry>) -> Void) {
        Task {
            let entry: UsageEntry

            do {
                async let today = client.fetchTodayUsage()
                async let month = client.fetchMonthUsage()
                async let cost = client.fetchMonthCost()

                let todayResult = try await today
                let monthResult = try await month
                let costResult = try await cost

                entry = UsageEntry(
                    date: Date(),
                    todayUsage: todayResult,
                    monthUsage: monthResult,
                    monthCost: costResult,
                    error: nil
                )

                // Cache for next snapshot
                cacheEntry(today: todayResult, month: monthResult, cost: costResult)
            } catch {
                // Fall back to cached data or show error
                if let cached = loadCachedEntry() {
                    entry = cached
                } else {
                    entry = UsageEntry(
                        date: Date(),
                        todayUsage: nil,
                        monthUsage: nil,
                        monthCost: nil,
                        error: error.localizedDescription
                    )
                }
            }

            // Refresh every 15 minutes
            let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date())!
            let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
            completion(timeline)
        }
    }

    // MARK: - Caching

    private func cacheEntry(today: AggregatedUsage, month: AggregatedUsage, cost: AggregatedCost) {
        let defaults = AppGroupConstants.sharedDefaults
        if let data = try? JSONEncoder().encode(today) {
            defaults?.set(data, forKey: "widget_today_usage")
        }
        if let data = try? JSONEncoder().encode(month) {
            defaults?.set(data, forKey: AppGroupConstants.lastUsageDataKey)
        }
        if let data = try? JSONEncoder().encode(cost) {
            defaults?.set(data, forKey: AppGroupConstants.lastCostDataKey)
        }
        defaults?.set(Date(), forKey: AppGroupConstants.lastFetchDateKey)
    }

    private func loadCachedEntry() -> UsageEntry? {
        let defaults = AppGroupConstants.sharedDefaults
        let decoder = JSONDecoder()

        let today: AggregatedUsage? = defaults?.data(forKey: "widget_today_usage")
            .flatMap { try? decoder.decode(AggregatedUsage.self, from: $0) }
        let month: AggregatedUsage? = defaults?.data(forKey: AppGroupConstants.lastUsageDataKey)
            .flatMap { try? decoder.decode(AggregatedUsage.self, from: $0) }
        let cost: AggregatedCost? = defaults?.data(forKey: AppGroupConstants.lastCostDataKey)
            .flatMap { try? decoder.decode(AggregatedCost.self, from: $0) }

        guard today != nil || month != nil else { return nil }

        return UsageEntry(
            date: defaults?.object(forKey: AppGroupConstants.lastFetchDateKey) as? Date ?? Date(),
            todayUsage: today,
            monthUsage: month,
            monthCost: cost,
            error: nil
        )
    }
}
