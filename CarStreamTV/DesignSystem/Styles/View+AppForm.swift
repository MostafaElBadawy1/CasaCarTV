import SwiftUI

extension View {
    /// Gives a form or a list the app's background instead of the system gray.
    func appForm() -> some View {
        scrollContentBackground(.hidden).background(AppColors.background)
    }
}
