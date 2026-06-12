import Foundation

// Google Gemini / AI Studio usage
// Note: Google does not expose a per-key billing usage REST endpoint.
// Usage appears in Google Cloud Console or AI Studio dashboard.
// This service returns a placeholder that directs users to the dashboard.
struct GeminiService {

    func fetchUsage(account: AccountConfig, apiKey: String) async -> UsageSnapshot {
        // Attempt a models list call to at least verify the key is valid
        let keyValid = await verifyKey(apiKey: apiKey)

        return UsageSnapshot(
            id: account.id,
            provider: .gemini,
            displayName: account.displayName,
            used: 0, limit: 0, unit: .dollars,
            resetDate: nil,
            isLoading: false,
            errorMessage: keyValid
                ? "Usage data not available via API — check aistudio.google.com"
                : "Invalid API key"
        )
    }

    private func verifyKey(apiKey: String) async -> Bool {
        let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models?key=\(apiKey)")!
        var req = URLRequest(url: url)
        req.timeoutInterval = 10
        guard let (_, response) = try? await URLSession.shared.data(for: req),
              let http = response as? HTTPURLResponse else { return false }
        return http.statusCode == 200
    }
}
