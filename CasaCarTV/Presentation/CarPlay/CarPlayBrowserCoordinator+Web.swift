import CarPlay

/// Websites the user can open on the car screen.
extension CarPlayBrowserCoordinator {
    func presentWebApps() {
        var sections: [CPListSection] = []
        if webApps.hasLoadedPage {
            let row = actionRow(
                webApps.currentTitle.nilIfBlank ?? "Current page",
                detail: webApps.isProjectedToCarPlay ? "On this screen" : "Open on your iPhone",
                symbol: "play.display"
            ) {
                $0.webApps.sendToCarPlay()
                $0.popToRoot()
            }
            sections.append(CPListSection(items: [row], header: "Open now", sectionIndexTitle: nil))
        }
        let rows = webApps.allBookmarks.prefix(pageSize - 1).map { app in
            actionRow(app.name, detail: URL(string: app.urlString)?.host() ?? app.urlString, symbol: app.symbolName) {
                $0.webApps.open(bookmark: app, projectImmediately: true)
                $0.popToRoot()
            }
        }
        sections.append(CPListSection(items: rows, header: "Websites", sectionIndexTitle: nil))
        push(CPListTemplate(title: "Web", sections: sections))
    }
}
