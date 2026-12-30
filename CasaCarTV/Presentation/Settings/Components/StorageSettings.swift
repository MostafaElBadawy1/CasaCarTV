import SwiftUI

/// Clears saved images and website sign-ins.
struct StorageSettings: View {
    @EnvironmentObject private var webApps: WebAppsManager
    @Environment(\.imageCache) private var imageCache
    @State private var isConfirming = false
    @State private var message: LocalizedStringKey?

    var body: some View {
        Section {
            AppMenuButton(title: "Clear saved images") {
                Task {
                    await imageCache.clearCache()
                    message = "Saved images cleared."
                }
            }
            AppMenuButton(title: "Sign out of all websites", role: .destructive) { isConfirming = true }
                .confirmationDialog("Sign out of all websites?", isPresented: $isConfirming, titleVisibility: .visible) {
                    AppMenuButton(title: "Sign out", role: .destructive) {
                        Task {
                            await webApps.clearSavedLogins()
                            message = "Signed out of all websites."
                        }
                    }
                }
        } header: {
            AppText("Storage", font: AppFonts.body, color: AppColors.textSecondary)
        } footer: {
            if let message { AppText(message, font: AppFonts.caption, color: AppColors.textSecondary) }
        }
        .listRowBackground(AppColors.surface)
    }
}
