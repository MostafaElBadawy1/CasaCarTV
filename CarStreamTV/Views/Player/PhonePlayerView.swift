import AVFoundation
import SwiftUI

struct PhonePlayerView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var playerManager: StreamPlayerManager
    @Environment(\.dismiss) private var dismiss

    @State private var isScrubbing = false
    @State private var scrubTime: Double = 0
    @State private var forcePhoneVideoPreview = false

    private var shouldRenderPhoneVideo: Bool {
        if store.isCarPlayConnected && store.carPlayPriorityMode && !forcePhoneVideoPreview {
            return false
        }
        return true
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    videoSurface

                    if let item = playerManager.currentItem {
                        headerInfo(for: item)
                        if !item.isLive && playerManager.durationSeconds > 1 {
                            scrubberSection
                        }
                        transportBar(for: item)
                        utilityControlsBar(for: item)

                        if store.isCarPlayConnected {
                            HStack(spacing: 8) {
                                Image(systemName: "car.fill")
                                    .foregroundStyle(.green)
                                Text("Video is also projecting live to your CarPlay display.")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.85))
                                Spacer()
                            }
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.green.opacity(0.14)))
                            .padding(.horizontal, 16)
                        }

                        if item.isLive && !playerManager.upcomingEPG.isEmpty {
                            epgScheduleSection
                        }
                    } else {
                        ContentUnavailableView(
                            "Nothing Playing",
                            systemImage: "play.tv",
                            description: Text("Select a channel, movie, or episode to start streaming.")
                        )
                    }
                }
                .padding(.bottom, 28)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle(playerManager.currentItem?.kind.label ?? "Player")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 14) {
                        if let item = playerManager.currentItem {
                            Button {
                                store.toggleFavorite(item)
                            } label: {
                                Image(systemName: store.isFavorite(item) ? "star.fill" : "star")
                                    .foregroundStyle(store.isFavorite(item) ? .yellow : .white)
                            }

                            Button {
                                playerManager.stop()
                                dismiss()
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.red)
                            }
                            .accessibilityLabel("Exit Channel")
                        }
                    }
                }
            }
        }
    }

    // MARK: - Video Surface

    private var videoSurface: some View {
        ZStack {
            if shouldRenderPhoneVideo {
                PlayerLayerView(player: playerManager.player, videoGravity: playerManager.videoGravity)
                    .aspectRatio(16 / 9, contentMode: .fit)
                    .background(Color.black)
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "car.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(.green)
                    Text("CarPlay Priority Mode")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text("iPhone video preview is paused to keep CarPlay playback extra smooth.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                    Button("Show Preview on iPhone") {
                        forcePhoneVideoPreview = true
                    }
                    .font(.caption.weight(.semibold))
                    .buttonStyle(.bordered)
                    .tint(.cyan)
                }
                .frame(maxWidth: .infinity)
                .aspectRatio(16 / 9, contentMode: .fit)
                .background(Color.white.opacity(0.06))
            }

            switch playerManager.status {
            case .loading, .buffering:
                VStack(spacing: 8) {
                    ProgressView()
                        .tint(.cyan)
                    Text(playerManager.status.displayText)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                }
                .padding(14)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))

            case .failed(let message):
                VStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.title2)
                        .foregroundStyle(.orange)
                    Text(message)
                        .font(.caption)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)
                    Button("Retry Stream") {
                        if let item = playerManager.currentItem {
                            playerManager.play(item: item, inQueue: playerManager.queue)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.cyan)
                }
                .padding(16)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                .padding(16)

            default:
                EmptyView()
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }

    // MARK: - Info & Scrubber

    private func headerInfo(for item: MediaItem) -> some View {
        HStack(spacing: 12) {
            AsyncArtworkImage(url: item.logoURL, placeholderSymbol: item.isLive ? "tv.fill" : "film.fill", cornerRadius: 10)
                .frame(width: 50, height: 50)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    if item.isLive {
                        Text("LIVE")
                            .font(.caption2.weight(.heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(.red))
                    }
                    Text(item.title)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .lineLimit(2)
                }

                Text(playerManager.currentEPG?.title ?? item.subtitle ?? item.categoryName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
        }
        .padding(.horizontal, 16)
    }

    private var scrubberSection: some View {
        VStack(spacing: 4) {
            Slider(
                value: Binding(
                    get: { isScrubbing ? scrubTime : playerManager.currentTimeSeconds },
                    set: { scrubTime = $0 }
                ),
                in: 0...max(playerManager.durationSeconds, 1),
                onEditingChanged: { editing in
                    isScrubbing = editing
                    if !editing {
                        playerManager.seek(to: scrubTime)
                    }
                }
            )
            .tint(.cyan)

            HStack {
                Text(formatPlaybackTime(isScrubbing ? scrubTime : playerManager.currentTimeSeconds))
                Spacer()
                Text(formatPlaybackTime(playerManager.durationSeconds))
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Transport & Utilities

    private func transportBar(for item: MediaItem) -> some View {
        HStack(spacing: 24) {
            Button {
                playerManager.previousItem()
            } label: {
                Image(systemName: "backward.end.fill")
                    .font(.title2)
            }
            .disabled(playerManager.queue.count <= 1)

            if !item.isLive {
                Button {
                    playerManager.seek(by: -15)
                } label: {
                    Image(systemName: "gobackward.15")
                        .font(.title2)
                }
            }

            Button {
                playerManager.togglePlayPause()
            } label: {
                Image(systemName: (playerManager.status == .playing || playerManager.status == .buffering) ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 54))
                    .foregroundStyle(.cyan)
            }

            if !item.isLive {
                Button {
                    playerManager.seek(by: 15)
                } label: {
                    Image(systemName: "goforward.15")
                        .font(.title2)
                }
            }

            Button {
                playerManager.nextItem()
            } label: {
                Image(systemName: "forward.end.fill")
                    .font(.title2)
            }
            .disabled(playerManager.queue.count <= 1)
        }
        .foregroundStyle(.white)
        .padding(.vertical, 6)
    }

    private func utilityControlsBar(for item: MediaItem) -> some View {
        HStack(spacing: 12) {
            Button {
                playerManager.toggleAspectMode()
            } label: {
                Label(
                    playerManager.videoGravity == .resizeAspectFill ? "Fill" : "Fit",
                    systemImage: playerManager.videoGravity == .resizeAspectFill ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right"
                )
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Capsule().fill(Color.white.opacity(0.12)))
            }

            Button {
                playerManager.toggleMute()
            } label: {
                Label(playerManager.isMuted ? "Muted" : "Audio", systemImage: playerManager.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.white.opacity(0.12)))
            }

            if !playerManager.audioTracks.isEmpty || !playerManager.subtitleTracks.isEmpty {
                Menu {
                    if !playerManager.audioTracks.isEmpty {
                        Section("Audio Track") {
                            ForEach(playerManager.audioTracks) { track in
                                Button {
                                    playerManager.selectAudioTrack(id: track.id)
                                } label: {
                                    HStack {
                                        Text(track.displayName)
                                        if track.isSelected { Image(systemName: "checkmark") }
                                    }
                                }
                            }
                        }
                    }
                    if !playerManager.subtitleTracks.isEmpty {
                        Section("Subtitles") {
                            ForEach(playerManager.subtitleTracks) { track in
                                Button {
                                    playerManager.selectSubtitleTrack(id: track.id)
                                } label: {
                                    HStack {
                                        Text(track.displayName)
                                        if track.isSelected { Image(systemName: "checkmark") }
                                    }
                                }
                            }
                        }
                    }
                } label: {
                    Label("Tracks", systemImage: "captions.bubble")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color.white.opacity(0.12)))
                }
            }

            if item.isLive {
                Button {
                    playerManager.refreshLiveStream()
                } label: {
                    Label("Re-Sync", systemImage: "arrow.clockwise")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color.white.opacity(0.12)))
                }
            }

            AirPlayRoutePickerButton()
                .frame(width: 34, height: 34)
                .background(Circle().fill(Color.white.opacity(0.12)))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
    }

    // MARK: - Live EPG Schedule

    private var epgScheduleSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Program Guide (EPG)")
                .font(.headline)
                .foregroundStyle(.white)

            ForEach(playerManager.upcomingEPG) { program in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(program.timeRangeText)
                            .font(.caption.monospacedDigit().weight(.semibold))
                            .foregroundStyle(program.isNowPlaying ? .cyan : .secondary)
                        if program.isNowPlaying {
                            Text("ON NOW")
                                .font(.caption2.weight(.heavy))
                                .foregroundStyle(.black)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(.cyan))
                        }
                        Spacer()
                    }
                    Text(program.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    if !program.description.isEmpty {
                        Text(program.description)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    if program.isNowPlaying {
                        ProgressView(value: program.progress)
                            .tint(.cyan)
                    }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.07)))
            }
        }
        .padding(.horizontal, 16)
    }
}
