import SwiftUI

/// Saves a website to the Web tab and Home.
struct AddWebsiteView: View {
    @EnvironmentObject private var webApps: WebAppsManager
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var address: String

    /// Prefills the open page. The user edits their own copy from there.
    init(name: String = "", address: String = "") {
        _name = State(initialValue: name)
        _address = State(initialValue: address)
    }

    var body: some View {
        NavigationStack {
            Form {
                AppFormField(title: "Name", text: $name)
                AppFormField(title: "Website", text: $address, isAddress: true)
            }
            .appForm()
            .navigationTitle("Add website")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { AppMenuButton(title: "Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    AppMenuButton(title: "Save") {
                        webApps.addCustomBookmark(name: name, urlString: address)
                        dismiss()
                    }
                    .disabled(address.nilIfBlank == nil)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
