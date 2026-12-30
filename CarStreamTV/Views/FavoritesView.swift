import SwiftUI

struct FavoritesView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var playerManager: StreamPlayerManager

    let onOpenPlayer: () -> Void

    var body: some View {
        NavigationStack {
            Group {
                if store.favorites.isEmpty && store.watchHistory.isEmpty {
                    ContentUnavailableView(
                        "No Favorites Yet",
                        systemImage: "star",
                        description: Text("Star Live TV channels, movies, or episodes to access them quickly from your car screen.")
                    )
                } else {
                    List {
                        if !store.favorites.isEmpty {
                            Section("Favorites") {
                                ForEach(store.favorites) { item in
                                    mediaRow(item, progress: nil, queue: store.favorites)
                                }
                                .onDelete { indexSet in
                                    for index in indexSet {
                                        store.toggleFavorite(store.favorites[index])
                                    }
                                }
                            }
                        }

                        if !store.watchHistory.isEmpty {
                            Section("Recently Watched") {
                                ForEach(store.watchHistory) { entry in
                                    mediaRow(
                                        entry.item,
                                        progress: entry.item.isLive ? nil : entry.progress,
                                        queue: store.watchHistory.map(\.item)
                                    )
                                }
                            }
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .background(Color.black)
                }
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Favorites")
        }
    }

    private func mediaRow(_ item: MediaItem, progress: Double?, queue: [MediaItem]) -> some View {
        Button {
            playerManager.play(item: item, inQueue: queue)
            onOpenPlayer()
        } label: {
            HStack(spacing: 12) {
                AsyncArtworkImage(url: item.logoURL, placeholderSymbol: item.isLive ? "tv.fill" : "film.fill", cornerRadius: 8)
                    .frame(width: 44, height: 44)

                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Text("\(item.kind.label) • \(item.categoryName)")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if let progress, progress > 0.02 {
                        ProgressView(value: progress)
                            .tint(.cyan)
                    }
                }

                Spacer()

                Image(systemName: "play.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.cyan)
            }
        }
        .listRowBackground(Color.white.opacity(0.06))
    }
}
