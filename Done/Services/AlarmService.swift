import Foundation
import SwiftUI
import AlarmKit
import AppIntents

struct DoneAlarmData: AlarmMetadata {
    var occurrenceID: String?
}

/// Real system alarms (AlarmKit, iOS 26+): ring through Silent mode and Focus, app closed or not.
/// One fixed-date alarm per occurrence, id = occurrence id, so cancelling one dose never touches another.
@MainActor
enum AlarmService {
    static var manager: AlarmManager { .shared }

    static var state: AlarmManager.AuthorizationState { manager.authorizationState }

    static func requestAuthorization() async -> Bool {
        (try? await manager.requestAuthorization()) == .authorized
    }

    static func reconcile(_ occurrences: [Occurrence], now: Date, keep: Set<UUID>) async {
        let wanted = occurrences.filter { $0.usesAlarm && $0.state == .upcoming && $0.scheduledAt > now }
        let wantedIDs = Set(wanted.map(\.id))
        let existing = Set(((try? manager.alarms) ?? []).map(\.id))
        for id in existing.subtracting(wantedIDs).subtracting(keep) {
            try? manager.cancel(id: id)
        }
        for o in wanted where !existing.contains(o.id) {
            _ = try? await manager.schedule(id: o.id, configuration: configuration(title: o.title, at: o.scheduledAt,
                                                                                   occurrenceID: o.id.uuidString))
        }
    }

    /// Settings "Test alarm": a real alarm in `seconds`, not linked to any reminder.
    static func scheduleTest(in seconds: TimeInterval) async throws -> UUID {
        let id = UUID()
        _ = try await manager.schedule(id: id, configuration: configuration(title: "Test alarm",
                                                                             at: Date().addingTimeInterval(seconds),
                                                                             occurrenceID: nil))
        return id
    }

    static func configuration(title: String, at date: Date, occurrenceID: String?) -> AlarmManager.AlarmConfiguration<DoneAlarmData> {
        // "Done" on the alarm = explicit completion. Plain Stop only marks it acknowledged.
        let doneButton: AlarmButton? = occurrenceID == nil ? nil
            : AlarmButton(text: "Done", textColor: .white, systemImageName: "checkmark")
        let behavior: AlarmPresentation.Alert.SecondaryButtonBehavior? = occurrenceID == nil ? nil : .custom
        let alert: AlarmPresentation.Alert
        if #available(iOS 26.1, *) {
            alert = AlarmPresentation.Alert(title: LocalizedStringResource(stringLiteral: title),
                                            secondaryButton: doneButton, secondaryButtonBehavior: behavior)
        } else {
            alert = AlarmPresentation.Alert(title: LocalizedStringResource(stringLiteral: title),
                                            stopButton: AlarmButton(text: "Stop", textColor: .white, systemImageName: "stop.fill"),
                                            secondaryButton: doneButton, secondaryButtonBehavior: behavior)
        }
        let attributes = AlarmAttributes<DoneAlarmData>(presentation: AlarmPresentation(alert: alert),
                                                        metadata: DoneAlarmData(occurrenceID: occurrenceID),
                                                        tintColor: Theme.alarmTint)
        var stopIntent: (any LiveActivityIntent)?
        var secondaryIntent: (any LiveActivityIntent)?
        if let occurrenceID {
            stopIntent = AlarmStoppedIntent(occurrenceID: occurrenceID)
            secondaryIntent = CompleteFromAlarmIntent(occurrenceID: occurrenceID)
        }
        return .alarm(schedule: .fixed(date), attributes: attributes,
                      stopIntent: stopIntent, secondaryIntent: secondaryIntent)
    }
}
