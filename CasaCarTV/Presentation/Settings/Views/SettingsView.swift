import SwiftUI

/// Playlists, appearance, playback and storage.
struct SettingsView: View {
    var body: some View {
        NavigationStack {
            List {
                PlaylistSettings()
                AppearanceSettings()
                PlaybackSettings()
                StorageSettings()
                AboutSettings()
            }
            .appForm()
            .navigationTitle("Settings")
        }
    }
}
