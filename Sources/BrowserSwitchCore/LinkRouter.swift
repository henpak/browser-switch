import Foundation

/// Where an incoming link goes.
public enum Route: Equatable, Sendable {
    /// Hand the link to Brave without a profile: it opens in the last active profile.
    case openActive
    /// A rule matched and its profile exists.
    case open(BraveProfile)
    /// Show the picker (⌥ held, or the matching rule's profile is gone).
    case picker(PickerState)
    /// Brave's profile list cannot be read: show the existing hint.
    case profilesUnreadable
}

public enum LinkRouter {
    /// Decides where `url` goes.
    ///
    /// `loadProfiles` is only called when a rule matched or ⌥ is held, so unknown links do not pay
    /// for reading Brave's `Local State`.
    public static func decide(
        url: URL,
        rules: RuleSet,
        optionHeld: Bool,
        loadProfiles: () -> Result<BraveProfileSnapshot, BraveProfileSourceError>
    ) -> Route {
        let rule = rules.bestMatch(for: url)
        guard optionHeld || rule != nil else { return .openActive }

        let snapshot: BraveProfileSnapshot
        switch loadProfiles() {
        case .failure(.notFound):
            // Brave was never started: there is nothing to choose from.
            return .openActive
        case .failure(.unreadable):
            return .profilesUnreadable
        case .success(let loaded):
            snapshot = loaded
        }
        guard !snapshot.profiles.isEmpty else { return .openActive }

        let ruleProfile = rule.flatMap { snapshot.profile(directory: $0.profileDirectory) }
        let missingName = (rule != nil && ruleProfile == nil) ? rule?.profileName : nil

        if !optionHeld, let ruleProfile {
            return .open(ruleProfile)
        }
        return .picker(PickerState(url: url, profiles: snapshot.profiles, existingRule: rule, missingProfileName: missingName))
    }
}
