/// Determines the registrable domain of a host ("eTLD+1"), e.g. `sharepoint.com` for
/// `contoso.sharepoint.com`, used by rules of the level "Ganze Domain".
///
/// This is deliberately not the full Public Suffix List: it takes the last two labels, or the last
/// three when the host ends in one of a few well-known multi-label suffixes (`co.uk`, `com.au`, …).
public enum RegistrableDomain {
    /// Multi-label public suffixes under which the registrable domain has three labels.
    static let multiLabelSuffixes: Set<String> = [
        // United Kingdom
        "co.uk", "org.uk", "me.uk", "ltd.uk", "plc.uk", "net.uk", "ac.uk", "gov.uk", "nhs.uk", "sch.uk",
        // Austria
        "co.at", "or.at", "ac.at", "gv.at",
        // Australia, New Zealand
        "com.au", "net.au", "org.au", "edu.au", "gov.au", "co.nz", "org.nz", "net.nz", "govt.nz",
        // Asia
        "co.jp", "ne.jp", "or.jp", "ac.jp", "go.jp", "co.kr", "or.kr", "com.cn", "net.cn", "org.cn",
        "com.hk", "com.sg", "com.tw", "co.in", "net.in", "org.in", "co.id", "co.th", "com.my",
        // Americas, Africa, others
        "com.br", "net.br", "org.br", "com.mx", "com.ar", "co.za", "org.za", "com.tr", "co.il",
    ]

    /// The registrable domain of `host`, or `nil` for IP addresses, `localhost`, single-label hosts
    /// and hosts that are themselves a known public suffix.
    public static func of(host: String) -> String? {
        let host = Self.normalize(host)
        guard !host.isEmpty, !isIPAddress(host) else { return nil }
        let labels = host.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        guard labels.count >= 2, !labels.contains(where: \.isEmpty) else { return nil }

        let lastTwo = labels.suffix(2).joined(separator: ".")
        if multiLabelSuffixes.contains(lastTwo) {
            guard labels.count >= 3 else { return nil }
            return labels.suffix(3).joined(separator: ".")
        }
        return lastTwo
    }

    /// Lower-cased host without a trailing dot.
    static func normalize(_ host: String) -> String {
        var host = host.lowercased()
        while host.hasSuffix(".") { host.removeLast() }
        return host
    }

    static func isIPAddress(_ host: String) -> Bool {
        if host.contains(":") || host.hasPrefix("[") { return true } // IPv6
        let parts = host.split(separator: ".", omittingEmptySubsequences: false)
        return parts.count == 4 && parts.allSatisfy { part in
            !part.isEmpty && part.count <= 3 && part.allSatisfy(\.isASCIIDigit)
        }
    }
}

extension Character {
    var isASCIIDigit: Bool { isASCII && isNumber }
}
