# Contributing to AI Usage Monitor

Thank you for taking the time to contribute! This document covers everything you need to get from zero to a merged pull request.

---

## Table of Contents

- [Code of Conduct](#code-of-conduct)
- [Getting Started](#getting-started)
- [Development Setup](#development-setup)
- [How to Contribute](#how-to-contribute)
  - [Reporting Bugs](#reporting-bugs)
  - [Requesting Features](#requesting-features)
  - [Submitting a Pull Request](#submitting-a-pull-request)
- [Adding a New Provider](#adding-a-new-provider)
- [Style Guide](#style-guide)
- [Commit Messages](#commit-messages)

---

## Code of Conduct

This project follows the [Contributor Covenant Code of Conduct](CODE_OF_CONDUCT.md). By participating you agree to uphold it.

---

## Getting Started

```bash
git clone https://github.com/AlexSensei/ai_usage_mac_os_app.git
cd ai_usage_mac_os_app
swift build          # verify everything compiles
```

Requirements: macOS 13+, Swift 5.9+ (ships with Xcode 15+).

---

## Development Setup

### Using Xcode (recommended for UI work)

```bash
open Package.swift
```

Xcode will resolve the package and present the source tree. Press **⌘R** to run.

### Using the terminal

```bash
swift build             # debug build
swift build -c release  # release build
.build/debug/AIUsageMonitor
```

The app appears in the menu bar immediately. There is no Dock icon.

### Useful shortcuts while developing

| Action | How |
|---|---|
| Reload usage | Click the ↻ button in the popover |
| Open Settings | Click **Accounts** in the popover footer |
| Quit | Click **Quit** in the popover footer |

---

## How to Contribute

### Reporting Bugs

1. Search [existing issues](https://github.com/AlexSensei/ai_usage_mac_os_app/issues) first.
2. If your bug is new, open a **Bug Report** issue and fill in the template.
3. Include: macOS version, Swift version (`swift --version`), steps to reproduce, and what you expected vs. what happened.

### Requesting Features

Open a **Feature Request** issue and describe:

- The problem you're trying to solve.
- The solution you'd like.
- Any alternatives you considered.

### Submitting a Pull Request

1. Fork the repo.
2. Create a branch: `git checkout -b feat/your-feature` or `fix/your-bug`.
3. Make your changes (see style guide below).
4. Build and verify: `swift build -c release` — zero warnings expected.
5. Push and open a PR against `main`.

**PR checklist:**

- [ ] `swift build -c release` passes with no warnings
- [ ] New provider? Follow [Adding a New Provider](#adding-a-new-provider)
- [ ] No API keys, credentials, or personal data committed
- [ ] PR description explains *why*, not just *what*

---

## Adding a New Provider

1. Add a case to `ProviderType` in `Models.swift` — fill in `displayName`, `apiKeyPlaceholder`, and `apiKeyHint`.
2. Create `Sources/AIUsageMonitor/YourProviderService.swift` modelled on `OpenAIService.swift`:
   - `func fetchUsage(account: AccountConfig, apiKey: String) async -> UsageSnapshot`
   - Return a `UsageSnapshot` with `isLoading: false` and either populated data or an `errorMessage`.
3. Add a `case` to the `switch account.provider` block in `UsageManager.swift`.
4. Update the provider icon mapping in `PopoverView.swift` (`providerIcon` computed property).
5. Update the **Supported Providers** table in `README.md`.

That's it — the rest of the UI and storage plumbing is generic.

---

## Style Guide

- **Swift conventions** — follow [Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/).
- **No force unwraps** (`!`) in production paths — use `guard`, `if let`, or `??`.
- **Concurrency** — network calls go in `async` functions; UI updates run on `@MainActor`.
- **Comments** — only when the *why* is non-obvious. No docstrings describing what the code already says.
- **No new dependencies** — the project is intentionally dependency-free; please discuss in an issue before adding any.

---

## Commit Messages

Use the imperative mood and keep the subject line under 72 characters:

```
Add Mistral API provider

Implement MistralService using the /v1/usage endpoint.
Pricing approximated from their published rate card.
```

Prefix with a type when helpful: `feat:`, `fix:`, `docs:`, `refactor:`, `chore:`.
