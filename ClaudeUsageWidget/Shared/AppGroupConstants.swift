import Foundation

enum AppGroupConstants {
    static let suiteName = "group.com.claudeusage.widget"
    static let apiKeyKey = "anthropic_admin_api_key"
    static let lastUsageDataKey = "last_usage_data"
    static let lastCostDataKey = "last_cost_data"
    static let lastFetchDateKey = "last_fetch_date"

    static var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: suiteName)
    }
}
