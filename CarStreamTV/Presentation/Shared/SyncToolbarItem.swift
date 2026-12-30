import SwiftUI

/// Refreshes the active playlist, or shows that it is refreshing.
struct SyncToolbarItem: ToolbarContent {
    @EnvironmentObject private var store: AppStore

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            if store.isSyncing {
                ProgressView()
            } else if store.activeProfile != nil {
                AppIconButton(symbol: "arrow.clockwise", label: "Refresh playlist", font: .body) {
                    Task { await store.syncActiveProfile() }
                }
            }
        }
    }
}
