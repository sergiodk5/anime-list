import SwiftUI
import WebKit

struct PlayerScreen: View {
    @State private var browser = BrowserModel()
    @State private var showsLog = false

    var body: some View {
        VStack(spacing: 0) {
            if let problem = browser.problem {
                Text(problem)
                    .font(.footnote)
                    .frame(maxWidth: .infinity)
                    .padding(8)
                    .background(.red.opacity(0.6))
            }
            WebViewContainer(webView: browser.webView)
            controls
        }
        .background(.black)
        .preferredColorScheme(.dark)
        .task { await browser.start() }
        .sheet(isPresented: $showsLog) { BlockedLog(items: browser.blocked) }
    }

    private var controls: some View {
        HStack {
            button("Back", icon: "chevron.left") { browser.webView.goBack() }
            button("Forward", icon: "chevron.right") { browser.webView.goForward() }
            button("Home", icon: "house") { browser.goHome() }
            button("Reload", icon: "arrow.clockwise") { browser.reload() }
            Button { showsLog = true } label: {
                Label("\(browser.blockedCount)", systemImage: "shield.lefthalf.filled")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .accessibilityLabel("\(browser.blockedCount) blocked")
        }
        .tint(.purple)
    }

    private func button(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).frame(maxWidth: .infinity, minHeight: 44)
        }
        .accessibilityLabel(title)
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
