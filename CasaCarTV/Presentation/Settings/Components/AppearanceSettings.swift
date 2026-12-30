import SwiftUI

/// Light or dark, and the accent color.
struct AppearanceSettings: View {
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        Section {
            Picker("Appearance", selection: $settings.appearance) {
                ForEach(AppAppearance.allCases) { AppText(verbatim: $0.displayName).tag($0) }
            }
            .id(settings.accent) // A menu keeps its old color until it is rebuilt.
            AccentPicker(selection: $settings.accent)
        }
        .listRowBackground(AppColors.surface)
    }
}
