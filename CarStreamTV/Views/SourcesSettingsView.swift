import SwiftUI
import UniformTypeIdentifiers

struct SourcesSettingsView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var playerManager: StreamPlayerManager
    @EnvironmentObject private var webApps: WebAppsManager

    @State private var showAddXtream = false
    @State private var showAddM3U = false
    @State private var showFileImporter = false
    @State private var statusBanner: String?

    var body: some View {
        NavigationStack {
            List {
                Section("CarPlay Status") {
                    HStack {
                        Image(systemName: store.isCarPlayConnected ? "car.fill" : "car")
                            .foregroundStyle(store.isCarPlayConnected ? .green : .secondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(store.carPlayMode.rawValue)
                                .font(.subheadline.weight(.semibold))
                            Text(store.isCarPlayConnected
                                 ? "Video and channel controls are live on your car display."
                                 : "Connect your iPhone to CarPlay or open CarPlay in Xcode Simulator.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("Add Stream Source") {
                    Button {
                        showAddXtream = true
                    } label: {
                        Label("Add Xtream Codes Account", systemImage: "plus.circle.fill")
                            .foregroundStyle(.cyan)
                    }

                    Button {
                        showAddM3U = true
                    } label: {
                        Label("Add M3U / M3U8 URL", systemImage: "link.badge.plus")
                            .foregroundStyle(.cyan)
                    }

                    Button {
                        showFileImporter = true
                    } label: {
                        Label("Import Local .m3u / .m3u8 File", systemImage: "doc.badge.plus")
                            .foregroundStyle(.cyan)
                    }

                    Button {
                        store.loadDemoPlaylist()
                        statusBanner = "Loaded public HLS demo streams."
                    } label: {
                        Label("Load Free Public HLS Demo Streams", systemImage: "sparkles.tv")
                            .foregroundStyle(.yellow)
                    }
                }

                if !store.profiles.isEmpty {
                    Section("Saved Playlists") {
                        ForEach(store.profiles) { profile in
                            let isActive = profile.id == store.activeProfileID
                            Button {
                                Task { await store.selectProfile(profile) }
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack(spacing: 6) {
                                            Text(profile.name)
                                                .font(.body.weight(.semibold))
                                                .foregroundStyle(.white)
                                            if isActive {
                                                Text("ACTIVE")
                                                    .font(.caption2.weight(.heavy))
                                                    .foregroundStyle(.black)
                                                    .padding(.horizontal, 6)
                                                    .padding(.vertical, 2)
                                                    .background(Capsule().fill(.cyan))
                                            }
                                        }

                                        Text("\(profile.type.rawValue) • \(profile.normalizedServerURL)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)

                                        if let exp = profile.expirationDate {
                                            Text("Expires: \(exp.formatted(date: .abbreviated, time: .omitted))")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    if isActive && store.isSyncing {
                                        ProgressView().tint(.cyan)
                                    }
                                }
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    store.deleteProfile(profile)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }

                Section("CarPlay & Smoothness") {
                    Toggle("Start Video After CarPlay Dock", isOn: $store.avoidCarPlayDock)

                    Toggle("CarPlay Priority Mode (Smoother Video)", isOn: $store.carPlayPriorityMode)

                    Picker("Live Buffer Mode", selection: $store.liveBufferPreset) {
                        ForEach(LiveBufferPreset.allCases) { preset in
                            Text(preset.displayName).tag(preset)
                        }
                    }
                    .onChange(of: store.liveBufferPreset) { _, _ in
                        playerManager.applyPlaybackSettings()
                    }

                    Picker("Max Stream Bitrate", selection: $store.maxBitratePreset) {
                        ForEach(MaxBitratePreset.allCases) { preset in
                            Text(preset.displayName).tag(preset)
                        }
                    }
                    .onChange(of: store.maxBitratePreset) { _, _ in
                        playerManager.applyPlaybackSettings()
                    }

                    Toggle("Fill Car Screen by Default (Aspect Fill)", isOn: $store.defaultAspectFill)
                        .onChange(of: store.defaultAspectFill) { _, newValue in
                            playerManager.videoGravity = newValue ? .resizeAspectFill : .resizeAspect
                        }

                    Toggle("Auto-Reconnect Live Streams", isOn: $store.autoReconnectLive)

                    Button("Clear Cached Artwork") {
                        Task {
                            await ImageCache.shared.clearCache()
                            statusBanner = "Image cache cleared."
                        }
                    }

                    Button("Clear Saved Web App Logins", role: .destructive) {
                        Task {
                            await webApps.clearSavedLogins()
                            statusBanner = "Saved website cookies & logins cleared."
                        }
                    }
                }

                Section("CarPlay Requirements & Safety") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("In-App CarPlay Video (`CPWindow`)")
                            .font(.subheadline.weight(.semibold))
                        Text("VeloTV renders streams inside CarPlay's `CPWindow` canvas with auto-hiding `CPMapTemplate` controls. It works directly in Xcode Simulator and on CarPlay when signed with an approved CarPlay provisioning profile.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("Intended strictly for parked viewing. Never watch video while driving.")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.yellow)
                    }
                    .padding(.vertical, 4)
                }

                if let syncError = store.syncError {
                    Section("Last Sync Error") {
                        Text(syncError)
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }

                if let statusBanner {
                    Section {
                        Text(statusBanner)
                            .font(.caption)
                            .foregroundStyle(.green)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.black)
            .navigationTitle("Sources & Settings")
            .sheet(isPresented: $showAddXtream) {
                AddXtreamAccountSheet()
                    .environmentObject(store)
            }
            .sheet(isPresented: $showAddM3U) {
                AddM3UPlaylistSheet()
                    .environmentObject(store)
            }
            .fileImporter(
                isPresented: $showFileImporter,
                allowedContentTypes: [.text, .plainText, UTType(filenameExtension: "m3u") ?? .data, UTType(filenameExtension: "m3u8") ?? .data]
            ) { result in
                handleImportedM3U(result)
            }
        }
    }

    private func handleImportedM3U(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            let granted = url.startAccessingSecurityScopedResource()
            defer { if granted { url.stopAccessingSecurityScopedResource() } }
            do {
                let text = try String(contentsOf: url, encoding: .utf8)
                let name = url.deletingPathExtension().lastPathComponent
                Task {
                    _ = try await store.addM3UProfile(name: name, urlString: url.lastPathComponent, rawContent: text)
                    statusBanner = "Imported M3U playlist '\(name)'."
                }
            } catch {
                statusBanner = "Import failed: \(error.localizedDescription)"
            }
        case .failure(let error):
            statusBanner = "Import canceled or failed: \(error.localizedDescription)"
        }
    }
}

// MARK: - Add Xtream Codes Sheet

struct AddXtreamAccountSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var serverURL = ""
    @State private var username = ""
    @State private var password = ""
    @State private var liveFormat: LiveStreamFormat = .m3u8
    @State private var customUserAgent = "CarStreamTV/1.0 (iOS; AppleTV)"
    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Xtream Codes Server") {
                    TextField("Playlist Name (e.g. Home IPTV)", text: $name)
                    TextField("Server URL (http://host:port)", text: $serverURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Username", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("Password", text: $password)
                }

                Section("Stream Settings") {
                    Picker("Live Format", selection: $liveFormat) {
                        ForEach(LiveStreamFormat.allCases) { fmt in
                            Text(fmt.displayName).tag(fmt)
                        }
                    }
                    TextField("Custom User-Agent", text: $customUserAgent)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Add Xtream Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isSaving {
                        ProgressView()
                    } else {
                        Button("Connect & Sync") {
                            saveAccount()
                        }
                        .disabled(serverURL.trimmingCharacters(in: .whitespaces).isEmpty || username.isEmpty || password.isEmpty)
                    }
                }
            }
        }
    }

    private func saveAccount() {
        isSaving = true
        errorMessage = nil
        Task {
            do {
                _ = try await store.addOrUpdateXtreamProfile(
                    name: name,
                    serverURL: serverURL,
                    username: username,
                    password: password,
                    preferredLiveFormat: liveFormat,
                    customUserAgent: customUserAgent
                )
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }
            isSaving = false
        }
    }
}

// MARK: - Add M3U URL Sheet

struct AddM3UPlaylistSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var urlString = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("M3U / M3U8 Playlist") {
                    TextField("Playlist Name", text: $name)
                    TextField("Playlist URL (https://.../playlist.m3u8)", text: $urlString)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Add M3U Playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isLoading {
                        ProgressView()
                    } else {
                        Button("Import") {
                            importM3U()
                        }
                        .disabled(urlString.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
            }
        }
    }

    private func importM3U() {
        isLoading = true
        errorMessage = nil
        Task {
            do {
                _ = try await store.addM3UProfile(name: name, urlString: urlString)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }
}
