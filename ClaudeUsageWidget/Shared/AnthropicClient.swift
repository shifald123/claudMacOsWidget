import Foundation

actor AnthropicClient {
    private let baseURL = "https://api.anthropic.com/v1/organizations"
    private let apiVersion = "2023-06-01"

    enum ClientError: LocalizedError {
        case noAPIKey
        case invalidURL
        case httpError(Int, String)
        case decodingError(String)

        var errorDescription: String? {
            switch self {
            case .noAPIKey:
                return "No Admin API key configured. Add your key in the app settings."
            case .invalidURL:
                return "Invalid API URL."
            case .httpError(let code, let message):
                return "HTTP \(code): \(message)"
            case .decodingError(let message):
                return "Failed to parse response: \(message)"
            }
        }
    }

    private func getAPIKey() -> String? {
        // Try keychain first, fall back to UserDefaults
        if let key = KeychainHelper.load(key: "admin_api_key") {
            return key
        }
        return AppGroupConstants.sharedDefaults?.string(forKey: AppGroupConstants.apiKeyKey)
    }

    private func makeRequest(url: URL) async throws -> Data {
        guard let apiKey = getAPIKey() else {
            throw ClientError.noAPIKey
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(apiVersion, forHTTPHeaderField: "anthropic-version")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.timeoutInterval = 15

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ClientError.httpError(0, "Invalid response")
        }

        guard 200..<300 ~= httpResponse.statusCode else {
            let body = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw ClientError.httpError(httpResponse.statusCode, body)
        }

        return data
    }

    // MARK: - Usage Report

    func fetchTodayUsage() async throws -> AggregatedUsage {
        let calendar = Calendar.current
        let now = Date()
        let startOfDay = calendar.startOfDay(for: now)
        return try await fetchUsage(from: startOfDay, to: now, periodLabel: "Today")
    }

    func fetchMonthUsage() async throws -> AggregatedUsage {
        let calendar = Calendar.current
        let now = Date()
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now))!
        return try await fetchUsage(from: startOfMonth, to: now, periodLabel: "This Month")
    }

    func fetchUsage(from startDate: Date, to endDate: Date, periodLabel: String) async throws -> AggregatedUsage {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]

        let startStr = formatter.string(from: startDate)
        let endStr = formatter.string(from: endDate)

        var components = URLComponents(string: "\(baseURL)/usage_report/messages")!
        components.queryItems = [
            URLQueryItem(name: "starting_at", value: startStr),
            URLQueryItem(name: "ending_at", value: endStr),
            URLQueryItem(name: "group_by[]", value: "model"),
            URLQueryItem(name: "bucket_width", value: "1d")
        ]

        guard let url = components.url else {
            throw ClientError.invalidURL
        }

        let data = try await makeRequest(url: url)

        let decoder = JSONDecoder()
        let response: UsageReportResponse
        do {
            response = try decoder.decode(UsageReportResponse.self, from: data)
        } catch {
            throw ClientError.decodingError(error.localizedDescription)
        }

        return aggregateUsage(response: response, periodLabel: periodLabel)
    }

    private func aggregateUsage(response: UsageReportResponse, periodLabel: String) -> AggregatedUsage {
        var modelMap: [String: (input: Int, output: Int)] = [:]
        var totalInput = 0
        var totalOutput = 0

        for bucket in response.data {
            for result in bucket.results {
                let model = result.model ?? "unknown"
                let existing = modelMap[model, default: (0, 0)]
                modelMap[model] = (
                    existing.input + result.totalInputTokens,
                    existing.output + result.outputTokens
                )
                totalInput += result.totalInputTokens
                totalOutput += result.outputTokens
            }
        }

        let modelBreakdown = modelMap.map { key, value in
            ModelUsage(model: key, inputTokens: value.input, outputTokens: value.output)
        }.sorted { $0.totalTokens > $1.totalTokens }

        return AggregatedUsage(
            date: Date(),
            totalInputTokens: totalInput,
            totalOutputTokens: totalOutput,
            totalTokens: totalInput + totalOutput,
            modelBreakdown: modelBreakdown,
            periodLabel: periodLabel
        )
    }

    // MARK: - Cost Report

    func fetchMonthCost() async throws -> AggregatedCost {
        let calendar = Calendar.current
        let now = Date()
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now))!

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]

        var components = URLComponents(string: "\(baseURL)/cost_report")!
        components.queryItems = [
            URLQueryItem(name: "starting_at", value: formatter.string(from: startOfMonth)),
            URLQueryItem(name: "ending_at", value: formatter.string(from: now)),
            URLQueryItem(name: "bucket_width", value: "1d")
        ]

        guard let url = components.url else {
            throw ClientError.invalidURL
        }

        let data = try await makeRequest(url: url)

        let decoder = JSONDecoder()
        let response: CostReportResponse
        do {
            response = try decoder.decode(CostReportResponse.self, from: data)
        } catch {
            throw ClientError.decodingError(error.localizedDescription)
        }

        let totalCost = response.data
            .flatMap(\.results)
            .reduce(0.0) { $0 + $1.costInDollars }

        return AggregatedCost(totalCostDollars: totalCost, periodLabel: "This Month")
    }
}
