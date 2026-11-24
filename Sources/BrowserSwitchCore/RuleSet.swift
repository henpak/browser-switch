import Foundation

/// All rules, in file order.
public struct RuleSet: Equatable, Sendable {
    public private(set) var rules: [Rule]

    public init(_ rules: [Rule] = []) {
        self.rules = rules
    }

    /// The most specific rule for `url`: link before host before domain. Within one level the rule
    /// listed first wins (only relevant for duplicates added by hand).
    public func bestMatch(for url: URL) -> Rule? {
        for level in RuleLevel.allCases {
            if let rule = rules.first(where: { $0.level == level && $0.matches(url) }) {
                return rule
            }
        }
        return nil
    }

    /// Adds `rule`, replacing every rule with the same level and pattern. Rules on other levels stay.
    public mutating func upsert(_ rule: Rule) {
        if let index = rules.firstIndex(where: { $0.level == rule.level && $0.pattern == rule.pattern }) {
            rules[index] = rule
            var seen = false
            rules.removeAll { candidate in
                guard candidate.level == rule.level, candidate.pattern == rule.pattern else { return false }
                defer { seen = true }
                return seen
            }
        } else {
            rules.append(rule)
        }
    }
}
