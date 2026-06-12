# AI Usage Monitor

A lightweight macOS menu bar app that tracks your AI API spending and subscription usage across OpenAI, Anthropic, and Google Gemini — all in one glance.

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue?logo=apple)
![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B-orange?logo=swift)
![License: MIT](https://img.shields.io/badge/License-MIT-green)
![Build](https://github.com/AlexSensei/ai_usage_mac_os_app/actions/workflows/build.yml/badge.svg)

---

## What it does

A small progress bar lives in your menu bar. It fills from **green → yellow → orange → red** as your usage climbs toward your limit. Click it to open a popover with a breakdown per account — how much you've spent, your cap, and when the billing period resets.

**Menu bar progress bar:**

```
[████████░░░░]   ← green at 40%, turns red near limit
```

**Popover (click the bar):**

```
┌─────────────────────────────────┐
│  AI Usage                    ↻  │
│  Updated 2m ago                 │
├─────────────────────────────────┤
│  ✦ OpenAI API              45%  │
│  ██████████░░░░░░░░░░░░░░░░░░   │
│  $45.23 / $100.00               │
│  Resets in 14d                  │
├─────────────────────────────────┤
│  ✦ Anthropic API           72%  │
│  ██████████████████░░░░░░░░░░   │
│  $57.60 used  (no cap set)      │
│  Resets in 14d                  │
├─────────────────────────────────┤
│  Accounts                  Quit │
└─────────────────────────────────┘
```

---

## Features

- **Status bar progress bar** — color shifts green → yellow → orange → red
- **Per-account popover** — shows used / limit and human-readable reset time ("in 5h", "in 3d")
- **OpenAI** — reads your `hard_limit_usd` and month-to-date spend via the billing API
- **Anthropic** — reads token usage and estimates dollar cost per model tier (Opus / Sonnet / Haiku)
- **Google Gemini** — validates the API key; notes that billing lives in Google Cloud Console
- **API keys stored in macOS Keychain** — never written to disk in plain text
- **Auto-refresh every 5 minutes** — with a manual refresh button
- **No Dock icon** — runs quietly as a menu bar agent

---

## Requirements

| Requirement | Version |
|---|---|
| macOS | 13 Ventura or later |
| Swift | 5.9 or later |
| Xcode (optional) | 15 or later |

No third-party dependencies. Pure Swift + AppKit + SwiftUI.

---

## Installation

### Option A — Build from source (recommended)

```bash
git clone https://github.com/AlexSensei/ai_usage_mac_os_app.git
cd ai_usage_mac_os_app
swift build -c release
.build/release/AIUsageMonitor
```

To keep it running after closing the terminal, you can add it to **Login Items** (System Settings → General → Login Items) by pointing to the compiled binary.

### Option B — Open in Xcode

```bash
git clone https://github.com/AlexSensei/ai_usage_mac_os_app.git
cd ai_usage_mac_os_app
open Package.swift   # Xcode opens the package automatically
```

Press **⌘R** to run.

### Option C — Releases

Pre-built binaries for Apple Silicon and Intel are attached to each [GitHub Release](https://github.com/AlexSensei/ai_usage_mac_os_app/releases).

---

## Configuration

1. Click the progress bar in the menu bar.
2. Click **Accounts** at the bottom.
3. Click **+ Add Account**, choose a provider, give it a name, and paste your API key.
4. Click **Add** — usage loads within a few seconds.

You can add multiple accounts (e.g. separate OpenAI keys for personal and work).

### Where to get API keys

| Provider | Dashboard |
|---|---|
| OpenAI | [platform.openai.com/api-keys](https://platform.openai.com/api-keys) |
| Anthropic | [console.anthropic.com/settings/keys](https://console.anthropic.com/settings/keys) |
| Google Gemini | [aistudio.google.com/app/apikey](https://aistudio.google.com/app/apikey) |

> **Note (OpenAI):** The billing API works with **user keys** (`sk-...`) and most **project keys** (`sk-proj-...`). Organization-restricted keys may return 403.

> **Note (Anthropic):** The usage API returns token counts per model, which are converted to an approximate dollar cost using Anthropic's published pricing. The actual charge on your invoice may differ slightly due to caching, batch discounts, or pricing changes.

> **Note (Gemini):** Google does not expose a per-key billing endpoint. After validating your key the app will direct you to the [Google Cloud Console](https://console.cloud.google.com/billing) for spend data.

---

## How API keys are stored

Keys are saved in the **macOS Keychain** under the service name `com.aiusagemonitor.apikeys`. Account metadata (provider, display name, enabled state) is saved in `UserDefaults` — no keys are stored there.

You can inspect or delete them any time via **Keychain Access.app** → search for `aiusagemonitor`.

---

## Architecture

```
Sources/AIUsageMonitor/
├── AIUsageMonitorApp.swift     @main SwiftUI App — no windows, just a Settings scene
├── AppDelegate.swift           Hides from Dock, creates the StatusBarController
├── StatusBarController.swift   Owns the NSStatusItem and NSPopover
├── Models.swift                ProviderType, AccountConfig, UsageSnapshot, UsageUnit
├── StorageService.swift        Keychain reads/writes + UserDefaults for account list
├── UsageManager.swift          @MainActor ObservableObject — orchestrates all services
├── OpenAIService.swift         /dashboard/billing/subscription + usage endpoints
├── AnthropicService.swift      /v1/usage endpoint + per-model cost estimation
├── GeminiService.swift         Key validation via the models list endpoint
├── PopoverView.swift           SwiftUI popover — header, per-account rows, footer
└── SettingsView.swift          Add / edit / delete accounts
```

Data flows one way: `UsageManager` fetches from services → publishes `snapshots` → `StatusBarController` redraws the bar image → `PopoverView` re-renders rows.

---

## Contributing

Contributions are very welcome — see [CONTRIBUTING.md](CONTRIBUTING.md) for the full guide.

Quick summary:

1. Fork the repo and create a feature branch (`git checkout -b feat/my-feature`).
2. Make your changes, build with `swift build`, and ensure no warnings are introduced.
3. Open a pull request against `main` with a clear description.

Ideas for good first contributions:

- [ ] Launch-at-login toggle (ServiceManagement framework)
- [ ] Notification when usage crosses a configurable threshold
- [ ] More providers: Mistral, Cohere, Together AI
- [ ] Animated sparkle effect on the bar when fully loaded
- [ ] macOS Sonoma widget

---

## Changelog

See [CHANGELOG.md](CHANGELOG.md).

---

## License

[MIT](LICENSE) — © 2025 AlexSensei
