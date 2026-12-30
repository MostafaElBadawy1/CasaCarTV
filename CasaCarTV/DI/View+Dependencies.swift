import SwiftUI

extension View {
    /// Hands the container's objects to every screen below this view.
    func dependencies(of container: AppContainer) -> some View {
        environmentObject(container.store)
            .environmentObject(container.settings)
            .environmentObject(container.player)
            .environmentObject(container.webApps)
            .environment(container.router)
            .environment(\.imageCache, container.imageCache)
    }
}
