import SwiftUI

/// iOS can switch lock screens with a Focus, so the card can appear only while travelling.
struct FocusGuideView: View {
    var body: some View {
        List {
            Section {
                BoilingArt(name: "ArtPhone").frame(maxWidth: .infinity, maxHeight: 160)
            }
            .listRowBackground(Color.clear)
            Section("Once") {
                Label("Save your lock screen picture and set it as a new lock screen.", systemImage: "1.circle")
                Label("Open Settings, then Focus, and add a custom Focus called Travel.", systemImage: "2.circle")
                Label("Under Customize Screens, choose your card's lock screen.", systemImage: "3.circle")
            }
            Section("When you travel") {
                Label("Turn on Travel in Control Center. Your card is on the lock screen until you turn it off.",
                      systemImage: "airplane")
            }
        }
        .navigationTitle("Travel Focus")
        .navigationBarTitleDisplayMode(.inline)
    }
}
