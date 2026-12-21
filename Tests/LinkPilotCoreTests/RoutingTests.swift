import Foundation
import LinkPilotCore

final class RoutingTests {
    let work = ChromeProfile(id: "Profile 1", name: "Trabalho")
    let personal = ChromeProfile(id: "Default", name: "Pessoal")
    func url(_ text: String) throws -> URL { try WebLink.parse(text) }

    func testOnlyHTTPAndHTTPSCanReachBrowser() {
        for text in ["file:///etc/passwd", "javascript:alert(1)", "data:text/html,hello", "ssh://server", "--incognito", "https://", "example.com", "https://example.com\n--incognito"] {
            XCTAssertThrowsError(try WebLink.parse(text), text)
        }
    }

    func testEmbeddedCredentialsRejected() {
        XCTAssertThrowsError(try WebLink.parse("https://user:password@example.com"))
        XCTAssertThrowsError(try WebLink.parse("https://github.com@evil.example"))
    }

    func testExactHostDoesNotMatchLookalikes() throws {
        let rule = RoutingRule(name: "GitHub", host: "github.com", profileID: work.id)
        XCTAssertTrue(rule.matches(try url("https://github.com/a")))
        for text in ["https://github.com.evil.example", "https://notgithub.com", "https://api.github.com", "https://evil.example/github.com"] {
            XCTAssertFalse(rule.matches(try url(text)), text)
        }
    }

    func testSubdomainsHaveLabelBoundaries() throws {
        let rule = RoutingRule(name: "Google", host: "google.com", includeSubdomains: true)
        XCTAssertTrue(rule.matches(try url("https://mail.google.com")))
        XCTAssertTrue(rule.matches(try url("https://google.com")))
        XCTAssertFalse(rule.matches(try url("https://notgoogle.com")))
        XCTAssertFalse(rule.matches(try url("https://google.com.evil.example")))
    }

    func testCaseAndTrailingDotNormalization() throws {
        let rule = RoutingRule(name: "GitHub", host: "github.com")
        XCTAssertTrue(rule.matches(try url("https://GITHUB.COM./repo")))
    }

    func testLocalDevelopmentURLs() throws {
        let rule = RoutingRule(name: "Local", host: "localhost", profileID: work.id)
        XCTAssertTrue(rule.matches(try url("http://localhost:5173/callback?code=secret")))
        XCTAssertFalse(rule.matches(try url("http://localhost.evil.example:5173/")))
        XCTAssertNoThrow(try WebLink.parse("http://127.0.0.1:3000/"))
    }

    func testPathRulesRespectSegments() throws {
        let rule = RoutingRule(name: "Organization", host: "github.com", pathPrefix: "/work/", profileID: work.id)
        XCTAssertTrue(rule.matches(try url("https://github.com/work")))
        XCTAssertTrue(rule.matches(try url("https://github.com/work/repo")))
        XCTAssertFalse(rule.matches(try url("https://github.com/work-extra/repo")))
        XCTAssertFalse(rule.matches(try url("https://github.com/other/work")))
    }

    func testFirstMatchingRuleWinsAndDisabledRuleIsIgnored() throws {
        let disabled = RoutingRule(name: "Disabled", host: "github.com", profileID: personal.id, enabled: false)
        let specific = RoutingRule(name: "Org", host: "github.com", pathPrefix: "/work", profileID: work.id)
        let general = RoutingRule(name: "All", host: "github.com", profileID: personal.id)
        let config = Configuration(rules: [disabled, specific, general])
        XCTAssertEqual(Router.decide(try url("https://github.com/work/repo"), configuration: config, profiles: [work, personal]), .profile(work.id, ruleID: specific.id))
        XCTAssertEqual(Router.decide(try url("https://github.com/other"), configuration: config, profiles: [work, personal]), .profile(personal.id, ruleID: general.id))
    }

    func testExplicitAskDoesNotFallThroughToDefaultProfile() throws {
        let ask = RoutingRule(name: "Shared Gmail", host: "mail.google.com")
        let config = Configuration(fallbackProfileID: work.id, rules: [ask])
        XCTAssertEqual(Router.decide(try url("https://mail.google.com"), configuration: config, profiles: [work]), .ask(ruleID: ask.id))
        XCTAssertEqual(Router.decide(try url("https://example.com"), configuration: config, profiles: [work]), .profile(work.id, ruleID: nil))
    }

    func testDeletedProfileNeverSilentlyOpensAnotherAccount() throws {
        let rule = RoutingRule(name: "Work", host: "github.com", profileID: work.id)
        let config = Configuration(fallbackProfileID: personal.id, rules: [rule])
        XCTAssertEqual(Router.decide(try url("https://github.com"), configuration: config, profiles: [personal]), .ask(ruleID: rule.id))
    }

