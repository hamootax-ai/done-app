import SwiftUI
import UserNotifications
import AlarmKit

/// Phase 1 settings: permission status + the tests Ahmad runs right after installing.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var notificationStatus: UNAuthorizationStatus = .notDetermined
    @State private var alarmState: AlarmManager.AuthorizationState = .notDetermined
    @State private var message: String?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    permissionRow("Alarms", icon: "alarm", ok: alarmState == .authorized,
                                  asked: alarmState != .notDetermined) {
                        _ = await AlarmService.requestAuthorization()
                    }
                    permissionRow("Notifications", icon: "bell.badge", ok: notificationStatus == .authorized,
                                  asked: notificationStatus != .notDetermined) {
                        _ = await NotificationService.requestAuthorization()
                    }
                } header: {
                    Text("Permissions")
                } footer: {
                    Text("Alarms ring even in Silent mode and Focus. Check-ins are normal notifications: in Silent mode they only vibrate.")
                }

                Section {
                    Button {
                        Task {
                            do {
                                let id = try await AlarmService.scheduleTest(in: 15)
                                Engine.shared.testAlarmIDs.insert(id)
                                message = "Alarm set for 15 seconds from now. Lock your iPhone and turn on Silent mode to try it."
                            } catch {
                                message = "Couldn't set the alarm. Check that Alarms are allowed above."
                            }
                        }
                    } label: {
                        Label("Test alarm (rings in 15 s)", systemImage: "alarm.waves.left.and.right")
                    }
                    Button {
                        Task {
                            #if DEBUG
                            if Demo.isOn { await Engine.shared.demoCheckIn(in: 12); return }
                            #endif
                            await NotificationService.sendTestCheckIn(in: 5)
                            message = "A check-in arrives in 5 seconds. Lock your iPhone, then press and hold it to see the buttons."
                        }
                    } label: {
                        Label("Test check-in (in 5 s)", systemImage: "bell")
                    }
                    Button {
                        Task {
                            await Engine.shared.addReminder(name: "Test reminder", quantity: 0, unit: "", symbol: "checkmark.seal",
                                                            time: Date().addingTimeInterval(120), repeats: false,
                                                            usesAlarm: true, followUpMinutes: 2, maxFollowUps: 3)
                            message = "Full test: an alarm in about 2 minutes, then a check-in every 2 minutes (3 times) until you answer."
                        }
                    } label: {
                        Label("Full test (alarm + check-ins)", systemImage: "checklist")
                    }
                } header: {
                    Text("Test")
                } footer: {
                    if let message { Text(message) }
                }

                Section {
                    LabeledContent("Version", value: version)
                    Label("Everything stays on this iPhone. No account, no internet.", systemImage: "lock")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .task { await reload() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { Task { await reload() } }
            }
        }
    }

    private var version: String {
        let info = Bundle.main.infoDictionary
        return "\(info?["CFBundleShortVersionString"] as? String ?? "?") (\(info?["CFBundleVersion"] as? String ?? "?"))"
    }

    private func reload() async {
        notificationStatus = await NotificationService.status()
        alarmState = AlarmService.state
    }

    private func permissionRow(_ title: String, icon: String, ok: Bool, asked: Bool,
                               request: @escaping () async -> Void) -> some View {
        HStack {
            Label(title, systemImage: icon)
            Spacer()
            if ok {
                Label("Allowed", systemImage: "checkmark.circle.fill")
                    .labelStyle(.titleAndIcon)
                    .foregroundStyle(Theme.sage)
            } else if !asked {
                Button("Allow") { Task { await request(); await reload() } }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.sageDeep)
            } else {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .foregroundStyle(Theme.amber)
            }
        }
        .font(.body)
    }
}
