import SwiftUI

/// Light, dark, or whatever the iPhone uses.
struct AppearanceSettings: View {
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        Section {
            Picker("Appearance", selection: $settings.appearance) {
                ForEach(AppAppearance.allCases) { AppText(verbatim: $0.displayName).tag($0) }
            }
        }
        .listRowBackground(AppColors.surface)
    }
}
