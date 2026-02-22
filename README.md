# devyard

A macOS menu bar app that acts as a command center for your local projects. Scans a folder of repos, shows git status at a glance, and lets you open any project in Claude Code, Cursor, or Ghostty in one click.

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-black) ![Swift](https://img.shields.io/badge/Swift-5.9%2B-F05138)

## Features

- **Menu bar popover** — quick overview of all projects sorted by last commit
- **Main window** — searchable, filterable project list with a detail panel
- **Git status** — branch, dirty state, ahead/behind remote, last commit age
- **Language detection** — identifies top languages per project by file count
- **Agent config badges** — detects `CLAUDE.md`, `.cursorrules`, `AGENTS.md`, etc.
- **Dev server detection** — infers the right command (`npm run dev`, `cargo run`, etc.) from project files
- **One-click launch** — open in Claude Code, Cursor, or Ghostty; run the dev server directly
- **Port detection** — shows if a dev server is already running on a known port

## Requirements

- macOS 14 (Sonoma) or later
- Swift 5.9+ (comes with Xcode Command Line Tools — no Xcode IDE needed)

## Setup

```bash
# Install Swift if you don't have it
xcode-select --install

# Clone and run
git clone https://github.com/yourname/devyard
cd devyard
swift run
```

The app appears in the menu bar. On first launch it defaults to watching `~/dev`. Use **Add Folder** to watch additional directories.

## Usage

**Menu bar** — click the icon for a quick list. Right-click any project for a context menu.

**Main window** — click **Open** in the popover or press the keyboard shortcuts below.

| Shortcut | Action |
|---|---|
| `⌘O` | Open selected project in Claude Code |
| `⌘R` | Refresh all projects |
| `⌘F` | Focus search |

**Run Dev Server** — detected automatically from project files. Override by adding a `.devyard.json` to any project:

```json
{
  "name": "My App",
  "description": "Optional description",
  "devCommand": "pnpm run dev:local"
}
```

## How It Works

On launch (and every 60 seconds) devyard scans each watched folder, runs `git status`/`git log` per repo, detects languages by walking the file tree, and checks `lsof` for running dev servers on common ports (3000, 3001, 4200, 5173, 8000, 8080).

Dev server commands are inferred in this order: `.devyard.json` `devCommand` → `package.json` scripts (with lockfile-based package manager detection) → `Cargo.toml` → `go.mod` → `Makefile` → Python/Django/Rails conventions → `Package.swift`.

## Building a Release App Bundle

```bash
swift build -c release
# Binary at: .build/release/Devyard
```

To create a proper `.app` bundle for system installation, an Xcode project or a bundling script (e.g. with `swift-bundler`) is needed — not included yet.

## Project Structure

```
Sources/Devyard/
├── DevyardApp.swift        # @main entry point
├── Models/                 # Project, GitInfo, AppSettings, Language
├── Services/               # GitService, ProjectScanner, LanguageDetector, PortScanner
├── ViewModels/             # AppViewModel (@Observable, drives all views)
└── Views/                  # SwiftUI views + Theme
```
