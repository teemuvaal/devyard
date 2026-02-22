import SwiftUI

struct SidebarView: View {
    @Environment(AppViewModel.self) private var vm
    @State private var hoveredFolder: URL?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            Text("FOLDERS")
                .font(.dyCaption2)
                .foregroundStyle(Color.dyMuted)
                .tracking(1)
                .padding(.horizontal, 12)
                .padding(.top, 12)
                .padding(.bottom, 8)

            // Folder list
            ForEach(AppSettings.shared.watchedFolders, id: \.path) { folder in
                folderRow(folder)
            }

            Spacer()

            Divider()
                .background(Color.dyBorder)

            // Add folder button
            Button(action: { vm.addFolder() }) {
                HStack(spacing: 6) {
                    Image(systemName: "plus")
                        .font(.system(size: 11))
                    Text("Add Folder")
                        .font(.dyFootnote)
                }
                .foregroundStyle(Color.dyMuted)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
            .buttonStyle(.plain)
        }
        .background(Color.dySurface)
    }

    private func folderRow(_ folder: URL) -> some View {
        let isHovered = hoveredFolder == folder

        return HStack {
            Image(systemName: "folder")
                .font(.system(size: 11))
                .foregroundStyle(Color.dyAccent)

            Text(folder.lastPathComponent)
                .font(.dyFootnote)
                .foregroundStyle(Color.dyText)
                .lineLimit(1)

            Spacer()

            if isHovered {
                Button(action: { vm.removeFolder(folder) }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 9))
                        .foregroundStyle(Color.dyMuted)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(isHovered ? Color.dyBorder.opacity(0.5) : Color.clear)
        .onHover { hovered in
            hoveredFolder = hovered ? folder : nil
        }
        .contentShape(Rectangle())
    }
}
