# UwUcopi — macOS Clipboard Manager (◕ᴗ◕✿)

## Build Commands

```bash
make build    # swift build -c release --arch arm64
make app      # build + create .app bundle
make run      # build .app and launch it
make clean    # remove all build artifacts
make test     # swift test
```

**IMPORTANT:** This project builds **without Xcode** — uses `swift build` CLI only.

## Project Overview

UwUcopi is a native macOS menu-bar-only clipboard manager with a pink glass-morphism UI.

- **Platform:** macOS 14+ (arm64)
- **Language:** Swift 6.3.2
- **Frameworks:** SwiftUI, AppKit, SwiftData, ServiceManagement
- **Build system:** Swift Package Manager (no Xcode project)
- **No third-party dependencies** — all Apple native frameworks

## Architecture

```
AppDelegate (root of object graph)
  ├── NSStatusItem (menu bar icon — hollow heart)
  ├── ModelContainer (SwiftData)
  ├── ClipboardMonitor (0.5s polling timer)
  ├── ShortcutManager (global hotkey)
  ├── AutoDeleteService (periodic cleanup)
  ├── LaunchAgentManager (SMAppService login item)
  └── Popup window (single NSWindow, shown/hidden)
       └── ContentView (SwiftUI root)
            ├── SearchBar
            ├── PinnedSection
            ├── FolderSidebar
            └── TimelineView / FolderDetailView
```

**Data flow:** System clipboard → ClipboardMonitor (background timer) → changeCount detection → main thread pasteboard read → ClipboardActor (ModelActor) SwiftData insert → @Query auto-updates views

## Key Source Files

| Path | Purpose |
|------|---------|
| `Sources/UwUcopi/main.swift` | App entry point |
| `Sources/UwUcopi/AppDelegate.swift` | App lifecycle, service wiring |
| `Sources/UwUcopi/Models/ClipItem.swift` | Clipboard item model |
| `Sources/UwUcopi/Models/ClipFolder.swift` | Folder/collection model |
| `Sources/UwUcopi/Models/AppSettings.swift` | Singleton settings model |
| `Sources/UwUcopi/Services/ClipboardMonitor.swift` | Pasteboard polling |
| `Sources/UwUcopi/Services/AutoDeleteService.swift` | Expiry cleanup |
| `Sources/UwUcopi/Services/ShortcutManager.swift` | Global hotkey |
| `Sources/UwUcopi/Services/LaunchAgentManager.swift` | Login item registration |
| `Sources/UwUcopi/Views/ContentView.swift` | Root view layout |
| `Sources/UwUcopi/Views/ClipCard.swift` | Single history card |
| `Resources/Info.plist` | App bundle metadata (LSUIElement=YES) |
| `Scripts/build-app.sh` | .app bundle assembly |

## Development Rules

1. **All new files** go under `Sources/UwUcopi/` in the appropriate subdirectory
2. **Services** are `@unchecked Sendable`, access ModelContainer on background actors
3. **Views** use `@Environment(\.modelContext)` for SwiftData access
4. **UI must use glass-morphism:** `.ultraThinMaterial` + pink tint overlay
5. **Timestamps** display as `"MM-DD HH:mm"` format
6. **Menu bar icon** is always a hollow heart outline (no fill), 18×18pt PDF template
7. **Auto-delete NEVER applies** to pinned or favorited items
8. **Settings** are a singleton `AppSettings` record with `id = "singleton"`
9. **NSPasteboard access** must be on `DispatchQueue.main`
10. **Background SwiftData operations** must use a `ModelActor`
11. **Images** stored with `@Attribute(.externalStorage)` to prevent SQLite bloat
12. **No image compression** — store original data as-is

## Color Values

```swift
// Glass pink tint overlay
Color(red: 1.0, green: 0.82, blue: 0.86).opacity(0.06)

// Glass border highlight
Color.white.opacity(0.15)

// Accent pink for buttons
Color(red: 1.0, green: 0.45, blue: 0.55)

// Card shadow
Color.black.opacity(0.04)
```

## Corner Radius

- Window: 16pt
- Cards: 12pt
- Buttons: 8pt
- Search bar: 10pt
- Image thumbnails: 8pt

## Key Constraints

- Image retention and text retention days are **separate settings**
- Pinned and favorited items are **exempt** from auto-deletion
- Unpinning or removing from all folders starts the countdown from **that day**
- Window pin (always-on-top) toggled via pushpin icon in top-right corner
- Default shortcut: **Command + Shift + V** (user-configurable)
- Auto-start on login via `SMAppService.loginItem`

## Project Documentation

- Product requirements: [`docs/requirements.md`](docs/requirements.md)
- Technical specification: [`docs/technical-spec.md`](docs/technical-spec.md)
- Design specification: [`docs/design-spec.md`](docs/design-spec.md)
- Development plan: [`docs/development-plan.md`](docs/development-plan.md)
- Daily logs: [`dev-logs/`](dev-logs/)

## Workflow

1. Read the current phase in [`docs/development-plan.md`](docs/development-plan.md)
2. Implement files listed in that phase
3. Verify with `make run` (or `swift test` for test phases)
4. Update the daily log in [`dev-logs/`](dev-logs/)
5. Commit with a descriptive message
6. Proceed to next phase

## Git Commits

- One commit per phase
- Format: `Phase N: brief description`
- Co-Authored-By: Claude <noreply@anthropic.com>
