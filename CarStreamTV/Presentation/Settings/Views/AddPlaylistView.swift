import SwiftUI
import UniformTypeIdentifiers

/// Adds a playlist from an account, a link or a file.
struct AddPlaylistView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var source = PlaylistSource.xtream
    @State private var name = ""
    @State private var address = ""
    @State private var username = ""
    @State private var password = ""
    @State private var liveFormat = LiveStreamFormat.m3u8
    @State private var isPickingFile = false
    @State private var isWorking = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Picker("Source", selection: $source) {
                    ForEach(PlaylistSource.allCases) { AppText($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .listRowBackground(AppColors.background)
                fields.listRowBackground(AppColors.surface)
                if let errorMessage {
                    AppText(verbatim: errorMessage, color: AppColors.live).listRowBackground(AppColors.surface)
                }
            }
            .appForm()
            .disabled(isWorking)
            .navigationTitle("Add playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { AppMenuButton(title: "Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    if isWorking {
                        ProgressView()
                    } else {
                        AppMenuButton(title: "Add", action: add).disabled(!canAdd)
                    }
                }
            }
            .fileImporter(isPresented: $isPickingFile, allowedContentTypes: Self.fileTypes, onCompletion: importFile)
        }
        .tint(AppColors.accent)
    }

    @ViewBuilder private var fields: some View {
        switch source {
        case .xtream:
            Section {
                AppFormField(title: "Server, such as http://example.com:8080", text: $address, isAddress: true)
                AppFormField(title: "Username", text: $username)
                AppFormField(title: "Password", text: $password, isSecret: true)
                AppFormField(title: "Name (optional)", text: $name)
            }
            Section {
                Picker("Live format", selection: $liveFormat) {
                    ForEach(LiveStreamFormat.allCases) { AppText(verbatim: $0.displayName).tag($0) }
                }
            }
        case .link:
            Section {
                AppFormField(title: "Playlist link", text: $address, isAddress: true)
                AppFormField(title: "Name (optional)", text: $name)
            }
            Section { AppMenuButton(title: "Choose a file", symbol: "doc") { isPickingFile = true } }
        }
    }

    private static let fileTypes: [UTType] = [.text, .plainText] + ["m3u", "m3u8"].compactMap { UTType(filenameExtension: $0) }

    private var canAdd: Bool {
        address.nilIfBlank != nil && (source == .link || (username.nilIfBlank != nil && !password.isEmpty))
    }

    private func add() {
        run {
            switch source {
            case .xtream:
                try await store.addXtreamAccount(XtreamLogin(
                    name: name, serverURL: address, username: username, password: password, liveFormat: liveFormat
                ))
            case .link:
                try await store.addM3UProfile(name: name, urlString: address)
            }
        }
    }

    private func importFile(_ result: Result<URL, Error>) {
        run {
            let url = try result.get()
            let hasAccess = url.startAccessingSecurityScopedResource()
            defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
            let text = try String(contentsOf: url, encoding: .utf8)
            let fileName = url.deletingPathExtension().lastPathComponent
            try await store.addM3UProfile(name: name.nilIfBlank ?? fileName, urlString: url.lastPathComponent, rawContent: text)
        }
    }

    /// Shows progress, then closes on success or explains what went wrong.
    private func run(_ work: @escaping () async throws -> Void) {
        isWorking = true
        errorMessage = nil
        Task {
            do {
                try await work()
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }
            isWorking = false
        }
    }
}
