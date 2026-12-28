import Observation
import WebKit

struct BlockedItem: Identifiable {
    enum Kind: String {
        case popup = "Popup"
        case redirect = "Page jump"
        case overlay = "Invisible layer"
    }

    let id = UUID()
    let kind: Kind
    let address: String
}

@Observable
final class BrowserModel: NSObject {
    static let home = URL(string: "https://anichi.cz/")!
    private static let maxLogEntries = 200

    private(set) var blocked: [BlockedItem] = []
    private(set) var blockedCount = 0
    private(set) var problem: String?

    @ObservationIgnored private(set) lazy var webView = makeWebView()

    func start() async {
        await installAdBlockRules()
        goHome()
    }

    func installAdBlockRules() async {
        do {
            if let rules = try await AdBlockRules.compile() {
                webView.configuration.userContentController.add(rules)
            }
        } catch {
            problem = "Ad address list failed to load: \(error.localizedDescription)"
        }
    }

    func goHome() {
        webView.load(URLRequest(url: Self.home))
    }

    func reload() {
        problem = nil
        if webView.url == nil { goHome() } else { webView.reload() }
    }

    func record(_ kind: BlockedItem.Kind, address: String) {
        blockedCount += 1
        blocked.insert(BlockedItem(kind: kind, address: address), at: 0)
        if blocked.count > Self.maxLogEntries { blocked.removeLast() }
    }

    private func makeWebView() -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.preferences.isElementFullscreenEnabled = true
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
        configuration.userContentController.add(MessageRelay(model: self), name: "shield")
        configuration.userContentController.addUserScript(Self.shieldScript)

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        return webView
    }

    private static var shieldScript: WKUserScript {
        guard let url = Bundle.main.url(forResource: "shield", withExtension: "js"),
              let source = try? String(contentsOf: url, encoding: .utf8)
        else { preconditionFailure("shield.js is missing from the app bundle") }
        return WKUserScript(source: source, injectionTime: .atDocumentStart, forMainFrameOnly: false)
    }
}

extension BrowserModel: WKNavigationDelegate, WKUIDelegate {
    func webView(
        _ webView: WKWebView,
        decidePolicyFor action: WKNavigationAction
    ) async -> WKNavigationActionPolicy {
        guard let url = action.request.url else { return .cancel }
        let target: NavigationPolicy.Target = switch action.targetFrame?.isMainFrame {
        case true?: .mainFrame
        case false?: .subframe
        case nil: .newWindow
        }

        switch NavigationPolicy.decide(url: url, target: target, isLinkTap: action.navigationType == .linkActivated) {
        case .allow:
            return .allow
        case .openInPlace:
            webView.load(action.request)
            return .cancel
        case .block:
            record(target == .newWindow ? .popup : .redirect, address: url.absoluteString)
            return .cancel
        }
    }

    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for action: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        nil
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        problem = nil
    }

    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        let failure = error as NSError
        let wasCancelled = failure.code == NSURLErrorCancelled || failure.domain == "WebKitErrorDomain"
        if !wasCancelled { problem = error.localizedDescription }
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }
}

private final class MessageRelay: NSObject, WKScriptMessageHandler {
    private weak var model: BrowserModel?

    init(model: BrowserModel) {
        self.model = model
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: String] else { return }
        model?.record(body["kind"] == "overlay" ? .overlay : .popup, address: body["url"] ?? "")
    }
}
