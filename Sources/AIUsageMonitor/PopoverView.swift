import SwiftUI

struct PopoverView: View {
    @ObservedObject var manager: UsageManager
    @State private var showingSettings = false

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()

            if manager.snapshots.isEmpty && !manager.isRefreshing {
                emptyState
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(manager.snapshots) { snap in
                            UsageRowView(snapshot: snap)
                            if snap.id != manager.snapshots.last?.id {
                                Divider().padding(.leading, 16)
                            }
                        }
                    }
                }
            }

            Divider()
            footer
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(manager: manager)
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Text("AI Usage")
                .font(.headline)
                .fontWeight(.semibold)

            Spacer()

            if let updated = manager.lastRefreshed {
                Text(relativeTime(updated))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Button {
                Task { await manager.refresh() }
            } label: {
                Image(systemName: manager.isRefreshing ? "arrow.triangle.2.circlepath" : "arrow.clockwise")
                    .font(.system(size: 13))
                    .rotationEffect(manager.isRefreshing ? .degrees(360) : .zero)
                    .animation(manager.isRefreshing
                        ? .linear(duration: 1).repeatForever(autoreverses: false)
                        : .default, value: manager.isRefreshing)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "plus.circle.dashed")
                .font(.system(size: 36))
                .foregroundStyle(.tertiary)
            Text("No accounts configured")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("Add Account") { showingSettings = true }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
        }
        .frame(maxWidth: .infinity)
        .padding(32)
    }

    // MARK: - Footer

    private var footer: some View {
        HStack {
            Button {
                showingSettings = true
            } label: {
                Label("Accounts", systemImage: "person.crop.circle")
                    .font(.subheadline)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)

            Spacer()

            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Text("Quit")
                    .font(.subheadline)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private func relativeTime(_ date: Date) -> String {
        let sec = Int(-date.timeIntervalSinceNow)
        if sec < 60 { return "just now" }
        if sec < 3600 { return "\(sec / 60)m ago" }
        return "\(sec / 3600)h ago"
    }
}

// MARK: - Usage row

struct UsageRowView: View {
    let snapshot: UsageSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Provider + status
            HStack {
                providerIcon
                Text(snapshot.displayName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()
                statusBadge
            }

            if snapshot.isLoading {
                loadingBar
            } else if let err = snapshot.errorMessage {
                errorRow(err)
            } else {
                usageContent
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: - Sub-views

    private var providerIcon: some View {
        let (name, color): (String, Color) = {
            switch snapshot.provider {
            case .openAI:    return ("brain", .green)
            case .anthropic: return ("sparkles", .orange)
            case .gemini:    return ("star.circle", .blue)
            }
        }()
        return Image(systemName: name)
            .font(.system(size: 14))
            .foregroundStyle(color)
            .frame(width: 18)
    }

    private var statusBadge: some View {
        Group {
            if snapshot.limit > 0 {
                Text("\(Int(snapshot.progress * 100))%")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(progressColor(snapshot.progress))
                    .fontWeight(.semibold)
            }
        }
    }

    private var usageContent: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Progress bar
            if snapshot.limit > 0 {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(.quaternary)
                            .frame(height: 6)

                        RoundedRectangle(cornerRadius: 3)
                            .fill(progressColor(snapshot.progress))
                            .frame(width: geo.size.width * snapshot.progress, height: 6)
                    }
                }
                .frame(height: 6)
            }

            // Numbers + reset date
            HStack {
                if snapshot.limit > 0 {
                    Text("\(snapshot.formattedUsed) / \(snapshot.formattedLimit)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.primary)
                } else {
                    Text(snapshot.formattedUsed + " used")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.primary)
                }
                Spacer()
                if let reset = snapshot.resetDate {
                    Text("Resets \(resetLabel(reset))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var loadingBar: some View {
        HStack(spacing: 8) {
            ProgressView()
                .controlSize(.small)
            Text("Fetching usage…")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func errorRow(_ message: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "exclamationmark.triangle")
                .font(.caption)
                .foregroundStyle(.orange)
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
    }

    // MARK: - Helpers

    private func progressColor(_ p: Double) -> Color {
        switch p {
        case ..<0.5: return .green
        case ..<0.75: return .yellow
        case ..<0.9: return .orange
        default: return .red
        }
    }

    private func resetLabel(_ date: Date) -> String {
        let diff = date.timeIntervalSinceNow
        if diff <= 0 { return "soon" }
        let hours = Int(diff / 3600)
        if hours < 1 { return "in <1h" }
        if hours < 24 { return "in \(hours)h" }
        let days = hours / 24
        if days < 7 { return "in \(days)d" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
}
