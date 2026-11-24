import Foundation

/// What `RuleFile.load()` found.
public enum RuleFileState: Equatable, Sendable {
    /// No file yet: no rules.
    case missing
    /// Parsed. `skippedEntries` counts single rules that were invalid and ignored.
    case ok(RuleSet, skippedEntries: Int)
    /// The file exists but is unreadable, not valid JSON or of an unknown version. It is never
    /// overwritten in this state, so hand edits are not lost.
    case invalid

    /// The rules to apply: none when the file is missing or invalid.
    public var rules: RuleSet {
        if case .ok(let set, _) = self { return set }
        return RuleSet()
    }
}

public enum RuleFileError: Error, Equatable {
    /// `save` refused to overwrite a file that could not be parsed.
    case refusingToOverwriteInvalidFile
}

/// `rules.json`: the rules as human-readable JSON.
///
/// ```json
/// { "rules" : [ { "level" : "host", "pattern" : "contoso.sharepoint.com",
///                 "profileDirectory" : "Profile 1", "profileName" : "Arbeit" } ],
///   "version" : 1 }
/// ```
public struct RuleFile: Sendable {
    public static let currentVersion = 1

    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    /// `~/Library/Application Support/BrowserSwitch/rules.json`
    public static func defaultURL(home: URL) -> URL {
        home.appendingPathComponent("Library/Application Support/BrowserSwitch/rules.json")
    }

    public func load() -> RuleFileState {
        guard FileManager.default.fileExists(atPath: url.path) else { return .missing }
        guard let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(FileFormat.self, from: data),
              file.version == Self.currentVersion else { return .invalid }
        let rules = file.rules.compactMap(\.rule)
        return .ok(RuleSet(rules), skippedEntries: file.rules.count - rules.count)
    }

    /// Writes `rules` atomically. Refuses to overwrite a file that is currently invalid.
    public func save(_ rules: RuleSet) throws {
        if load() == .invalid { throw RuleFileError.refusingToOverwriteInvalidFile }
        try write(rules)
    }

    /// Creates an empty, valid rule file if there is none yet. Leaves existing files untouched.
    public func createIfMissing() throws {
        guard !FileManager.default.fileExists(atPath: url.path) else { return }
        try write(RuleSet())
    }

    private func write(_ rules: RuleSet) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        var data = try encoder.encode(FileFormat(version: Self.currentVersion, rules: rules.rules.map(LenientRule.init)))
        data.append(0x0A)
        try data.write(to: url, options: .atomic)
    }
}

private struct FileFormat: Codable {
    let version: Int
    let rules: [LenientRule]
}

/// A rule entry that decodes to `nil` instead of failing the whole file. Patterns written by hand
/// are normalized (host lower-cased, trailing dot removed).
private struct LenientRule: Codable {
    let rule: Rule?

    init(_ rule: Rule) {
        self.rule = rule
    }

    init(from decoder: Decoder) throws {
        guard let decoded = try? Rule(from: decoder),
              !decoded.profileDirectory.isEmpty,
              let pattern = Self.normalize(decoded.pattern, level: decoded.level) else {
            rule = nil
            return
        }
        rule = Rule(level: decoded.level, pattern: pattern, profileDirectory: decoded.profileDirectory, profileName: decoded.profileName)
    }

    func encode(to encoder: Encoder) throws {
        try rule.encode(to: encoder)
    }

    private static func normalize(_ pattern: String, level: RuleLevel) -> String? {
        let trimmed = pattern.trimmingCharacters(in: .whitespaces)
        switch level {
        case .host, .domain:
            let host = RegistrableDomain.normalize(trimmed)
            return host.isEmpty || host.contains("/") ? nil : host
        case .link:
            guard let slash = trimmed.firstIndex(of: "/") else { return nil }
            let host = RegistrableDomain.normalize(String(trimmed[..<slash]))
            return host.isEmpty ? nil : host + trimmed[slash...]
        }
    }
}
