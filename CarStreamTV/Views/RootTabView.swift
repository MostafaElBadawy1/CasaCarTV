import SwiftUI

struct RootTabView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var playerManager: StreamPlayerManager
    @EnvironmentObject private var webApps: WebAppsManager

    @State private var selectedTab = 0
    @State private var showPlayerSheet = false

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                LiveTVView(onOpenPlayer: { showPlayerSheet = true }, onGoToSources: { selectedTab = 4 })
                    .tabItem { Label("Live TV", systemImage: "tv") }
                    .tag(0)

                VODLibraryView(onOpenPlayer: { showPlayerSheet = true })
                    .tabItem { Label("Movies & Series", systemImage: "film.stack") }
                    .tag(1)

                WebAppsView()
                    .tabItem { Label("Apps", systemImage: "globe") }
                    .tag(2)

                FavoritesView(onOpenPlayer: { showPlayerSheet = true })
                    .tabItem { Label("Favorites", systemImage: "star.fill") }
                    .tag(3)

                SourcesSettingsView()
                    .tabItem { Label("Sources", systemImage: "gearshape.fill") }
                    .tag(4)
            }
            .tint(.cyan)

            if let current = playerManager.currentItem {
                miniPlayerBar(for: current)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 58)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if webApps.isProjectedToCarPlay {
                webMiniPlayerBar
                    .padding(.horizontal, 12)
                    .padding(.bottom, 58)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $showPlayerSheet) {
            PhonePlayerView()
                .environmentObject(store)
                .environmentObject(playerManager)
        }
    }

    private func miniPlayerBar(for item: MediaItem) -> some View {
        HStack(spacing: 10) {
            AsyncArtworkImage(url: item.logoURL, placeholderSymbol: item.isLive ? "tv.fill" : "film.fill", cornerRadius: 8)
                .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    if item.isLive {
                        Circle()
                            .fill(.red)
                            .frame(width: 7, height: 7)
                    }
                    Text(item.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }

                Text(store.isCarPlayConnected ? "CarPlay • \(playerManager.status.displayText)" : (playerManager.currentEPG?.title ?? playerManager.status.displayText))
                    .font(.caption)
                    .foregroundStyle(store.isCarPlayConnected ? .green : .secondary)
                    .lineLimit(1)
            }

            Spacer()

            Button {
                playerManager.togglePlayPause()
            } label: {
                Image(systemName: (playerManager.status == .playing || playerManager.status == .buffering) ? "pause.fill" : "play.fill")
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
            }

            Button {
                playerManager.nextItem()
            } label: {
                Image(systemName: "forward.end.fill")
                    .font(.callout)
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(width: 30, height: 34)
            }

            Button {
                playerManager.stop()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.75))
                    .frame(width: 32, height: 34)
            }
            .accessibilityLabel("Exit Channel")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 1)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            showPlayerSheet = true
        }
    }

    private var webMiniPlayerBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "globe")
                .font(.title3)
                .foregroundStyle(.cyan)
                .frame(width: 38, height: 38)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.cyan.opacity(0.15)))

            VStack(alignment: .leading, spacing: 2) {
                Text(webApps.currentTitle.nilIfBlank ?? "Web App")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text("CarPlay Web App")
                    .font(.caption)
                    .foregroundStyle(.green)
            }

            Spacer()

            Button {
                webApps.togglePlayPause()
            } label: {
                Image(systemName: webApps.isWebVideoPaused ? "play.fill" : "pause.fill")
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
            }

            Button {
                webApps.closeWebSession()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.75))
                    .frame(width: 32, height: 34)
            }
            .accessibilityLabel("Close Web App")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.green.opacity(0.35), lineWidth: 1)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            selectedTab = 2
        }
    }
}
