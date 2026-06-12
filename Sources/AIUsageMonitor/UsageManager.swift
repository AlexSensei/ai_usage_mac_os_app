import Foundation
import Combine

@MainActor
final class UsageManager: ObservableObject {
    @Published var snapshots: [UsageSnapshot] = []
    @Published var isRefreshing = false
    @Published var lastRefreshed: Date?

    private var accounts: [AccountConfig] = []
    private let storage = StorageService()
    private var refreshTimer: Timer?
    private let refreshInterval: TimeInterval = 300 // 5 minutes

    init() {
        accounts = storage.loadAccounts()
        scheduleTimer()
        Task { await refresh() }
    }

    // MARK: - Computed

    var overallProgress: Double {
        let active = snapshots.filter { !$0.isLoading && $0.errorMessage == nil && $0.limit > 0 }
        return active.map(\.progress).max() ?? 0
    }

    // MARK: - Refresh

    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true

        // Mark all as loading
        for i in snapshots.indices { snapshots[i].isLoading = true }

        var results: [UsageSnapshot] = []

        await withTaskGroup(of: UsageSnapshot.self) { group in
            for account in accounts where account.isEnabled {
                let key = storage.apiKey(for: account.id) ?? ""
                switch account.provider {
                case .openAI:
                    group.addTask { await OpenAIService().fetchUsage(account: account, apiKey: key) }
                case .anthropic:
                    group.addTask { await AnthropicService().fetchUsage(account: account, apiKey: key) }
                case .gemini:
                    group.addTask { await GeminiService().fetchUsage(account: account, apiKey: key) }
                }
            }
            for await snap in group { results.append(snap) }
        }

        // Preserve ordering from accounts list
        let orderedIds = accounts.map(\.id)
        results.sort { (orderedIds.firstIndex(of: $0.id) ?? 0) < (orderedIds.firstIndex(of: $1.id) ?? 0) }

        snapshots = results
        isRefreshing = false
        lastRefreshed = Date()
    }

    // MARK: - Account management

    func addAccount(_ config: AccountConfig, apiKey: String) {
        accounts.append(config)
        storage.saveAccounts(accounts)
        storage.saveApiKey(apiKey, for: config.id)
        Task { await refresh() }
    }

    func updateAccount(_ config: AccountConfig, apiKey: String?) {
        if let idx = accounts.firstIndex(where: { $0.id == config.id }) {
            accounts[idx] = config
            storage.saveAccounts(accounts)
        }
        if let key = apiKey {
            storage.saveApiKey(key, for: config.id)
        }
        Task { await refresh() }
    }

    func deleteAccount(id: UUID) {
        accounts.removeAll { $0.id == id }
        storage.saveAccounts(accounts)
        storage.deleteApiKey(for: id)
        snapshots.removeAll { $0.id == id }
    }

    func getAccounts() -> [AccountConfig] { accounts }

    func apiKey(for accountId: UUID) -> String {
        storage.apiKey(for: accountId) ?? ""
    }

    // MARK: - Timer

    private func scheduleTimer() {
        refreshTimer = Timer.scheduledTimer(withTimeInterval: refreshInterval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in await self?.refresh() }
        }
    }
}
