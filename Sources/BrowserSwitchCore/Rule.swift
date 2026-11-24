import Foundation

/// How much of a link a rule remembers. Declared from most to least specific.
public enum RuleLevel: String, Codable, CaseIterable, Sendable {
    /// Host and path, without query, fragment and port.
    case link
    /// Exactly this host.
    case host
    /// The registrable domain and all its subdomains.
    case domain
}

/// Assigns links to a Brave profile. Stored in `rules.json`.
public struct Rule: Equatable, Codable, Sendable {
    public let level: RuleLevel
    /// Normalized pattern, see `RulePattern`.
    public let pattern: String
    /// Stable profile identifier (Brave profile directory).
    public let profileDirectory: String
    /// Profile name when the rule was saved; only used to explain a missing profile.
    public let profileName: String

    public init(level: RuleLevel, pattern: String, profileDirectory: String, profileName: String) {
        self.level = level
        self.pattern = pattern
        self.profileDirectory = profileDirectory
        self.profileName = profileName
    }

    /// A rule of `level` for `url` pointing to `profile`, or `nil` if `url` has no pattern on that
    /// level (e.g. no domain for an IP address, or not an http/https URL).
    public init?(level: RuleLevel, url: URL, profile: BraveProfile) {
        guard let pattern = RulePattern.pattern(level: level, url: url) else { return nil }
        self.init(level: level, pattern: pattern, profileDirectory: profile.directory, profileName: profile.name)
    }

    /// Whether this rule applies to `url`.
    public func matches(_ url: URL) -> Bool {
        guard let host = RulePattern.host(of: url) else { return false }
        switch level {
        case .link:
            return RulePattern.pattern(level: .link, url: url) == pattern
        case .host:
            return host == pattern
        case .domain:
            return host == pattern || host.hasSuffix("." + pattern)
        }
    }
}

/// Builds the normalized patterns rules are stored and compared with.
public enum RulePattern {
    /// Only web links can be matched by rules.
    static let schemes: Set<String> = ["http", "https"]

    /// Lower-cased host without port and trailing dot, for http/https URLs only.
    public static func host(of url: URL) -> String? {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let scheme = components.scheme?.lowercased(), schemes.contains(scheme),
              let rawHost = components.host else { return nil }
        let host = RegistrableDomain.normalize(rawHost)
        return host.isEmpty ? nil : host
    }

    /// The pattern of `url` on `level`:
    /// - `.link`: `host` + path as written (percent-encoded, case kept); an empty path becomes `/`.
    /// - `.host`: `host`.
    /// - `.domain`: the registrable domain of `host`, if it has one.
    public static func pattern(level: RuleLevel, url: URL) -> String? {
        guard let host = host(of: url) else { return nil }
        switch level {
        case .link:
            guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
            let path = components.percentEncodedPath.isEmpty ? "/" : components.percentEncodedPath
            return host + path
        case .host:
            return host
        case .domain:
            return RegistrableDomain.of(host: host)
        }
    }
}
