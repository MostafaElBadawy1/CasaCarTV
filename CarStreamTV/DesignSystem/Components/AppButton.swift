import SwiftUI

/// A text button with an optional symbol.
struct AppButton: View {
    let title: LocalizedStringKey
    var symbol: String?
    var kind: AppButtonStyle.Kind = .secondary
    var isWide = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: AppDimensions.spaceS) {
                if let symbol { Image(systemName: symbol) }
                Text(title).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: isWide ? .infinity : nil)
        }
        .buttonStyle(AppButtonStyle(kind: kind))
    }
}

#Preview {
    VStack {
        AppButton(title: "Resume", symbol: "play.fill", kind: .primary, isWide: true) {}
        AppButton(title: "Add playlist") {}
        AppButton(title: "Close page", kind: .destructive) {}
    }
    .padding()
}
