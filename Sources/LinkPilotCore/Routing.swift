import Foundation

public struct ChromeProfile: Identifiable, Codable, Hashable {
    public var id: String
    public var name: String
    public init(id: String, name: String) { self.id = id; self.name = name }

    public static func isValidID(_ id: String) -> Bool {
        if id == "Default" { return true }
        guard id.hasPrefix("Profile ") else { return false }
        let digits = id.dropFirst(8).utf8
        return !digits.isEmpty && digits.allSatisfy { (48...57).contains($0) }
    }
}

public enum LinkError: LocalizedError {
    case invalidURL, unsafeCredentials, invalidHost, invalidPath, invalidProfile, invalidRequest
    public var errorDescription: String? {
        switch self {
        case .invalidURL: return String(localized: "Use a full address starting with http:// or https://.")
        case .unsafeCredentials: return String(localized: "Links with a username or password in the address are not accepted.")
        case .invalidHost: return String(localized: "Enter only the domain, such as github.com or localhost, without protocol, port, or path.")
        case .invalidPath: return String(localized: "The path must start with / and cannot contain ? or #.")
        case .invalidProfile: return String(localized: "The profile is not available. Refresh the Chrome profile list.")
        case .invalidRequest: return String(localized: "Invalid request. Use linkpilot://open?url=ADDRESS&profile=IDENTIFIER.")
        }
    }
}

public enum WebLink {
    public static func parse(_ text: String) throws -> URL {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !text.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) }),
              let parts = URLComponents(string: text),
              let scheme = parts.scheme?.lowercased(), ["http", "https"].contains(scheme),
              let host = parts.host, !host.isEmpty,
              let url = parts.url else { throw LinkError.invalidURL }
        guard parts.user == nil, parts.password == nil else { throw LinkError.unsafeCredentials }
        if let port = parts.port, !(1...65535).contains(port) { throw LinkError.invalidURL }
        return url
    }

    public static func normalizedHost(_ host: String) -> String {
        var result = host.lowercased()
        while result.hasSuffix(".") { result.removeLast() }
        return result
    }

    public static func validateHost(_ input: String) throws -> String {
        let host = normalizedHost(input.trimmingCharacters(in: .whitespacesAndNewlines))
        guard !host.isEmpty, host.count <= 253,
              host.unicodeScalars.allSatisfy({ CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789-.").contains($0) }),
              host.split(separator: ".", omittingEmptySubsequences: false).allSatisfy({
                  !$0.isEmpty && $0.count <= 63 && !$0.hasPrefix("-") && !$0.hasSuffix("-")
              }) else { throw LinkError.invalidHost }
        return host
    }

    public static func validatePath(_ input: String) throws -> String {
        let path = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard path.isEmpty || (path.hasPrefix("/") && !path.contains("?") && !path.contains("#") &&
              !path.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) })) else { throw LinkError.invalidPath }
        return path
    }
}

public struct RoutingRule: Identifiable, Codable, Equatable {
    public var id: UUID
    public var name: String
    public var host: String
    public var includeSubdomains: Bool
    public var pathPrefix: String
    /// nil means show the picker, including when a matching rule requests it explicitly.
    public var profileID: String?
    public var enabled: Bool

    public init(id: UUID = UUID(), name: String, host: String, includeSubdomains: Bool = false,
                pathPrefix: String = "", profileID: String? = nil, enabled: Bool = true) {
        self.id = id; self.name = name; self.host = host; self.includeSubdomains = includeSubdomains
        self.pathPrefix = pathPrefix; self.profileID = profileID; self.enabled = enabled
    }

    public func matches(_ url: URL) -> Bool {
        guard enabled, let rawHost = url.host else { return false }
        let candidate = WebLink.normalizedHost(rawHost)
        let domain = WebLink.normalizedHost(host)
        guard candidate == domain || (includeSubdomains && candidate.hasSuffix("." + domain)) else { return false }
        guard !pathPrefix.isEmpty && pathPrefix != "/" else { return true }
        let prefix = pathPrefix.hasSuffix("/") ? String(pathPrefix.dropLast()) : pathPrefix
        // Match path segments, never /work-extra for a /work rule.
        return url.path == prefix || url.path.hasPrefix(prefix + "/")
    }
}

