import SwiftUI

/// How video behaves on the car screen and over the network.
struct PlaybackSettings: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var player: StreamPlayerManager

    var body: some View {
        Section("Car screen") {
            Toggle("Fill the screen", isOn: $settings.defaultAspectFill)
                .onChange(of: settings.defaultAspectFill) { _, fills in
                    player.videoGravity = fills ? .resizeAspectFill : .resizeAspect
                }
            Toggle("Keep video clear of the dock", isOn: $settings.avoidCarPlayDock)
            Toggle("Play only in the car when connected", isOn: $settings.carPlayPriorityMode)
        }
        .tint(AppColors.accentFill)
        .listRowBackground(AppColors.surface)

        Section("Streaming") {
            Picker("Live buffer", selection: $settings.liveBufferPreset) {
                ForEach(LiveBufferPreset.allCases) { AppText(verbatim: $0.displayName).tag($0) }
            }
            .id(settings.accent) // A menu keeps its old color until it is rebuilt.
            .onChange(of: settings.liveBufferPreset) { player.applyPlaybackSettings() }
            Picker("Maximum quality", selection: $settings.maxBitratePreset) {
                ForEach(MaxBitratePreset.allCases) { AppText(verbatim: $0.displayName).tag($0) }
            }
            .id(settings.accent) // A menu keeps its old color until it is rebuilt.
            .onChange(of: settings.maxBitratePreset) { player.applyPlaybackSettings() }
            Toggle("Reconnect live channels", isOn: $settings.autoReconnectLive).tint(AppColors.accentFill)
        }
        .listRowBackground(AppColors.surface)
    }
}
