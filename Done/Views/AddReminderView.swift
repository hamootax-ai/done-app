import SwiftUI

/// The 15-second creation sheet: what, when, repeat?, follow up?
struct AddReminderView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var quantity: Double?
    @State private var unit = "capsules"
    @State private var symbol = "pills"
    @State private var time = AddReminderView.nextHalfHour()
    @State private var repeats = true
    @State private var usesAlarm = true
    @State private var followUp = true
    @State private var saving = false
    @FocusState private var nameFocused: Bool

    private struct Template: Identifiable {
        let id: String, symbol: String, unit: String
    }
    private let templates = [
        Template(id: "Supplement", symbol: "pills", unit: "capsules"),
        Template(id: "Medication", symbol: "cross.case", unit: "tablets"),
        Template(id: "Water", symbol: "drop", unit: "glasses"),
        Template(id: "Exercise", symbol: "figure.run", unit: "minutes"),
        Template(id: "Habit", symbol: "sparkles", unit: ""),
    ]
    private let units = ["capsules", "tablets", "pills", "scoops", "glasses", "ml", "minutes", ""]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ScrollView(.horizontal) {
                        HStack(spacing: Theme.Space.s) {
                            ForEach(templates) { t in
                                Button {
                                    symbol = t.symbol
                                    unit = t.unit
                                    nameFocused = true
                                } label: {
                                    Label(t.id, systemImage: t.symbol)
                                        .font(.subheadline.weight(.medium))
                                        .padding(.horizontal, Theme.Space.m)
                                        .frame(minHeight: 36)
                                        .background(symbol == t.symbol ? Theme.sageWash : Color(.tertiarySystemFill),
                                                    in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                    .contentMargins(.horizontal, 16, for: .scrollContent)
                    .listRowInsets(EdgeInsets(top: 10, leading: 0, bottom: 10, trailing: 0))

                    HStack(spacing: Theme.Space.m) {
                        Image(systemName: symbol)
                            .foregroundStyle(Theme.sageDeep)
                            .frame(width: 28)
                        TextField("What do you want to remember?", text: $name)
                            .focused($nameFocused)
                            .submitLabel(.done)
                    }
                    HStack {
                        TextField("Amount (optional)", value: $quantity, format: .number)
                            .keyboardType(.decimalPad)
                        Picker("Unit", selection: $unit) {
                            ForEach(units, id: \.self) { Text($0.isEmpty ? "none" : $0).tag($0) }
                        }
                        .labelsHidden()
                    }
                }

                Section {
                    DatePicker("When?", selection: $time, displayedComponents: .hourAndMinute)
                    Toggle("Repeat every day", isOn: $repeats)
                }

                Section {
                    Picker("Alert", selection: $usesAlarm) {
                        Text("Alarm").tag(true)
                        Text("Notification").tag(false)
                    }
                    .pickerStyle(.segmented)
                    Toggle("Check in until it's done", isOn: $followUp)
                } footer: {
                    Text(followUp
                         ? "If you haven't marked it done, Done. asks again every \(Defaults.followUpMinutes) minutes (up to \(Defaults.maxFollowUps) times, never past midnight)."
                         : "Only the first alert. No check-ins.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("New reminder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { save() }
                        .fontWeight(.semibold)
                        .disabled(trimmedName.isEmpty || saving)
                }
            }
            .onAppear { nameFocused = true }
        }
        .presentationDragIndicator(.visible)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func save() {
        saving = true
        Task {
            await Engine.shared.addReminder(name: trimmedName, quantity: quantity ?? 0, unit: unit, symbol: symbol,
                                            time: time, repeats: repeats, usesAlarm: usesAlarm,
                                            followUpMinutes: followUp ? Defaults.followUpMinutes : 0)
            dismiss()
        }
    }

    static func nextHalfHour() -> Date {
        let now = Date()
        let minute = Calendar.current.component(.minute, from: now)
        let add = minute < 30 ? 30 - minute : 60 - minute
        return Calendar.current.date(byAdding: .minute, value: add, to: now) ?? now
    }
}
