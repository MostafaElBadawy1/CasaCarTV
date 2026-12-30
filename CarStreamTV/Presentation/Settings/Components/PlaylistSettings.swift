import SwiftUI

/// Saved playlists: tap to switch, swipe to delete.
struct PlaylistSettings: View {
    @EnvironmentObject private var store: AppStore
    @State private var isAdding = false
    @State private var pendingDeletion: PlaylistProfile?

    var body: some View {
        Section("Playlists") {
            ForEach(store.profiles) { profile in
                row(profile).swipeActions {
                    AppMenuButton(title: "Delete", symbol: "trash") { pendingDeletion = profile }.tint(AppColors.liveFill)
                }
            }
            AppMenuButton(title: "Add playlist", symbol: "plus") { isAdding = true }
                // On one row, not the section: a section repeats these for every row and they cancel out.
                .sheet(isPresented: $isAdding) { AddPlaylistView() }
                .confirmationDialog(
                    "Delete this playlist?",
                    isPresented: Binding(get: { pendingDeletion != nil }, set: { if !$0 { pendingDeletion = nil } }),
                    titleVisibility: .visible,
                    presenting: pendingDeletion
                ) { profile in
                    AppMenuButton(title: "Delete \(profile.name)", role: .destructive) { store.deleteProfile(profile) }
                }
            if let error = store.syncError {
                AppText(verbatim: error, font: AppFonts.caption, color: AppColors.live)
            }
        }
        .listRowBackground(AppColors.surface)
    }

    private func row(_ profile: PlaylistProfile) -> some View {
        let isActive = profile.id == store.activeProfileID
        return AppTappable(action: { Task { await store.selectProfile(profile) } }, content: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    AppText(verbatim: profile.name, font: AppFonts.rowTitle)
                    AppText(verbatim: detail(profile), font: AppFonts.caption, color: AppColors.textSecondary).lineLimit(2)
                }
                Spacer()
                if isActive, store.isSyncing {
                    ProgressView()
                } else if isActive {
                    AppIcon(name: "checkmark", color: AppColors.accent)
                }
            }
        })
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }

    private func detail(_ profile: PlaylistProfile) -> String {
        let host = URL(string: profile.normalizedServerURL)?.host() ?? profile.type.rawValue
        guard let expiry = profile.expirationDate else { return host }
        return "\(host), expires \(expiry.formatted(date: .abbreviated, time: .omitted))"
    }
}
