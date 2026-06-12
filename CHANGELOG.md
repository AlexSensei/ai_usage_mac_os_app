# Changelog

All notable changes to this project will be documented here.

Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
This project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [Unreleased]

## [0.1.0] — 2025-06-12

### Added

- Menu bar progress bar — color shifts green → yellow → orange → red as usage climbs
- Click-to-open popover (NSPopover) showing per-account usage breakdown
- OpenAI provider — reads `hard_limit_usd` and month-to-date spend via the billing API
- Anthropic provider — reads token usage via `/v1/usage`, estimates cost per model tier
- Google Gemini provider — API key validation; notes billing is in Google Cloud Console
- API keys stored securely in macOS Keychain
- Account management (add / edit / delete) via Settings sheet
- Auto-refresh every 5 minutes with manual refresh button
- Human-readable reset times ("in 5h", "in 3d", absolute date for far future)
- No Dock icon — runs as a pure menu bar agent

[Unreleased]: https://github.com/AlexSensei/ai_usage_mac_os_app/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/AlexSensei/ai_usage_mac_os_app/releases/tag/v0.1.0
