import SwiftUI

/// A choice inside a menu or a list, drawn by the system.
struct AppMenuButton: View {
    let title: LocalizedStringKey
    var symbol: String?
    var role: ButtonRole?
    let action: () -> Void

    var body: some View {
        Button(role: role, action: action) {
            if let symbol {
                Label(title, systemImage: symbol)
            } else {
                Text(title)
            }
        }
    }
}
