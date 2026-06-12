import SwiftUI

struct SettingsView: View {
    @ObservedObject var manager: UsageManager
    @Environment(\.dismiss) private var dismiss

    @State private var accounts: [AccountConfig] = []
    @State private var apiKeys: [UUID: String] = [:]
    @State private var showAddSheet = false
    @State private var editingAccount: AccountConfig?

    var body: some View {
        VStack(spacing: 0) {
            // Title bar
            HStack {
                Text("Accounts")
                    .font(.headline)
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.return)
            }
            .padding(16)

            Divider()

            if accounts.isEmpty {
                emptyState
            } else {
                List {
                    ForEach($accounts) { $account in
                        AccountRow(
                            account: $account,
                            apiKey: Binding(
                                get: { apiKeys[account.id] ?? "" },
                                set: { apiKeys[account.id] = $0 }
                            ),
                            onDelete: { delete(id: account.id) }
                        )
                    }
                }
                .listStyle(.inset)
            }

            Divider()

            HStack {
                Button {
                    showAddSheet = true
                } label: {
                    Label("Add Account", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Spacer()

                Button("Save") { save() }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.accentColor)
            }
            .padding(16)
        }
        .frame(width: 400, height: 360)
        .onAppear { loadAccounts() }
        .sheet(isPresented: $showAddSheet) {
            AddAccountView { config, key in
                accounts.append(config)
                apiKeys[config.id] = key
            }
        }
    }

    // MARK: - Actions

    private func loadAccounts() {
        accounts = manager.getAccounts()
        for acc in accounts {
            apiKeys[acc.id] = manager.apiKey(for: acc.id)
        }
    }

    private func delete(id: UUID) {
        manager.deleteAccount(id: id)
        accounts.removeAll { $0.id == id }
        apiKeys.removeValue(forKey: id)
    }

    private func save() {
        for account in accounts {
            manager.updateAccount(account, apiKey: apiKeys[account.id])
        }
        dismiss()
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "person.crop.circle.badge.plus")
                .font(.system(size: 40))
                .foregroundStyle(.tertiary)
            Text("No accounts yet")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Account row

struct AccountRow: View {
    @Binding var account: AccountConfig
    @Binding var apiKey: String
    var onDelete: () -> Void

    @State private var showKey = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Toggle("", isOn: $account.isEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.small)

                VStack(alignment: .leading, spacing: 2) {
                    TextField("Display name", text: $account.displayName)
                        .textFieldStyle(.roundedBorder)
                        .font(.subheadline)
                    Text(account.provider.displayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button(role: .destructive) { onDelete() } label: {
                    Image(systemName: "trash")
                        .foregroundStyle(.red.opacity(0.8))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 4) {
                Group {
                    if showKey {
                        TextField(account.provider.apiKeyPlaceholder, text: $apiKey)
                    } else {
                        SecureField(account.provider.apiKeyPlaceholder, text: $apiKey)
                    }
                }
                .textFieldStyle(.roundedBorder)
                .font(.system(.caption, design: .monospaced))

                Button {
                    showKey.toggle()
                } label: {
                    Image(systemName: showKey ? "eye.slash" : "eye")
                        .font(.caption)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Add account sheet

struct AddAccountView: View {
    var onAdd: (AccountConfig, String) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var provider: ProviderType = .openAI
    @State private var displayName = ""
    @State private var apiKey = ""
    @State private var showKey = false

    var body: some View {
        VStack(spacing: 0) {
            Text("Add Account")
                .font(.headline)
                .padding(16)

            Divider()

            Form {
                Picker("Provider", selection: $provider) {
                    ForEach(ProviderType.allCases) { p in
                        Text(p.displayName).tag(p)
                    }
                }
                .onChange(of: provider) { newValue in
                    if displayName.isEmpty || ProviderType.allCases.map(\.displayName).contains(displayName) {
                        displayName = newValue.displayName
                    }
                }

                TextField("Display Name", text: $displayName)

                HStack(spacing: 4) {
                    Group {
                        if showKey {
                            TextField(provider.apiKeyPlaceholder, text: $apiKey)
                        } else {
                            SecureField(provider.apiKeyPlaceholder, text: $apiKey)
                        }
                    }
                    .font(.system(.body, design: .monospaced))
                    Button {
                        showKey.toggle()
                    } label: {
                        Image(systemName: showKey ? "eye.slash" : "eye")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                }

                Text(provider.apiKeyHint)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .formStyle(.grouped)
            .padding(8)

            Divider()

            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.escape)
                Spacer()
                Button("Add") {
                    let name = displayName.isEmpty ? provider.displayName : displayName
                    let config = AccountConfig(provider: provider, displayName: name)
                    onAdd(config, apiKey)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(apiKey.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(16)
        }
        .frame(width: 380, height: 320)
        .onAppear { displayName = provider.displayName }
    }
}
