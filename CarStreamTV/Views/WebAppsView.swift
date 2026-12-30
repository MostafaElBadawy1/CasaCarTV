import SwiftUI
import WebKit

struct WebAppsView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var webApps: WebAppsManager

    @State private var urlInput = ""
    @State private var showAddBookmark = false

    private let columns = [
        GridItem(.adaptive(minimum: 100, maximum: 140), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                addressBar

                if webApps.isProjectedToCarPlay {
                    carPlayRemoteView
                } else if webApps.hasLoadedPage {
                    activePhoneBrowserView
                } else {
                    launcherGridView
                }
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Apps & Web")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if webApps.hasLoadedPage {
                        Button {
                            webApps.closeWebSession()
                            urlInput = ""
                        } label: {
                            Label("Close", systemImage: "xmark.circle.fill")
                                .foregroundStyle(.red)
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddBookmark = true
                    } label: {
                        Image(systemName: "plus.circle")
                            .foregroundStyle(.cyan)
                    }
                }
            }
            .sheet(isPresented: $showAddBookmark) {
                AddWebBookmarkSheet(initialURL: webApps.currentURLString, initialName: webApps.currentTitle)
                    .environmentObject(webApps)
            }
            .onChange(of: webApps.currentURLString) { _, newURL in
                if !newURL.isEmpty && newURL != "about:blank" {
                    urlInput = newURL
                }
            }
        }
    }

    // MARK: - Address Bar

    private var addressBar: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "globe")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField("Enter URL or search (e.g. youtube.com)", text: $urlInput)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.go)
                    .onSubmit {
                        webApps.open(urlString: urlInput)
                    }
                if !urlInput.isEmpty {
                    Button {
                        urlInput = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.1)))

            Button("Go") {
                webApps.open(urlString: urlInput)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.cyan)
            .disabled(urlInput.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    // MARK: - Launcher Grid

    private var launcherGridView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                CarPlayStatusPill()

                VStack(alignment: .leading, spacing: 6) {
                    Text("Sign in once — your accounts & cookies stay cached automatically. Pick a video on your iPhone, then tap Send to CarPlay.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("Note: YouTube, Twitch, Kick, Plex, Jellyfin, and HTML5 web sites play cleanly. DRM services like Netflix block playback inside iOS WebViews.")
                        .font(.caption2)
                        .foregroundStyle(.orange.opacity(0.9))
                }
                .padding(.horizontal, 16)

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(webApps.allBookmarks) { app in
                        appTile(app)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 96)
            }
            .padding(.top, 8)
        }
    }

    private func appTile(_ app: WebAppBookmark) -> some View {
        VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(accentColor(for: app.accentName).opacity(0.18))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(accentColor(for: app.accentName).opacity(0.45), lineWidth: 1)
                    )
                    .frame(height: 68)

                Image(systemName: app.symbolName)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(accentColor(for: app.accentName))
            }

            Text(app.name)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            webApps.open(bookmark: app, projectImmediately: false)
        }
        .contextMenu {
            Button {
                webApps.open(bookmark: app, projectImmediately: true)
            } label: {
                Label("Open Directly on CarPlay", systemImage: "car.fill")
            }
            if !app.isBuiltIn {
                Button(role: .destructive) {
                    webApps.deleteCustomBookmark(app)
                } label: {
                    Label("Remove Bookmark", systemImage: "trash")
                }
            }
        }
    }

    // MARK: - Active iPhone Browser View

    private var activePhoneBrowserView: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button { webApps.goBack() } label: {
                    Image(systemName: "chevron.left")
                }
                .disabled(!webApps.canGoBack)

                Button { webApps.goForward() } label: {
                    Image(systemName: "chevron.right")
                }
                .disabled(!webApps.canGoForward)

                Button { webApps.reload() } label: {
                    Image(systemName: "arrow.clockwise")
                }

                Spacer()

                Button {
                    webApps.toggleFullscreenVideoFocus()
                } label: {
                    Label(webApps.isVideoZoomed ? "Unzoom" : "Zoom", systemImage: webApps.isVideoZoomed ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color.white.opacity(0.14)))
                }

                Button {
                    webApps.sendToCarPlay()
                } label: {
                    Label("Send to CarPlay", systemImage: "car.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(.cyan))
                }
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.06))

            if webApps.isLoading {
                ProgressView()
                    .progressViewStyle(.linear)
                    .tint(.cyan)
            }

            SharedWebViewContainer(webView: webApps.webView)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Projected to CarPlay Remote Panel

    private var carPlayRemoteView: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 10) {
                    Image(systemName: "car.fill")
                        .font(.system(size: 42))
                        .foregroundStyle(.green)

                    Text("Playing on CarPlay Screen")
                        .font(.title3.bold())
                        .foregroundStyle(.white)

                    Text(webApps.currentTitle.nilIfBlank ?? webApps.currentURLString)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .padding(.horizontal, 20)
                }
                .padding(.top, 24)

                HStack(spacing: 26) {
                    Button { webApps.seek(by: -15) } label: {
                        Image(systemName: "gobackward.15")
                            .font(.title)
                    }

                    Button { webApps.togglePlayPause() } label: {
                        Image(systemName: webApps.isWebVideoPaused ? "play.circle.fill" : "pause.circle.fill")
                            .font(.system(size: 58))
                            .foregroundStyle(.cyan)
                    }

                    Button { webApps.seek(by: 15) } label: {
                        Image(systemName: "goforward.15")
                            .font(.title)
                    }
                }
                .foregroundStyle(.white)

                HStack(spacing: 12) {
                    Button { webApps.scrollPage(deltaY: -360) } label: {
                        Label("Scroll Up", systemImage: "arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.white)

                    Button { webApps.scrollPage(deltaY: 360) } label: {
                        Label("Scroll Down", systemImage: "arrow.down")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.white)
                }
                .padding(.horizontal, 24)

                VStack(spacing: 10) {
                    Button {
                        webApps.toggleFullscreenVideoFocus()
                    } label: {
                        Label(
                            webApps.isVideoZoomed ? "Exit Fullscreen Video Focus" : "Zoom Video Fullscreen on CarPlay",
                            systemImage: webApps.isVideoZoomed ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.cyan)
                    .foregroundStyle(.black)

                    Button {
                        webApps.bringBackToPhone(pauseWebVideo: false)
                    } label: {
                        Label("Control / Browse on iPhone", systemImage: "iphone")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.white)

                    Button(role: .destructive) {
                        webApps.closeWebSession()
                        urlInput = ""
                    } label: {
                        Label("Close Web App (Keep Login Cached)", systemImage: "xmark.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.red)
                }
                .padding(.horizontal, 24)
            }
            .padding(.bottom, 96)
        }
    }

    private func accentColor(for name: String) -> Color {
        switch name {
        case "red": return .red
        case "purple": return .purple
        case "green": return .green
        case "orange": return .orange
        case "blue": return .blue
        case "teal": return .teal
        default: return .cyan
        }
    }
}

// MARK: - Reparent-Safe WKWebView Controller Host

struct SharedWebViewContainer: UIViewControllerRepresentable {
    let webView: WKWebView

    func makeUIViewController(context: Context) -> WebViewHostViewController {
        let vc = WebViewHostViewController()
        vc.attach(webView)
        return vc
    }

    func updateUIViewController(_ uiViewController: WebViewHostViewController, context: Context) {
        uiViewController.attach(webView)
    }

    final class WebViewHostViewController: UIViewController {
        private weak var hostedWebView: WKWebView?

        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .black
        }

        func attach(_ wv: WKWebView) {
            hostedWebView = wv
            if wv.superview !== view {
                wv.removeFromSuperview()
                wv.translatesAutoresizingMaskIntoConstraints = true
                wv.autoresizingMask = [.flexibleWidth, .flexibleHeight]
                wv.scrollView.isScrollEnabled = true
                wv.scrollView.bounces = true
                wv.scrollView.alwaysBounceVertical = true
                wv.isUserInteractionEnabled = true
                wv.frame = view.bounds
                view.addSubview(wv)
            }
        }

        override func viewDidLayoutSubviews() {
            super.viewDidLayoutSubviews()
            if let wv = hostedWebView, wv.superview === view, wv.frame != view.bounds {
                wv.frame = view.bounds
            }
        }
    }
}

// MARK: - Add Custom Bookmark Sheet

struct AddWebBookmarkSheet: View {
    @EnvironmentObject private var webApps: WebAppsManager
    @Environment(\.dismiss) private var dismiss

    @State private var name: String
    @State private var urlString: String

    init(initialURL: String = "", initialName: String = "") {
        _urlString = State(initialValue: initialURL)
        _name = State(initialValue: initialName)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Website Details") {
                    TextField("Name (e.g. Jellyfin, My Site)", text: $name)
                    TextField("URL (https://...)", text: $urlString)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }
            .navigationTitle("Add Website")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        webApps.addCustomBookmark(name: name, urlString: urlString)
                        dismiss()
                    }
                    .disabled(urlString.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
