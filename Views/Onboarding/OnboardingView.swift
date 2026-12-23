import SwiftUI

/// Three short pages, skippable, shown once; replayable from Settings. No rating or permission prompt here.
struct OnboardingView: View {
    /// `true` from the last page's button, `false` from Skip.
    var onDone: @MainActor (Bool) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var page = 0

    private struct Page {
        let art: String
        let title: LocalizedStringKey
        let body: LocalizedStringKey
    }
    private let pages = [
        Page(art: "ArtCard", title: "Your card, when you can't talk",
             body: "Allergies, blood type and who to call, readable on your locked phone."),
        Page(art: "ArtPhone", title: "It becomes your lock screen",
             body: "Fill in what matters, pick a look, save the picture and set it as your wallpaper."),
        Page(art: "ArtShield", title: "It stays on your phone",
             body: "No account, no server, no tracking. This app is not medical advice: check with a doctor or pharmacist before any medical decision."),
    ]

    var body: some View {
        ZStack {
            AppBackground()
            VStack(spacing: DesignTokens.Space.x3) {
                HStack {
                    Spacer()
                    Button { onDone(false) } label: {
                        Text("Skip").font(DesignTokens.Typeface.ui(15, weight: .semibold))
                            .frame(minWidth: 44, minHeight: 44)
                    }
                }
                TabView(selection: $page) {
                    ForEach(pages.indices, id: \.self) { i in
                        // Scrolls when large text needs more room than the page has.
                        ScrollView {
                            VStack(spacing: DesignTokens.Space.x3) {
                                BoilingArt(name: pages[i].art).frame(maxHeight: typeSize.isAccessibilitySize ? 160 : 300)
                                Text(pages[i].title)
                                    .font(DesignTokens.Typeface.display(32))
                                    .multilineTextAlignment(.center)
                                Text(pages[i].body)
                                    .font(DesignTokens.Typeface.ui(17))
                                    .multilineTextAlignment(.center)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.bottom, 48)      // clear of the page dots
                        }
                        .scrollBounceBehavior(.basedOnSize)
                        .tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .indexViewStyle(.page(backgroundDisplayMode: .always))   // dots visible on white

                Button {
                    if page == pages.count - 1 { onDone(true) } else { withAnimation(DesignTokens.Motion.reveal) { page += 1 } }
                } label: {
                    Text(page == pages.count - 1 ? LocalizedStringKey("Make my card") : LocalizedStringKey("Next"))
                }
                .buttonStyle(SquishButtonStyle())
                .accessibilityIdentifier("onboarding-next")
            }
            .padding(DesignTokens.Grid.margin)
        }
        .sensoryFeedback(.selection, trigger: page)
    }
}
