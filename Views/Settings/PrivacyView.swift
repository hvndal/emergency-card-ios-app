import SwiftUI

/// The privacy policy, readable inside the app and offline. Keep it in step with Docs/privacy-policy.md.
struct PrivacyView: View {
    var body: some View {
        List {
            Text("Emergency Card does not collect, send or sell any data. There are no accounts, servers, analytics or ads.")
            Text("What you enter is stored only on this iPhone, encrypted by iOS and left out of iCloud and device backups.")
            Text("If widgets are on, a short summary is kept in a shared space so it can show while the phone is locked and on your Apple Watch. Anyone who can see your lock screen can read it. Turn it off in Settings to delete it.")
            Text("Apple Health is only read when you tap the button, and only your blood type.")
            Text("The camera is only used while you scan a label. Pictures are not saved.")
            Text("Pictures, PDFs and NFC tags leave the app only when you save, share or write them.")
            Text("To delete everything, delete the app.")
            if let url = AppStoreInfo.privacyURL { Link("Read it online", destination: url) }
        }
        .navigationTitle("Privacy")
        .navigationBarTitleDisplayMode(.inline)
    }
}
