import Foundation

struct AnthropicService {

    // MARK: - Public

    func fetchUsage(account: AccountConfig, apiKey: String) async -> UsageSnapshot {
        var snap = UsageSnapshot(
            id: account.id,
            provider: .anthropic,
            displayName: account.displayName,
            used: 0, limit: 0, unit: .dollars,
            resetDate: nil, isLoading: true
        )

        do {
            let result = try await fetchOrganizationUsage(apiKey: apiKey)
            snap.used = result.totalDollars
            snap.limit = 0          // Anthropic doesn't expose spend limits via API
            snap.unit = .dollars
            snap.resetDate = result.periodEnd
            snap.isLoading = false
        } catch {
            snap.isLoading = false
            snap.errorMessage = errorMessage(from: error)
        }

        return snap
    }

    // MARK: - Organization usage

    private struct UsageResult {
        var totalDollars: Double
        var periodEnd: Date?
    }

    private func fetchOrganizationUsage(apiKey: String) async throws -> UsageResult {
        // Anthropic's usage API — available since 2024-05
        // Returns token counts per model for a billing period
        let cal = Calendar.current
        let now = Date()
        let startOfMonth = cal.date(from: cal.dateComponents([.year, .month], from: now)) ?? now

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]

        var components = URLComponents(string: "https://api.anthropic.com/v1/usage")!
        components.queryItems = [
            .init(name: "start_time", value: formatter.string(from: startOfMonth))
        ]

        var req = URLRequest(url: components.url!)
        req.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        req.timeoutInterval = 15

        let (data, response) = try await URLSession.shared.data(for: req)
        try validate(response: response, data: data)

        return parseUsageResponse(data: data, periodStart: startOfMonth)
    }

    private func parseUsageResponse(data: Data, periodStart: Date) -> UsageResult {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return UsageResult(totalDollars: 0, periodEnd: nil)
        }

        // If the response has a direct cost field (some API versions)
        if let totalCost = json["total_cost"] as? Double {
            return UsageResult(totalDollars: totalCost, periodEnd: nextMonthStart(from: periodStart))
        }

        // Aggregate token usage across models and compute approximate cost
        var totalDollars = 0.0
        if let items = json["data"] as? [[String: Any]] {
            for item in items {
                let model = item["model"] as? String ?? ""
                let inputTokens = (item["input_tokens"] as? Double) ?? 0
                let outputTokens = (item["output_tokens"] as? Double) ?? 0
                totalDollars += approximateCost(model: model, inputTokens: inputTokens, outputTokens: outputTokens)
            }
        }

        return UsageResult(totalDollars: totalDollars, periodEnd: nextMonthStart(from: periodStart))
    }

    // Approximate pricing (USD per million tokens) — update as Anthropic changes pricing
    private func approximateCost(model: String, inputTokens: Double, outputTokens: Double) -> Double {
        let m = model.lowercased()
        let (inputMTok, outputMTok): (Double, Double)
        if m.contains("opus") {
            (inputMTok, outputMTok) = (15.0, 75.0)
        } else if m.contains("sonnet") {
            (inputMTok, outputMTok) = (3.0, 15.0)
        } else if m.contains("haiku") {
            (inputMTok, outputMTok) = (0.25, 1.25)
        } else {
            (inputMTok, outputMTok) = (3.0, 15.0)
        }
        return (inputTokens / 1_000_000) * inputMTok + (outputTokens / 1_000_000) * outputMTok
    }

    // MARK: - Helpers

    private func validate(response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else { throw APIError.invalidResponse }
        guard http.statusCode == 200 else {
            let body = String(data: data, encoding: .utf8) ?? ""
            let msg = extractErrorMessage(from: body) ?? "HTTP \(http.statusCode)"
            throw APIError.httpError(msg)
        }
    }

    private func extractErrorMessage(from body: String) -> String? {
        guard let data = body.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let error = json["error"] as? [String: Any],
              let message = error["message"] as? String else { return nil }
        return message
    }

    private func nextMonthStart(from date: Date) -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        var comps = cal.dateComponents([.year, .month], from: date)
        comps.month = (comps.month ?? 1) + 1
        return cal.date(from: comps) ?? date.addingTimeInterval(30 * 86400)
    }
}
