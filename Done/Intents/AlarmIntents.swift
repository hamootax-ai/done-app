import AppIntents

/// Runs when the alarm's Stop is pressed: the alarm was heard, the task is NOT done.
struct AlarmStoppedIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Alarm stopped"
    static let isDiscoverable = false

    @Parameter(title: "Occurrence") var occurrenceID: String

    init() {}
    init(occurrenceID: String) { self.occurrenceID = occurrenceID }

    func perform() async throws -> some IntentResult {
        await Engine.shared.acknowledge(occurrenceID)
        return .result()
    }
}

/// Runs when "Done" is pressed on the alarm itself: explicit completion.
struct CompleteFromAlarmIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Mark done"
    static let isDiscoverable = false

    @Parameter(title: "Occurrence") var occurrenceID: String

    init() {}
    init(occurrenceID: String) { self.occurrenceID = occurrenceID }

    func perform() async throws -> some IntentResult {
        await Engine.shared.handle(action: NotificationService.done, occurrenceID: occurrenceID)
        return .result()
    }
}
