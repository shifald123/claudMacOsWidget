import Foundation

// MARK: - Usage Report Response

struct UsageReportResponse: Codable {
    let data: [UsageBucket]
    let hasMore: Bool
    let nextPage: String?

    enum CodingKeys: String, CodingKey {
        case data
        case hasMore = "has_more"
        case nextPage = "next_page"
    }
}

struct UsageBucket: Codable {
    let startingAt: String
    let endingAt: String
    let results: [UsageResult]

    enum CodingKeys: String, CodingKey {
        case startingAt = "starting_at"
        case endingAt = "ending_at"
        case results
    }
}

struct UsageResult: Codable {
    let model: String?
    let serviceTier: String?
    let speed: String?
    let uncachedInputTokens: Int
    let cacheReadInputTokens: Int
    let cacheCreation: CacheCreation?
    let outputTokens: Int
    let serverToolUse: ServerToolUse?

    enum CodingKeys: String, CodingKey {
        case model
        case serviceTier = "service_tier"
        case speed
        case uncachedInputTokens = "uncached_input_tokens"
        case cacheReadInputTokens = "cache_read_input_tokens"
        case cacheCreation = "cache_creation"
        case outputTokens = "output_tokens"
        case serverToolUse = "server_tool_use"
    }

    var totalInputTokens: Int {
        uncachedInputTokens + cacheReadInputTokens + (cacheCreation?.totalTokens ?? 0)
    }

    var totalTokens: Int {
        totalInputTokens + outputTokens
    }
}

struct CacheCreation: Codable {
    let ephemeral5mInputTokens: Int?
    let ephemeral1hInputTokens: Int?

    enum CodingKeys: String, CodingKey {
        case ephemeral5mInputTokens = "ephemeral_5m_input_tokens"
        case ephemeral1hInputTokens = "ephemeral_1h_input_tokens"
    }

    var totalTokens: Int {
        (ephemeral5mInputTokens ?? 0) + (ephemeral1hInputTokens ?? 0)
    }
}

struct ServerToolUse: Codable {
    let webSearchRequests: Int?

    enum CodingKeys: String, CodingKey {
        case webSearchRequests = "web_search_requests"
    }
}

// MARK: - Aggregated Usage for Display

struct AggregatedUsage: Codable {
    let date: Date
    let totalInputTokens: Int
    let totalOutputTokens: Int
    let totalTokens: Int
    let modelBreakdown: [ModelUsage]
    let periodLabel: String

    var formattedTotalTokens: String {
        formatTokenCount(totalTokens)
    }

    var formattedInputTokens: String {
        formatTokenCount(totalInputTokens)
    }

    var formattedOutputTokens: String {
        formatTokenCount(totalOutputTokens)
    }

    private func formatTokenCount(_ count: Int) -> String {
        if count >= 1_000_000_000 {
            return String(format: "%.1fB", Double(count) / 1_000_000_000)
        } else if count >= 1_000_000 {
            return String(format: "%.1fM", Double(count) / 1_000_000)
        } else if count >= 1_000 {
            return String(format: "%.1fK", Double(count) / 1_000)
        }
        return "\(count)"
    }
}

struct ModelUsage: Codable, Identifiable {
    var id: String { model }
    let model: String
    let inputTokens: Int
    let outputTokens: Int

    var totalTokens: Int { inputTokens + outputTokens }

    var displayName: String {
        let parts = model.split(separator: "-")
        if parts.count >= 2 {
            let name = parts[0...1].joined(separator: " ").capitalized
            if parts.count > 2 {
                return "\(name) \(parts[2...].joined(separator: "."))"
            }
            return name
        }
        return model
    }

    var formattedTokens: String {
        if totalTokens >= 1_000_000 {
            return String(format: "%.1fM", Double(totalTokens) / 1_000_000)
        } else if totalTokens >= 1_000 {
            return String(format: "%.1fK", Double(totalTokens) / 1_000)
        }
        return "\(totalTokens)"
    }
}

// MARK: - Cost Report

struct CostReportResponse: Codable {
    let data: [CostBucket]

    enum CodingKeys: String, CodingKey {
        case data
    }
}

struct CostBucket: Codable {
    let startingAt: String
    let endingAt: String
    let results: [CostResult]

    enum CodingKeys: String, CodingKey {
        case startingAt = "starting_at"
        case endingAt = "ending_at"
        case results
    }
}

struct CostResult: Codable {
    let description: String?
    let workspaceId: String?
    let totalCostUsdCents: String

    enum CodingKeys: String, CodingKey {
        case description
        case workspaceId = "workspace_id"
        case totalCostUsdCents = "total_cost_usd_cents"
    }

    var costInDollars: Double {
        (Double(totalCostUsdCents) ?? 0) / 100.0
    }
}

struct AggregatedCost: Codable {
    let totalCostDollars: Double
    let periodLabel: String

    var formattedCost: String {
        String(format: "$%.2f", totalCostDollars)
    }
}
