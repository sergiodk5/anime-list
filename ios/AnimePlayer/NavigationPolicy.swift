import Foundation

enum NavigationPolicy {
    enum Target {
        case mainFrame
        case subframe
        case newWindow
    }

    enum Decision {
        case allow
        case openInPlace
        case block
    }

    private static let subframeSchemes: Set<String> = ["https", "http", "about", "blob", "data"]

    static func decide(url: URL, target: Target, isLinkTap: Bool) -> Decision {
        switch target {
        case .mainFrame:
            return isAnichi(url) || url.absoluteString == "about:blank" ? .allow : .block
        case .subframe:
            return subframeSchemes.contains(url.scheme?.lowercased() ?? "") ? .allow : .block
        case .newWindow:
            return isLinkTap && isAnichi(url) ? .openInPlace : .block
        }
    }

    static func isAnichi(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "https", let host = url.host()?.lowercased() else { return false }
        return host.wholeMatch(of: /(.+\.)?anichi\.[a-z]{2,}/) != nil
    }
}
