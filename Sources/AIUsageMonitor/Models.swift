import Foundation

// MARK: - Provider

enum ProviderType: String, CaseIterable, Identifiable, Codable {
    case openAI = "openai"
    case anthropic = "anthropic"
    case gemini = "gemini"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .openAI: return "OpenAI"
        case .anthropic: return "Anthropic"
        case .gemini: return "Google Gemini"
        }
    }

    var apiKeyPlaceholder: String {
        switch self {
        case .openAI: return "sk-..."
        case .anthropic: return "sk-ant-..."
        case .gemini: return "AIza..."
        }
    }

    var apiKeyHint: String {
        switch self {
        case .openAI: return "Project or user API key (sk-...)"
        case .anthropic: return "API key from console.anthropic.com"
        case .gemini: return "API key from aistudio.google.com"
        }
    }
}

// MARK: - Account Configuration (stored, no API key inline)

struct AccountConfig: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var provider: ProviderType
    var displayName: String
    var isEnabled: Bool = true
    // API key stored separately in Keychain, keyed by id
}

// MARK: - Usage Snapshot (ephemeral, not stored)

struct UsageSnapshot: Identifiable {
    var id: UUID         // matches AccountConfig.id
    var provider: ProviderType
    var displayName: String

    var used: Double     // in base unit (dollars or tokens)
    var limit: Double    // 0 = unknown/unlimited
    var unit: UsageUnit

    var resetDate: Date?
    var isLoading: Bool = false
    var errorMessage: String?

    var progress: Double {
        guard limit > 0 else { return 0 }
        return min(1.0, used / limit)
    }

    var formattedUsed: String { unit.format(used) }
    var formattedLimit: String { limit == 0 ? "∞" : unit.format(limit) }
}

enum UsageUnit {
    case dollars
    case tokens
    case messages

    func format(_ value: Double) -> String {
        switch self {
        case .dollars:
            if value >= 1 { return String(format: "$%.2f", value) }
            return String(format: "$%.4f", value)
        case .tokens:
            if value >= 1_000_000 { return String(format: "%.1fM tok", value / 1_000_000) }
            if value >= 1_000 { return String(format: "%.1fK tok", value / 1_000) }
            return "\(Int(value)) tok"
        case .messages:
            return "\(Int(value)) msgs"
        }
    }
}
