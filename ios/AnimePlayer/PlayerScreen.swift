import SwiftUI
import WebKit

struct PlayerScreen: View {
    let browser: BrowserModel
    @Environment(\.dismiss) private var dismiss
    @State private var showsLog = false

    var body: some View {
        VStack(spacing: 0) {
            if let problem = browser.problem { ProblemBanner(text: problem) }
            WebViewContainer(webView: browser.webView)
            controls
        }
        .background(.black)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showsLog) { BlockedLog(items: browser.blocked) }
    }

    private var controls: some View {
        HStack {
            button("My lists", icon: "list.bullet", action: showLists)
            button("Back", icon: "chevron.left") { browser.webView.goBack() }
            button("Forward", icon: "chevron.right") { browser.webView.goForward() }
            button("Anichi home", icon: "house") { browser.goHome() }
            button("Reload", icon: "arrow.clockwise") { browser.reload() }
            Button { showsLog = true } label: {
                Label("\(browser.blockedCount)", systemImage: "shield.lefthalf.filled")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .accessibilityLabel("\(browser.blockedCount) blocked")
        }
        .tint(.purple)
    }

    private func showLists() {
        browser.webView.pauseAllMediaPlayback()
        dismiss()
    }

    private func button(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).frame(maxWidth: .infinity, minHeight: 44)
        }
        .accessibilityLabel(title)
    }
}

struct ProblemBanner: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.footnote)
            .frame(maxWidth: .infinity)
            .padding(8)
            .background(.red.opacity(0.6))
    }
}

private struct BlockedLog: View {
    let items: [BlockedItem]

    var body: some View {
        NavigationStack {
            List(items) { item in
                VStack(alignment: .leading) {
                    Text(item.kind.rawValue).font(.headline)
                    Text(item.address).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
                }
            }
            .overlay {
                if items.isEmpty { ContentUnavailableView("Nothing blocked yet", systemImage: "shield") }
            }
            .navigationTitle("Blocked")
        }
    }
}

private struct WebViewContainer: UIViewRepresentable {
    let webView: WKWebView

    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