public struct Configuration: Codable, Equatable {
    public var version: Int = 1
    public var fallbackProfileID: String?
    public var rules: [RoutingRule]
    public init(fallbackProfileID: String? = nil, rules: [RoutingRule] = []) {
        self.fallbackProfileID = fallbackProfileID; self.rules = rules
    }
    public func validate() throws {
        guard version == 1 else { throw LinkError.invalidRequest }
        for rule in rules {
            _ = try WebLink.validateHost(rule.host)
            _ = try WebLink.validatePath(rule.pathPrefix)
            if let id = rule.profileID, !ChromeProfile.isValidID(id) { throw LinkError.invalidProfile }
        }
        if let id = fallbackProfileID, !ChromeProfile.isValidID(id) { throw LinkError.invalidProfile }
    }

    public mutating func remember(host: String, profileID: String) throws {
        let domain = try WebLink.validateHost(host)
        guard ChromeProfile.isValidID(profileID) else { throw LinkError.invalidProfile }
        rules.removeAll { WebLink.normalizedHost($0.host) == domain && $0.pathPrefix.isEmpty && !$0.includeSubdomains }
        rules.insert(RoutingRule(name: domain, host: domain, profileID: profileID), at: 0)
    }
}

public enum RouteDecision: Equatable {
    case profile(String, ruleID: UUID?)
    case ask(ruleID: UUID?)
}

public enum Router {
    /// Order is explicit: the first enabled matching rule wins.
    public static func decide(_ url: URL, configuration: Configuration, profiles: [ChromeProfile]) -> RouteDecision {
        let rule = configuration.rules.first { $0.matches(url) }
        let desired = rule.map { $0.profileID } ?? configuration.fallbackProfileID
        if let id = desired, profiles.contains(where: { $0.id == id }) {
            return .profile(id, ruleID: rule?.id)
        }
        return .ask(ruleID: rule?.id)
    }
}

public struct OpenRequest {
    public let url: URL
    public let profileID: String?
    public let forcePicker: Bool

    public init(incoming: URL) throws {
        if ["http", "https"].contains(incoming.scheme?.lowercased() ?? "") {
            url = try WebLink.parse(incoming.absoluteString); profileID = nil; forcePicker = false
            return
        }
        guard incoming.scheme?.lowercased() == "linkpilot", incoming.host == "open",
              incoming.user == nil, incoming.password == nil, incoming.port == nil, incoming.fragment == nil,
              incoming.path.isEmpty || incoming.path == "/",
              let parts = URLComponents(url: incoming, resolvingAgainstBaseURL: false) else { throw LinkError.invalidRequest }
        let items = parts.queryItems ?? []
        guard items.allSatisfy({ ["url", "profile", "ask"].contains($0.name) }),
              Set(items.map(\.name)).count == items.count,
              let target = items.first(where: { $0.name == "url" })?.value else { throw LinkError.invalidRequest }
        let profile = items.first(where: { $0.name == "profile" })?.value
        if let profile, !ChromeProfile.isValidID(profile) { throw LinkError.invalidProfile }
        url = try WebLink.parse(target)
        profileID = profile
        forcePicker = items.first(where: { $0.name == "ask" })?.value == "1"
    }
}

public enum ChromeLaunch {
    /// Pass arguments directly to the OS; URL text must never enter a shell.
    public static func arguments(url: URL, profileID: String) throws -> [String] {
        let safeURL = try WebLink.parse(url.absoluteString)
        guard ChromeProfile.isValidID(profileID) else { throw LinkError.invalidProfile }
        return ["--profile-directory=\(profileID)", safeURL.absoluteString]
    }
}
