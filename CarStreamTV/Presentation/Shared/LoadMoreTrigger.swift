import SwiftUI

/// Loads the next part of a long list when the user reaches the end.
struct LoadMoreTrigger: View {
    let isNeeded: Bool
    let load: () -> Void

    var body: some View {
        if isNeeded {
            AppLoading().onAppear(perform: load)
        }
    }
}
