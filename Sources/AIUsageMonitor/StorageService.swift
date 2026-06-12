import Foundation
import Security

// MARK: - Keychain

struct KeychainService {
    private static let service = "com.aiusagemonitor.apikeys"

    static func save(key: String, value: String) {
        guard let data = value.data(using: .utf8) else { return }
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: key
        ]
        SecItemDelete(query as CFDictionary)
        var add = query
        add[kSecValueData] = data
        SecItemAdd(add as CFDictionary, nil)
    }

    static func load(key: String) -> String? {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: key,
            kSecReturnData: true,
            kSecMatchLimit: kSecMatchLimitOne
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete(key: String) {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: key
        ]
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - Accounts storage (UserDefaults, no sensitive data)

struct StorageService {
    private static let accountsKey = "aiusagemonitor.accounts"

    func loadAccounts() -> [AccountConfig] {
        guard let data = UserDefaults.standard.data(forKey: Self.accountsKey) else { return [] }
        return (try? JSONDecoder().decode([AccountConfig].self, from: data)) ?? []
    }

    func saveAccounts(_ accounts: [AccountConfig]) {
        guard let data = try? JSONEncoder().encode(accounts) else { return }
        UserDefaults.standard.set(data, forKey: Self.accountsKey)
    }

    func apiKey(for accountId: UUID) -> String? {
        KeychainService.load(key: accountId.uuidString)
    }

    func saveApiKey(_ key: String, for accountId: UUID) {
        KeychainService.save(key: accountId.uuidString, value: key)
    }

    func deleteApiKey(for accountId: UUID) {
        KeychainService.delete(key: accountId.uuidString)
    }
}
