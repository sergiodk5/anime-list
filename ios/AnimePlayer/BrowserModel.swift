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
    static let trackerWorld = WKContentWorld.world(name: "anime-list")
    private static let maxLogEntries = 200

    private(set) var blocked: [BlockedItem] = []
    private(set) var blockedCount = 0
    private(set) var setupProblem: String?
    private(set) var pageProblem: String?

    var problem: String? { pageProblem ?? setupProblem }

    @ObservationIgnored private(set) lazy var webView = makeWebView()
    @ObservationIgnored private let store: TrackingStore
    @ObservationIgnored private var hasInstalledRules = false

    init(store: TrackingStore = TrackingStore()) {
        self.store = store
        super.init()
        if store.foundUnreadableFile {
            setupProblem = "Your saved lists could not be read. A copy was kept and a new list was started."
        }
    }

    var hasPage: Bool { webView.url != nil }

    func open(_ url: URL) async {
        if !hasInstalledRules {
            hasInstalledRules = true
            await installAdBlockRules()
        }
        webView.load(URLRequest(url: url))
    }

    private func installAdBlockRules() async {
        do {
            if let rules = try await AdBlockRules.compile() {
                webView.configuration.userContentController.add(rules)
            }
        } catch {
            setupProblem = "Ad address list failed to load: \(error.localizedDescription)"
        }
    }

    func goHome() {
        webView.load(URLRequest(url: Self.home))
    }

    func reload() {
        pageProblem = nil
        if hasPage { webView.reload() } else { goHome() }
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
        configuration.userContentController.addScriptMessageHandler(
            StorageHandler(store: store),
            contentWorld: Self.trackerWorld,
            name: "storage"
        )
        configuration.userContentController.addUserScript(WKUserScript(
            source: Self.bundledScript("shield"),
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false
        ))
        configuration.userContentController.addUserScript(WKUserScript(
            source: Self.bundledScript("content"),
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true,
            in: Self.trackerWorld
        ))

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        return webView
    }

    private static func bundledScript(_ name: String) -> String {
        guard let url = Bundle.main.url(forResource: name, withExtension: "js"),
              let source = try? String(contentsOf: url, encoding: .utf8)
        else { preconditionFailure("\(name).js is missing. Run `npm run build:ios` and build again.") }
        return source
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

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        pageProblem = nil
    }

    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        let failure = error as NSError
        let wasCancelled = failure.code == NSURLErrorCancelled || failure.domain == "WebKitErrorDomain"
        if !wasCancelled { pageProblem = error.localizedDescription }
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

private final class StorageHandler: NSObject, WKScriptMessageHandlerWithReply {
    private let store: TrackingStore

    init(store: TrackingStore) {
        self.store = store
    }

    func userContentController(
        _ controller: WKUserContentController,
        didReceive message: WKScriptMessage
    ) async -> (Any?, String?) {
        guard let body = message.body as? [String: Any], let operation = body["operation"] as? String else {
            return (nil, "Malformed storage request")
        }
        let keys = body["keys"] as? [String] ?? []

        do {
            switch operation {
            case "get": return (store.values(for: keys), nil)
            case "set": try store.set(body["items"] as? [String: String] ?? [:])
            case "remove": try store.remove(keys)
            case "clear": try store.clear()
            default: return (nil, "Unknown storage operation: \(operation)")
            }
            return (NSNull(), nil)
        } catch {
            return (nil, error.localizedDescription)
        }
    }
}
