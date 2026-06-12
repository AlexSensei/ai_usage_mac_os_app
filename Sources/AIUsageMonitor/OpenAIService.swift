import Foundation

struct OpenAIService {

    // MARK: - Public

    func fetchUsage(account: AccountConfig, apiKey: String) async -> UsageSnapshot {
        var snap = UsageSnapshot(
            id: account.id,
            provider: .openAI,
            displayName: account.displayName,
            used: 0, limit: 0, unit: .dollars,
            resetDate: nil, isLoading: true
        )

        do {
            let sub = try await fetchSubscription(apiKey: apiKey)
            let usage = try await fetchBillingUsage(apiKey: apiKey, billingCycleStart: sub.cycleStart)
            snap.used = usage / 100.0          // cents → dollars
            snap.limit = sub.hardLimitUSD
            snap.resetDate = sub.cycleEnd
            snap.isLoading = false
        } catch {
            snap.isLoading = false
            snap.errorMessage = errorMessage(from: error)
        }

        return snap
    }

    // MARK: - Subscription

    private struct Subscription {
        var hardLimitUSD: Double
        var cycleStart: Date
        var cycleEnd: Date
    }

    private func fetchSubscription(apiKey: String) async throws -> Subscription {
        let url = URL(string: "https://api.openai.com/v1/dashboard/billing/subscription")!
        var req = URLRequest(url: url)
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.timeoutInterval = 15

        let (data, response) = try await URLSession.shared.data(for: req)
        try validate(response: response, data: data)

        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
        let hardLimit = (json["hard_limit_usd"] as? Double) ?? 0

        // access_until is the end of the current billing period
        let accessUntil = (json["access_until"] as? TimeInterval).map(Date.init(timeIntervalSince1970:))
        let cycleEnd = accessUntil ?? nextMonthStart()
        let cycleStart = monthStart(before: cycleEnd)

        return Subscription(hardLimitUSD: hardLimit, cycleStart: cycleStart, cycleEnd: cycleEnd)
    }

    // MARK: - Usage

    private func fetchBillingUsage(apiKey: String, billingCycleStart: Date) async throws -> Double {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")

        let start = formatter.string(from: billingCycleStart)
        let end = formatter.string(from: Date())

        var components = URLComponents(string: "https://api.openai.com/v1/dashboard/billing/usage")!
        components.queryItems = [
            .init(name: "start_date", value: start),
            .init(name: "end_date", value: end)
        ]

        var req = URLRequest(url: components.url!)
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.timeoutInterval = 15

        let (data, response) = try await URLSession.shared.data(for: req)
        try validate(response: response, data: data)

        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
        return (json["total_usage"] as? Double) ?? 0  // in cents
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

    private func monthStart(before date: Date) -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let comps = cal.dateComponents([.year, .month], from: date)
        return cal.date(from: comps) ?? date.addingTimeInterval(-30 * 86400)
    }

    private func nextMonthStart() -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let now = Date()
        var comps = cal.dateComponents([.year, .month], from: now)
        comps.month = (comps.month ?? 1) + 1
        return cal.date(from: comps) ?? now.addingTimeInterval(30 * 86400)
    }
}

// MARK: - Shared error types

enum APIError: LocalizedError {
    case invalidResponse
    case httpError(String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse: return "Invalid response"
        case .httpError(let msg): return msg
        }
    }
}

func errorMessage(from error: Error) -> String {
    if let api = error as? APIError { return api.localizedDescription }
    let ns = error as NSError
    if ns.code == NSURLErrorNotConnectedToInternet { return "No internet connection" }
    if ns.code == NSURLErrorTimedOut { return "Request timed out" }
    return error.localizedDescription
}
