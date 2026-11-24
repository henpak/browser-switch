import Foundation

/// A link BrowserSwitch handed to Brave.
public struct RecentLink: Equatable, Sendable {
    public let url: URL
    /// Profile the link was opened in, `nil` for "last active profile".
    public let profileName: String?

    public init(url: URL, profileName: String?) {
        self.url = url
        self.profileName = profileName
    }

    /// Host and path for the menu, shortened in the middle to `maxLength` characters.
    public func menuTitle(maxLength: Int = 60) -> String {
        var text: String
        if url.isFileURL {
            text = url.lastPathComponent
        } else {
            let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
            text = (components?.host ?? url.absoluteString) + (components?.path ?? "")
            if text.hasSuffix("/") { text.removeLast() }
        }
        guard text.count > maxLength, maxLength > 1 else { return text }
        let head = (maxLength - 1) / 2
        let tail = maxLength - 1 - head
        return String(text.prefix(head)) + "…" + String(text.suffix(tail))
    }
}

/// The most recently opened links, newest first. Kept in memory only: URLs can be confidential.
public struct RecentLinks: Equatable, Sendable {
    public static let defaultCapacity = 10

    public let capacity: Int
    public private(set) var entries: [RecentLink] = []

    public init(capacity: Int = RecentLinks.defaultCapacity) {
        self.capacity = capacity
    }

    /// Puts `link` first. An entry with the same URL moves up instead of appearing twice.
    public mutating func add(_ link: RecentLink) {
        entries.removeAll { $0.url == link.url }
        entries.insert(link, at: 0)
        if entries.count > capacity {
            entries.removeLast(entries.count - capacity)
        }
    }
}
