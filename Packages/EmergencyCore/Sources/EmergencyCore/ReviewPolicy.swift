/// When to show Apple's own rating prompt. Only after something worked (an export), never during
/// onboarding or editing, and at most once per app version. iOS applies its own yearly cap on top.
public enum ReviewPolicy {
    public static let requiredExports = 3

    public static func shouldPrompt(successfulExports: Int, currentVersion: String, lastPromptedVersion: String?) -> Bool {
        successfulExports >= requiredExports && currentVersion != lastPromptedVersion
    }
}
