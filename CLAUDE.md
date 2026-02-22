# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
swift build          # compile
swift run            # build + launch the app
```

No tests, no linter configured.

## Architecture

Single `@Observable @MainActor class AppViewModel` drives all views. Services are `actor` singletons that shell out via `Process`. Views read from the ViewModel via `@Environment(AppViewModel.self)`.

**Data flow:** `AppViewModel.scan()` → `ProjectScanner` (concurrent `TaskGroup` per folder) → `GitService` + `LanguageDetector` + `PortScanner` (all actors) → `[Project]` written back on main actor. Auto-refresh every 60s via a `Task` loop started in `init`.

**App entry point:** `DevyardApp.swift` — sets activation policy to `.accessory` (no Dock icon), declares a `MenuBarExtra` (`.window` style, 320px popover) and a `Window` scene with id `"main"`. The main window is opened imperatively via `openWindow(id: "main")`.

**Key types:**
- `Project` — value type holding `GitInfo?`, `[Language]`, `Set<AgentConfig>`, `DevyardConfig?`, `detectedDevCommand?`, `runningPort?`
- `DevyardConfig` — decoded from `.devyard.json` if present; `devCommand` field overrides auto-detected dev server command
- `AppSettings` — `@MainActor ObservableObject`, persists watched folder URLs as security-scoped bookmarks in `UserDefaults` with a plain-path fallback

**Dev server detection** (in `ProjectScanner.detectDevCommand`): checks lockfiles to pick package manager (bun > pnpm > yarn > npm), then inspects `package.json` scripts, `Cargo.toml`, `go.mod`, `Makefile`, Python files, `Package.swift`, `Gemfile` in that order. Result stored on `Project.detectedDevCommand`; `Project.effectiveDevCommand` returns the config override if set.

**Launching tools:** all done via `Process` in `AppViewModel`. Ghostty is launched with `--working-directory=<path> -e <shell> -c '<cmd>; exec <shell>'` so the window stays open after the process exits. Falls back to Terminal.app via AppleScript if Ghostty isn't installed.

**Theme:** all colors as `Color.dy*` extensions on `Color` (defined in `Theme.swift`). Fonts via `Font.dy*`. Custom `ButtonStyle` (`DevyardButtonStyle`) has `.primary`, `.secondary`, `.ghost` variants.
