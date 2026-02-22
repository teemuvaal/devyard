import SwiftUI

struct ProjectListView: View {
    @Environment(AppViewModel.self) private var vm

    var body: some View {
        @Bindable var vm = vm

        VStack(spacing: 0) {
            // Search bar
            searchBar

            // Filter chips
            filterChips

            Divider()
                .background(Color.dyBorder)

            // Project list
            if vm.projects.isEmpty && vm.isScanning {
                loadingView
            } else if vm.filteredProjects.isEmpty {
                emptyView
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(vm.filteredProjects) { project in
                            ProjectRowView(
                                project: project,
                                isSelected: vm.selectedProjectID == project.id,
                                onSelect: { vm.selectedProjectID = project.id },
                                onToggleFavorite: { vm.toggleFavorite(project) }
                            )

                            Divider()
                                .background(Color.dyBorder)
                                .padding(.leading, 34)
                        }
                    }
                }
            }
        }
        .background(Color.dyBackground)
    }

    // MARK: - Search Bar

    private var searchBar: some View {
        @Bindable var vm = vm

        return HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 12))
                .foregroundStyle(Color.dyMuted)

            TextField("filter projects...", text: $vm.searchText)
                .textFieldStyle(.plain)
                .font(.dyBody)
                .foregroundStyle(Color.dyText)

            if !vm.searchText.isEmpty {
                Button(action: { vm.searchText = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.dyMuted)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.dySurface)
    }

    // MARK: - Filter Chips

    private var filterChips: some View {
        @Bindable var vm = vm

        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                // Sort menu
                Menu {
                    ForEach(SortMode.allCases) { mode in
                        Button(action: { vm.sortMode = mode }) {
                            HStack {
                                Text(mode.rawValue)
                                if vm.sortMode == mode {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 3) {
                        Text(vm.sortMode.rawValue)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9))
                    }
                    .font(.dyCaption2)
                    .foregroundStyle(Color.dyText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.dySurface)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(Color.dyBorder, lineWidth: 1)
                    )
                }

                Divider()
                    .frame(height: 16)
                    .background(Color.dyBorder)

                ForEach(FilterMode.allCases) { filter in
                    FilterChip(
                        label: filter.rawValue,
                        isActive: vm.activeFilters.contains(filter),
                        action: {
                            if vm.activeFilters.contains(filter) {
                                vm.activeFilters.remove(filter)
                            } else {
                                vm.activeFilters.insert(filter)
                            }
                        }
                    )
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
        .background(Color.dyBackground)
    }

    // MARK: - Loading / Empty

    private var loadingView: some View {
        VStack(spacing: 8) {
            ProgressView()
                .progressViewStyle(.circular)
                .tint(Color.dyAccent)
            Text("Scanning projects...")
                .font(.dyCaption)
                .foregroundStyle(Color.dyMuted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyView: some View {
        VStack(spacing: 8) {
            Image(systemName: "folder.badge.questionmark")
                .font(.system(size: 32))
                .foregroundStyle(Color.dyMuted)
            Text(vm.searchText.isEmpty ? "No projects found" : "No matching projects")
                .font(.dyBody)
                .foregroundStyle(Color.dyMuted)
            if !vm.searchText.isEmpty {
                Button("Clear search") { vm.searchText = "" }
                    .buttonStyle(DevyardButtonStyle(variant: .ghost))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - FilterChip

struct FilterChip: View {
    let label: String
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.dyCaption2)
                .foregroundStyle(isActive ? Color.dyAccent : Color.dyMuted)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(isActive ? Color.dyAccent.opacity(0.15) : Color.dySurface)
                .clipShape(RoundedRectangle(cornerRadius: 4))
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(isActive ? Color.dyAccent.opacity(0.4) : Color.dyBorder, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}
