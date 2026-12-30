import SwiftUI

/// The phone app's tabs, with the player on top.
struct RootTabView: View {
    @Environment(AppRouter.self) private var router
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.tab) {
            HomeView().nowPlayingBar()
                .tabItem { Label("Home", systemImage: "house.fill") }
                .tag(AppTab.home)
            LiveView().nowPlayingBar()
                .tabItem { Label("Live", systemImage: "tv.fill") }
                .tag(AppTab.live)
            LibraryView().nowPlayingBar()
                .tabItem { Label("Library", systemImage: "film.stack.fill") }
                .tag(AppTab.library)
            WebView().nowPlayingBar()
                .tabItem { Label("Web", systemImage: "globe") }
                .tag(AppTab.web)
            SettingsView().nowPlayingBar()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
                .tag(AppTab.settings)
        }
        // The tab bar keeps its old color until it is handed a new one.
        .tint(Color(uiColor: settings.accent.text))
        .sheet(isPresented: $router.isPlayerPresented) { PlayerView() }
        .preferredColorScheme(settings.appearance.colorScheme)
    }
}
