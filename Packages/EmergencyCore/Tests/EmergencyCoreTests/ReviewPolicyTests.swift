import Testing
@testable import EmergencyCore

@Suite struct ReviewPolicyTests {
    @Test func promptsOnlyAfterThreeExportsAndOncePerVersion() {
        #expect(!ReviewPolicy.shouldPrompt(successfulExports: 2, currentVersion: "1.0.0", lastPromptedVersion: nil))
        #expect(ReviewPolicy.shouldPrompt(successfulExports: 3, currentVersion: "1.0.0", lastPromptedVersion: nil))
        #expect(!ReviewPolicy.shouldPrompt(successfulExports: 9, currentVersion: "1.0.0", lastPromptedVersion: "1.0.0"))
        #expect(ReviewPolicy.shouldPrompt(successfulExports: 9, currentVersion: "1.1.0", lastPromptedVersion: "1.0.0"))
    }
}
