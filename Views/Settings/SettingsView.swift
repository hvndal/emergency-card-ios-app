import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Profile.sortIndex) private var profiles: [Profile]
    @AppStorage(WidgetSync.enabledKey) private var widgetsOn = true
    @AppStorage(ReminderScheduler.enabledKey) private var remindersOn = false
    @AppStorage("onboarding.seen") private var seenOnboarding = true
    @State private var reminderDenied = false

    var body: some View {
        Form {
            Section {
                Toggle("Show card in widgets and on Apple Watch", isOn: $widgetsOn)
                    .onChange(of: widgetsOn) { WidgetSync.update(context) }
            } footer: {
                Text("Widgets can be read while your iPhone is locked. Turning this off deletes the shared summary.")
            }
            Section("Widgets") {
                Text("Touch and hold the Home Screen or Lock Screen, choose Edit or Customize, then search for Emergency Card.")
            }
            Section {
                Toggle("Remind me every six months", isOn: $remindersOn)
                    .onChange(of: remindersOn) { _, on in Task { await setReminders(on) } }
            } footer: {
                if reminderDenied {
                    Text("Notifications are off for this app. Turn them on in iOS Settings.")
                } else {
                    Text("A quiet nudge to check your details are still right.")
                }
            }
            Section("Travel") {
                NavigationLink("Set up a travel Focus") { FocusGuideView() }
            }
            Section("Important") {
                Text("Emergency Card is not a medical device and gives no medical advice. Check with a doctor or pharmacist before medical decisions. Emergency numbers, medicine names and translations are drafts: check them.")
                Text("Cards are kept only on this iPhone and left out of backups. A new or restored iPhone starts empty.")
                NavigationLink("Privacy") { PrivacyView() }
                NavigationLink("Licences") { LicencesView() }
                if let support = AppStoreInfo.supportURL { Link("Contact support", destination: support) }
            }
            Section {
                Button("Show the introduction again") { seenOnboarding = false }
                LeaveReviewButton()
            }
        }
        .navigationTitle("Settings")
    }

    private func setReminders(_ on: Bool) async {
        guard on else {
            // Also runs when a refused permission flips the switch back, so keep that explanation.
            ReminderScheduler.cancel(profileIDs: profiles.map(\.id))
            return
        }
        reminderDenied = false
        guard await ReminderScheduler.requestPermission() else {
            reminderDenied = true
            remindersOn = false
            return
        }
        for profile in profiles {
            await ReminderScheduler.schedule(profileID: profile.id, anchor: profile.freshnessAnchor)
        }
    }
}
