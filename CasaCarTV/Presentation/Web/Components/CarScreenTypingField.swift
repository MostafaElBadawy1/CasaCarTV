import SwiftUI

/// Types into the page on the car screen, which has no keyboard of its own.
struct CarScreenTypingField: View {
    @EnvironmentObject private var webApps: WebAppsManager
    @State private var text = ""
    @State private var isSending = false
    @State private var result: WebTypingResult?

    var body: some View {
        VStack(alignment: .leading, spacing: AppDimensions.spaceS) {
            HStack(spacing: AppDimensions.spaceS) {
                AppTextField(placeholder: "Search or type on the page", text: $text, symbol: "keyboard", submitLabel: .send, onSubmit: send)
                AppButton(title: "Send", kind: .primary, action: send)
                    .disabled(isSending || text.nilIfBlank == nil)
            }
            if let message {
                AppText(message, font: AppFonts.caption, color: AppColors.textSecondary)
            }
        }
        .onChange(of: text) { _, new in
            if !new.isEmpty { result = nil }
        }
    }

    private var message: LocalizedStringKey? {
        switch result {
        case .typed: return "Typed on the car screen."
        case .searchedSite: return "Showing results on the car screen."
        case .passwordField: return "Move the page back to iPhone to enter a password."
        case .noField: return "This page has nowhere to type."
        case nil: return nil
        }
    }

    private func send() {
        guard !isSending else { return }
        isSending = true
        Task {
            let outcome = await webApps.typeOnPage(text)
            if outcome == .typed || outcome == .searchedSite { text = "" }
            result = outcome
            isSending = false
        }
    }
}
