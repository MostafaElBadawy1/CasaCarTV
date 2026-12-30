import SwiftUI

/// The open page with its controls.
struct WebBrowser: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var webApps: WebAppsManager

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                AppIconButton(symbol: "chevron.backward", label: "Back", action: webApps.goBack).disabled(!webApps.canGoBack)
                AppIconButton(symbol: "chevron.forward", label: "Forward", action: webApps.goForward).disabled(!webApps.canGoForward)
                AppIconButton(symbol: "arrow.clockwise", label: "Reload", action: webApps.reload)
                AppIconButton(
                    symbol: webApps.isVideoZoomed ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right",
                    label: webApps.isVideoZoomed ? "Show whole page" : "Fill with video",
                    action: webApps.toggleFullscreenVideoFocus
                )
                Spacer()
                AppButton(
                    title: store.isCarPlayConnected ? "Send to car" : "No car connected",
                    symbol: "car.fill",
                    kind: store.isCarPlayConnected ? .primary : .secondary,
                    action: webApps.sendToCarPlay
                )
                .disabled(!store.isCarPlayConnected)
            }
            .padding(.horizontal, AppDimensions.spaceS)
            .padding(.bottom, AppDimensions.spaceS)
            ProgressView()
                .progressViewStyle(.linear)
                .tint(AppColors.accentFill)
                .opacity(webApps.isLoading ? 1 : 0)
            WebPageHost(webView: webApps.webView)
        }
    }
}
