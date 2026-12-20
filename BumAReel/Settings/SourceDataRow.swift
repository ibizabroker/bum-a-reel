import SwiftUI
import WebKit

struct SourceDataRow: View {
    let source: ReelSource
    @State private var message: String?
    @State private var confirming = false

    var body: some View {
        LabeledContent {
            switch ReelController.shared(for: source).loginState {
            case .loggedIn:
                Button("Log out & clear data", role: .destructive) { confirming = true }
                    .confirmationDialog("Clear \(source.displayName) data?", isPresented: $confirming) {
                        Button("Log out & clear data", role: .destructive) { Task { await clear() } }
                    } message: {
                        Text("Removes cookies and site data for this source.")
                    }
            case .loggedOut:
                Text("Not logged in").foregroundStyle(.secondary)
            case .unknown:
                EmptyView()
            }
        } label: {
            Label {
                Text(source.shortName)
            } icon: {
                Image(source.iconAsset)
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 14, height: 14)
                    .foregroundStyle(.primary)
            }
        }
        if let message {
            Text(message).font(.caption).foregroundStyle(.secondary)
        }
    }

    /// `WKWebsiteDataStore.remove(forIdentifier:)` crashes WebKit when no store process exists yet, so clear the data in place.
    /// This also works while the panel's web view is live, and leaves the store identifier intact.
    private func clear() async {
        let store = WKWebsiteDataStore(forIdentifier: source.dataStoreID)
        await store.removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: .distantPast)
        let controller = ReelController.shared(for: source)
        controller.reload()
        controller.refreshLoginState()
        message = "Cleared."
    }
}
