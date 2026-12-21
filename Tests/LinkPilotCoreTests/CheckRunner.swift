import Foundation

// This runner deliberately requires only Foundation, so Command Line Tools are
// enough to run the security and routing checks; full Xcode is not required.
private var failures = 0
private func fail(_ message: String, file: StaticString, line: UInt) {
    failures += 1
    print("FAIL \(file):\(line): \(message)")
}
func XCTAssertTrue(_ value: @autoclosure () throws -> Bool, _ message: String = "", file: StaticString = #filePath, line: UInt = #line) {
    do { if try !value() { fail("Expected true. \(message)", file: file, line: line) } }
    catch { fail("Unexpected error: \(error)", file: file, line: line) }
}
func XCTAssertFalse(_ value: @autoclosure () throws -> Bool, _ message: String = "", file: StaticString = #filePath, line: UInt = #line) {
    do { if try value() { fail("Expected false. \(message)", file: file, line: line) } }
    catch { fail("Unexpected error: \(error)", file: file, line: line) }
}
func XCTAssertEqual<T: Equatable>(_ first: @autoclosure () throws -> T, _ second: @autoclosure () throws -> T, file: StaticString = #filePath, line: UInt = #line) {
    do { if try first() != second() { fail("Values differ.", file: file, line: line) } }
    catch { fail("Unexpected error: \(error)", file: file, line: line) }
}
func XCTAssertThrowsError<T>(_ value: @autoclosure () throws -> T, _ message: String = "", file: StaticString = #filePath, line: UInt = #line) {
    do { _ = try value(); fail("Expected rejection. \(message)", file: file, line: line) } catch {}
}
func XCTAssertNoThrow<T>(_ value: @autoclosure () throws -> T, file: StaticString = #filePath, line: UInt = #line) {
    do { _ = try value() } catch { fail("Unexpected error: \(error)", file: file, line: line) }
}
func XCTUnwrap<T>(_ value: T?) throws -> T {
    guard let value else { throw NSError(domain: "LinkPilotChecks", code: 1) }
    return value
}

@main struct CheckRunner {
    static func main() {
        let tests = RoutingTests()
        let cases: [(String, () throws -> Void)] = [
            ("Only web schemes", tests.testOnlyHTTPAndHTTPSCanReachBrowser),
            ("Credentials rejected", tests.testEmbeddedCredentialsRejected),
            ("Host lookalikes", tests.testExactHostDoesNotMatchLookalikes),
            ("Subdomain boundaries", tests.testSubdomainsHaveLabelBoundaries),
            ("Host normalization", tests.testCaseAndTrailingDotNormalization),
            ("Local development", tests.testLocalDevelopmentURLs),
            ("Path boundaries", tests.testPathRulesRespectSegments),
            ("Rule precedence", tests.testFirstMatchingRuleWinsAndDisabledRuleIsIgnored),
            ("Explicit picker", tests.testExplicitAskDoesNotFallThroughToDefaultProfile),
            ("Missing profile", tests.testDeletedProfileNeverSilentlyOpensAnotherAccount),
            ("Default picker", tests.testUnknownAddressAsksByDefault),
            ("Remembered choice", tests.testRememberOverridesExistingAskWithoutDuplicateDomainRules),
            ("Profile validation", tests.testProfileNamesCannotBecomePathsOrFlags),
            ("Callback integrity", tests.testChromeArgumentsKeepURLAsOneArgumentAndPreserveCallback),
            ("Protocol encoding", tests.testCustomProtocolPreservesNestedURL),
            ("Protocol rejection", tests.testCustomProtocolRejectsAmbiguousOrUnsafeRequests),
            ("Rule validation", tests.testRuleEditorValidationRejectsFullURLsAndWildcards),
            ("Profile discovery", tests.testDiscoveryReadsOnlySafeExistingProfiles),
            ("Private persistence", tests.testConfigurationRoundTripAndPermissions),
            ("Corrupt configuration preserved", tests.testMalformedConfigurationIsNotOverwrittenByLoading)
        ]
        for (name, test) in cases {
            let before = failures
            do { try test() } catch { fail("\(name): \(error)", file: #filePath, line: #line) }
            if failures == before { print("PASS \(name)") }
        }
        print("\(cases.count) scenarios, \(failures) failures")
        if failures > 0 { exit(1) }
    }
}
