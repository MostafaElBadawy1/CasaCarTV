import SwiftUI

/// Websites on the phone, or a remote control for the page on the car screen.
struct WebView: View {
    @EnvironmentObject private var webApps: WebAppsManager
    @State private var address = ""
    @State private var isAddingWebsite = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if webApps.isProjectedToCarPlay {
                    CarScreenRemote()
                } else {
                    AppTextField(placeholder: "Search or enter website", text: $address, symbol: "globe", isAddress: true) {
                        webApps.open(urlString: address)
                    }
                    .padding(.horizontal, AppDimensions.spaceL)
                    .padding(.vertical, AppDimensions.spaceS)
                    if webApps.hasLoadedPage { WebBrowser() } else { WebsiteGrid() }
                }
            }
            .background(AppColors.background)
            .navigationTitle(webApps.isProjectedToCarPlay ? "On the car screen" : "Web")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
        }
        .sheet(isPresented: $isAddingWebsite) {
            AddWebsiteView(name: webApps.currentTitle, address: webApps.currentURLString)
        }
        .onChange(of: webApps.currentURLString) { _, url in
            address = url == "about:blank" ? "" : url
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        if webApps.hasLoadedPage {
            ToolbarItem(placement: .topBarLeading) {
                AppIconButton(symbol: "xmark", label: "Close page", font: .body, action: webApps.closeWebSession)
            }
        }
        if !webApps.isProjectedToCarPlay {
            ToolbarItem(placement: .topBarTrailing) {
                AppIconButton(symbol: "plus", label: "Add website", font: .body) { isAddingWebsite = true }
            }
        }
    }
}