    func testUnknownAddressAsksByDefault() throws {
        XCTAssertEqual(Router.decide(try url("https://example.com"), configuration: Configuration(), profiles: [work]), .ask(ruleID: nil))
    }

    func testRememberOverridesExistingAskWithoutDuplicateDomainRules() throws {
        let ask = RoutingRule(name: "Ask", host: "github.com")
        let broad = RoutingRule(name: "Broad", host: "com", includeSubdomains: true, profileID: personal.id)
        var config = Configuration(rules: [broad, ask])
        try config.remember(host: "github.com", profileID: work.id)
        XCTAssertEqual(config.rules.count, 2)
        XCTAssertEqual(Router.decide(try url("https://github.com"), configuration: config, profiles: [work, personal]), .profile(work.id, ruleID: config.rules[0].id))
        try config.remember(host: "github.com", profileID: personal.id)
        XCTAssertEqual(config.rules.count, 2)
        XCTAssertEqual(config.rules[0].profileID, personal.id)
    }

    func testProfileNamesCannotBecomePathsOrFlags() {
        for id in ["../Default", "/tmp/profile", "Profile 1/../../x", "--incognito", "Profile 1\n--proxy-server=x", "Profile 1\n", ""] {
            XCTAssertFalse(ChromeProfile.isValidID(id), id)
        }
        XCTAssertTrue(ChromeProfile.isValidID("Profile 12"))
        XCTAssertTrue(ChromeProfile.isValidID("Default"))
    }

    func testChromeArgumentsKeepURLAsOneArgumentAndPreserveCallback() throws {
        let link = try url("https://example.com/callback?code=abc&state=x%26y&next=%24%28touch%20test%29#fragment")
        let arguments = try ChromeLaunch.arguments(url: link, profileID: work.id)
        XCTAssertEqual(arguments, ["--profile-directory=Profile 1", link.absoluteString])
        XCTAssertEqual(arguments.count, 2)
    }

    func testCustomProtocolPreservesNestedURL() throws {
        var components = URLComponents()
        components.scheme = "linkpilot"; components.host = "open"
        let original = "http://localhost:3000/callback?code=abc&state=x%26y#fragment"
        components.queryItems = [URLQueryItem(name: "url", value: original), URLQueryItem(name: "profile", value: work.id)]
        let request = try OpenRequest(incoming: XCTUnwrap(components.url))
        XCTAssertEqual(request.url.absoluteString, original)
        XCTAssertEqual(request.profileID, work.id)
    }

    func testCustomProtocolRejectsAmbiguousOrUnsafeRequests() {
        for text in ["linkpilot://open?url=https://example.com&url=https://evil.example", "linkpilot://open?url=file:///etc/passwd", "linkpilot://open?url=https://example.com&profile=../Default", "linkpilot://other?url=https://example.com", "linkpilot://open?url=https://example.com&command=anything"] {
            XCTAssertThrowsError(try OpenRequest(incoming: URL(string: text)!))
        }
    }

    func testRuleEditorValidationRejectsFullURLsAndWildcards() {
        for host in ["https://github.com", "github.com/path", "*.github.com", "github.com:443", "github..com", "-github.com"] {
            XCTAssertThrowsError(try WebLink.validateHost(host))
        }
        XCTAssertEqual(try WebLink.validateHost(" GITHUB.COM. "), "github.com")
        XCTAssertThrowsError(try WebLink.validatePath("work"))
        XCTAssertThrowsError(try WebLink.validatePath("/callback?code=secret"))
    }

    func testDiscoveryReadsOnlySafeExistingProfiles() throws {
        let data = Data(#"{"profile":{"info_cache":{"Default":{"name":"Pessoal"},"Profile 1":{"name":"Trabalho"},"Profile 2":{"name":"Removido"},"../Other":{"name":"Bad"}}},"unrelated":{"data":"ignored"}}"#.utf8)
        let profiles = try ProfileDiscovery.decode(data, directoryExists: { $0 != "Profile 2" })
        XCTAssertEqual(Set(profiles.map(\.id)), Set(["Default", "Profile 1"]))
    }

    func testConfigurationRoundTripAndPermissions() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = ConfigurationStore(fileURL: directory.appendingPathComponent("config.json"))
        let config = Configuration(rules: [RoutingRule(name: "Work", host: "github.com", profileID: work.id)])
        try store.save(config)
        XCTAssertEqual(try store.load(), config)
        let mode = try FileManager.default.attributesOfItem(atPath: store.fileURL.path)[.posixPermissions] as? NSNumber
        XCTAssertEqual(mode?.intValue, 0o600)
    }

    func testMalformedConfigurationIsNotOverwrittenByLoading() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("config.json")
        let original = Data("broken config".utf8)
        try original.write(to: file)
        XCTAssertThrowsError(try ConfigurationStore(fileURL: file).load())
        XCTAssertEqual(try Data(contentsOf: file), original)
    }
}
