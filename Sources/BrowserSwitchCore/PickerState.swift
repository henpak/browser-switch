import Foundation

/// What the picker remembers, in the order `Tab` cycles through them.
public enum PickerLevel: CaseIterable, Equatable, Sendable {
    /// Open once, save nothing.
    case once
    case link
    case host
    case domain

    public init(_ level: RuleLevel) {
        switch level {
        case .link: self = .link
        case .host: self = .host
        case .domain: self = .domain
        }
    }

    public var ruleLevel: RuleLevel? {
        switch self {
        case .once: nil
        case .link: .link
        case .host: .host
        case .domain: .domain
        }
    }
}

/// What happens when the user picks a profile.
public enum PickerResult: Equatable, Sendable {
    case openOnce(BraveProfile)
    case openAndSave(BraveProfile, Rule)
}

/// State of the profile picker panel, independent of AppKit.
public struct PickerState: Equatable, Sendable {
    /// Hosts of general sign-in pages. A rule for them would force every login into one profile.
    public static let loginHosts: Set<String> = [
        "login.microsoftonline.com", "login.microsoft.com", "login.live.com", "login.windows.net",
        "accounts.google.com",
    ]

    /// Profiles reachable with the keys `1`–`9`.
    public static let maxDigit = 9

    public let url: URL
    /// All profiles in Brave's order.
    public let profiles: [BraveProfile]
    /// The rule that currently matches the URL, if any.
    public let existingRule: Rule?
    /// Set when the matching rule points to a profile Brave no longer has.
    public let missingProfileName: String?
    /// Levels offered, in `Tab` order.
    public let availableLevels: [PickerLevel]
    public private(set) var level: PickerLevel

    public init(url: URL, profiles: [BraveProfile], existingRule: Rule? = nil, missingProfileName: String? = nil) {
        self.url = url
        self.profiles = profiles
        self.existingRule = existingRule
        self.missingProfileName = missingProfileName

        let host = RulePattern.host(of: url)
        if let host, !Self.loginHosts.contains(host) {
            availableLevels = PickerLevel.allCases.filter { level in
                guard let ruleLevel = level.ruleLevel else { return true }
                return RulePattern.pattern(level: ruleLevel, url: url) != nil
            }
        } else {
            availableLevels = [.once]
        }

        let preferred = existingRule.map { PickerLevel($0.level) } ?? .host
        level = availableLevels.contains(preferred) ? preferred : .once
    }

    /// Host of the URL for highlighting, `nil` for files.
    public var host: String? { RulePattern.host(of: url) }

    /// The pattern a rule on the current level would get, e.g. `sharepoint.com`; `nil` for "once".
    public var patternPreview: String? {
        level.ruleLevel.flatMap { RulePattern.pattern(level: $0, url: url) }
    }

    /// Directory of the profile the existing rule points to, if that profile still exists.
    public var existingRuleProfileDirectory: String? {
        guard let rule = existingRule, missingProfileName == nil else { return nil }
        return rule.profileDirectory
    }

    /// Selects `level` if it is offered (click on a level in the panel).
    public mutating func select(_ level: PickerLevel) {
        if availableLevels.contains(level) { self.level = level }
    }

    /// `Tab`
    public mutating func nextLevel() { step(by: 1) }

    /// `⇧Tab`
    public mutating func previousLevel() { step(by: -1) }

    private mutating func step(by offset: Int) {
        guard let index = availableLevels.firstIndex(of: level) else { return }
        let count = availableLevels.count
        level = availableLevels[((index + offset) % count + count) % count]
    }

    /// The profile for key `digit` (1-based), if there is one.
    public func profile(forDigit digit: Int) -> BraveProfile? {
        guard (1...Self.maxDigit).contains(digit), digit <= profiles.count else { return nil }
        return profiles[digit - 1]
    }

    /// The digit shown next to `profile`, `nil` beyond nine profiles.
    public func digit(for profile: BraveProfile) -> Int? {
        guard let index = profiles.firstIndex(of: profile), index < Self.maxDigit else { return nil }
        return index + 1
    }

    public func choose(_ profile: BraveProfile) -> PickerResult {
        guard let ruleLevel = level.ruleLevel, let rule = Rule(level: ruleLevel, url: url, profile: profile) else {
            return .openOnce(profile)
        }
        return .openAndSave(profile, rule)
    }
}
