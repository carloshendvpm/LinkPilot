import Foundation

public struct ConfigurationStore {
    public let fileURL: URL
    public init(fileURL: URL) { self.fileURL = fileURL }

    public func load() throws -> Configuration {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return Configuration() }
        let configuration = try JSONDecoder().decode(Configuration.self, from: Data(contentsOf: fileURL))
        try configuration.validate()
        return configuration
    }

    public func save(_ configuration: Configuration) throws {
        try configuration.validate()
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(configuration).write(to: fileURL, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: fileURL.path)
    }
}

public enum ProfileDiscovery {
    public static func discover(userData: URL) throws -> [ChromeProfile] {
        let data = try Data(contentsOf: userData.appendingPathComponent("Local State"))
        return try decode(data, directoryExists: { id in
            var directory: ObjCBool = false
            return FileManager.default.fileExists(atPath: userData.appendingPathComponent(id).path, isDirectory: &directory) && directory.boolValue
        })
    }

    public static func decode(_ data: Data, directoryExists: (String) -> Bool) throws -> [ChromeProfile] {
        // Decode only profile names/IDs. Cookies, passwords and browsing history are never read.
        struct State: Decodable {
            struct Profile: Decodable {
                struct Info: Decodable { let name: String? }
                let info_cache: [String: Info]
            }
            let profile: Profile
        }
        let state = try JSONDecoder().decode(State.self, from: data)
        return state.profile.info_cache.compactMap { id, info in
            guard ChromeProfile.isValidID(id), directoryExists(id) else { return nil }
            let name = info.name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return ChromeProfile(id: id, name: name.isEmpty ? id : name)
        }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
