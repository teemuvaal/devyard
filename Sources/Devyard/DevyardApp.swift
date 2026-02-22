import SwiftUI
import AppKit

@main
struct DevyardApp: App {
    @State private var vm = AppViewModel()

    init() {
        // No Dock icon — pure menu bar / window app
        NSApplication.shared.setActivationPolicy(.accessory)
    }

    var body: some Scene {
        // Menu bar item
        MenuBarExtra("devyard", systemImage: "folder.badge.gearshape") {
            MenuBarView()
                .environment(vm)
        }
        .menuBarExtraStyle(.window)

        // Main window (opened from menu bar or keyboard shortcut)
        Window("devyard", id: "main") {
            MainWindowView()
                .environment(vm)
                .preferredColorScheme(.dark)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 960, height: 620)
        .commands {
            CommandGroup(replacing: .appInfo) {}

            CommandMenu("devyard") {
                Button("Refresh") {
                    Task { await vm.scan() }
                }
                .keyboardShortcut("r", modifiers: .command)

                Divider()

                if let project = vm.selectedProject {
                    Button("Open in Claude Code") {
                        vm.openInClaudeCode(project)
                    }
                    .keyboardShortcut("o", modifiers: .command)

                    Button("Open in Cursor") {
                        vm.openInCursor(project)
                    }

                    Button("Open in Terminal") {
                        vm.openInTerminal(project)
                    }
                }

                Divider()

                Button("Add Folder...") {
                    vm.addFolder()
                }
            }
        }
    }
}
