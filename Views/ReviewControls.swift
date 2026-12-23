import SwiftUI
import StoreKit
import EmergencyCore

enum AppStoreInfo {
    /// Numeric Apple ID from App Store Connect. Fill in once the app record exists.
    static let appID: String? = nil

    /// Public privacy policy page (required by App Review). Publish Docs/privacy-policy.md, then set it here.
    static let privacyURL: URL? = nil

    /// A page with real contact details (required by App Review, guideline 1.5).
    static let supportURL: URL? = nil

    static var writeReviewURL: URL? {
        appID.flatMap { URL(string: "https://apps.apple.com/app/id\($0)?action=write-review") }
    }
}

/// "Leave a review" for Settings. A button must open the App Store review page: the in-app rating
/// prompt is rate-limited by iOS and may show nothing when tapped.
struct LeaveReviewButton: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        // Hidden until AppStoreInfo.appID is set, rather than shown as a button that does nothing.
        if let url = AppStoreInfo.writeReviewURL {
            Button { openURL(url) } label: {
                Label("Leave a review", systemImage: "star.bubble")
                    .font(DesignTokens.Typeface.ui(15, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, DesignTokens.Space.x1)
            }
            .buttonStyle(.bordered)
        }
    }
}

/// Asks with the system prompt after a successful export. Bump `successfulExports` when an export succeeds.
struct ReviewPromptModifier: ViewModifier {
    @Environment(\.requestReview) private var requestReview
    @AppStorage("review.lastPromptedVersion") private var lastPromptedVersion = ""
    let successfulExports: Int

    func body(content: Content) -> some View {
        content.onChange(of: successfulExports) { _, count in
            let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
            guard ReviewPolicy.shouldPrompt(successfulExports: count, currentVersion: version,
                                            lastPromptedVersion: lastPromptedVersion) else { return }
            lastPromptedVersion = version
            requestReview()
        }
    }
}

extension View {
    func promptsForReview(successfulExports: Int) -> some View {
        modifier(ReviewPromptModifier(successfulExports: successfulExports))
    }
}
