import SwiftUI

struct LiveTVView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var playerManager: StreamPlayerManager

    let onOpenPlayer: () -> Void
    let onGoToSources: () -> Void

    @State private var selectedCategoryID: String?
    @State private var searchText = ""
    @State private var displayLimit = 120

    private var filteredChannels: [MediaItem] {
        var list = store.catalog.liveChannels
        if let selectedCategoryID {
            list = list.filter { $0.categoryID == selectedCategoryID }
        }
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !q.isEmpty {
            list = list.filter { $0.title.lowercased().contains(q) || $0.categoryName.lowercased().contains(q) }
        }
        return list
    }

    private var visibleChannels: ArraySlice<MediaItem> {
        filteredChannels.prefix(displayLimit)
    }

    var body: some View {
        NavigationStack {
            Group {
                if store.catalog.liveChannels.isEmpty {
                    emptyStateView
                } else {
                    ScrollView {
                        VStack(spacing: 10) {
                            CarPlayStatusPill()

                            if !store.catalog.liveCategories.isEmpty {
                                CategoryChipBar(
                                    categories: store.catalog.liveCategories,
                                    selectedCategoryID: $selectedCategoryID
                                )
                            }

                            LazyVStack(spacing: 8) {
                                ForEach(visibleChannels) { channel in
                                    channelRow(channel)
                                }

                                if filteredChannels.count > displayLimit {
                                    Button {
                                        displayLimit += 150
                                    } label: {
                                        Text("Load More Channels (\(filteredChannels.count - displayLimit) remaining)")
                                            .font(.subheadline.weight(.semibold))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 12)
                                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.1)))
                                    }
                                    .foregroundStyle(.cyan)
                                    .padding(.top, 6)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, 90)
                        }
                        .padding(.top, 4)
                    }
                    .refreshable {
                        await store.syncActiveProfile()
                    }
                }
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Live TV")
            .searchable(text: $searchText, prompt: "Search channels or categories")
            .onChange(of: selectedCategoryID) { _, _ in displayLimit = 120 }
            .onChange(of: searchText) { _, _ in displayLimit = 120 }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if store.isSyncing {
                        ProgressView().tint(.cyan)
                    } else if store.activeProfile != nil {
                        Button {
                            Task { await store.syncActiveProfile() }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                }
            }
        }
    }

    private func channelRow(_ channel: MediaItem) -> some View {
        let isPlaying = playerManager.currentItem?.id == channel.id
        let isFav = store.isFavorite(channel)

        return HStack(spacing: 12) {
            AsyncArtworkImage(url: channel.logoURL, placeholderSymbol: "tv.fill", cornerRadius: 10)
                .frame(width: 48, height: 48)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    if isPlaying {
                        Image(systemName: "waveform")
                            .font(.caption)
                            .foregroundStyle(.cyan)
                    }
                    Text(channel.title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(isPlaying ? .cyan : .white)
                        .lineLimit(1)
                }

                Text(store.currentProgram(for: channel)?.title ?? channel.categoryName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Button {
                store.toggleFavorite(channel)
            } label: {
                Image(systemName: isFav ? "star.fill" : "star")
                    .foregroundStyle(isFav ? .yellow : .secondary)
                    .frame(width: 34, height: 34)
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isPlaying ? Color.cyan.opacity(0.14) : Color.white.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(isPlaying ? Color.cyan.opacity(0.45) : Color.clear, lineWidth: 1)
                )
        )
        .contentShape(Rectangle())
        .onTapGesture {
            playerManager.play(item: channel, inQueue: filteredChannels)
            onOpenPlayer()
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 18) {
            Image(systemName: "play.tv.fill")
                .font(.system(size: 54))
                .foregroundStyle(.cyan)

            Text("Welcome to VeloTV")
                .font(.title2.bold())
                .foregroundStyle(.white)

            Text("Connect your Xtream Codes IPTV server or M3U playlist to stream Live TV, Movies, and Series on iPhone & Apple CarPlay.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)

            VStack(spacing: 10) {
                Button {
                    onGoToSources()
                } label: {
                    Label("Add Xtream Codes or M3U Source", systemImage: "plus.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.cyan)
                .foregroundStyle(.black)

                Button {
                    store.loadDemoPlaylist()
                } label: {
                    Label("Load Free Public HLS Demo Streams", systemImage: "sparkles.tv")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.white)
            }
            .padding(.horizontal, 36)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
