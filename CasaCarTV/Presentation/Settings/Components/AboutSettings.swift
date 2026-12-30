import SwiftUI

/// CarPlay status, the safety note and the version.
struct AboutSettings: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        Section {
            AppValueRow(title: "CarPlay", value: store.isCarPlayConnected ? "Connected" : "Not connected")
            AppValueRow(title: "Version", value: version)
        } footer: {
            AppText("Watch only while parked. Never watch video while driving.", font: AppFonts.caption, color: AppColors.textSecondary)
        }
        .listRowBackground(AppColors.surface)
    }

    private var version: String {
        let info = Bundle.main.infoDictionary
        let number = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(number) (\(build))"
    }
}
