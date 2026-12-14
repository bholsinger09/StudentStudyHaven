import Core
import SwiftUI
import UserNotifications

enum AssignmentAlerts {
    static let center = UNUserNotificationCenter.current()

    static func prefix(_ user: String) -> String { "deadline.\(user)." }

    static func reconcile(user: String, active: Set<String>) async {
        let requests = await center.pendingNotificationRequests()
        let identifiers = requests.map(\.identifier).filter {
            $0.hasPrefix(prefix(user)) && !active.contains($0)
        }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    static func schedule(_ work: Assignment, id: String, date: Date) async throws {
        guard try await center.requestAuthorization(options: [.alert, .sound]) else {
            throw NSError(domain: "Reminders", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Enable notifications in Settings to receive reminders."
            ])
        }
        let content = UNMutableNotificationContent()
        content.title = work.name
        content.body = "Due \(work.dueDate.formatted(date: .abbreviated, time: .shortened))"
        content.sound = .default
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        guard let next = trigger.nextTriggerDate(), next <= work.dueDate else {
            throw NSError(domain: "Reminders", code: 2, userInfo: [
                NSLocalizedDescriptionKey: "Choose a future minute before the deadline."
            ])
        }
        try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}

struct AssignmentPlanner: View {
    let work: Assignment
    let user: String
    let saved: (Assignment) -> Void
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var plan: WorkPlan
    @State private var title = ""
    @State private var reminder: Date
    @State private var enabled = false
    @State private var busy = false
    @State private var message: String?
    @State private var original: Assignment
    @State private var loaded = false

    init(work: Assignment, user: String, saved: @escaping (Assignment) -> Void) {
        self.work = work
        self.user = user
        self.saved = saved
        _plan = State(initialValue: work.plan ?? WorkPlan())
        _original = State(initialValue: work)
        _reminder = State(initialValue: max(Date().addingTimeInterval(120), work.dueDate.addingTimeInterval(-3600)))
    }

    private var identifier: String { AssignmentAlerts.prefix(user) + work.id }

    var body: some View {
        NavigationStack {
            Form {
                Section("Due \(work.dueDate.formatted(date: .abbreviated, time: .shortened))") {
                    if let description = work.description { Text(description) }
                    if work.score == nil {
                        Picker("Status", selection: $plan.status) {
                            ForEach(WorkStatus.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                    } else {
                        Text("Graded")
                    }
                }
                Section("Project steps") {
                    ForEach($plan.steps) { $step in
                        Toggle(step.title, isOn: $step.done)
                        .contextMenu {
                            Button("Delete", role: .destructive) {
                                let id = step.id
                                plan.steps.removeAll { $0.id == id }
                            }
                        }
                    }
                    .onDelete { plan.steps.remove(atOffsets: $0) }
                    HStack {
                        TextField("New step", text: $title).onSubmit(addStep)
                        Button("Add", action: addStep).disabled(trimmed.isEmpty)
                    }
                }
                if work.score == nil && plan.status != .submitted && plan.status != .excused && work.dueDate > Date() {
                    Section("On this device") {
                        Toggle("Remind me", isOn: $enabled)
                        if enabled { DatePicker("Reminder", selection: $reminder) }
                    }
                }
                if let message { Text(message).foregroundStyle(.red) }
            }
            .disabled(busy || !loaded)
            .navigationTitle(work.name)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.disabled(busy) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { Task { await save() } }.disabled(busy || !loaded)
                }
            }
            .interactiveDismissDisabled(busy)
            .task {
                let requests = await AssignmentAlerts.center.pendingNotificationRequests()
                if let request = requests.first(where: { $0.identifier == identifier }),
                   let trigger = request.trigger as? UNCalendarNotificationTrigger,
                   let date = trigger.nextTriggerDate() {
                    enabled = true
                    reminder = date
                }
                loaded = true
            }
        }
        .frame(minWidth: 310, minHeight: 360)
    }

    private var trimmed: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func addStep() {
        guard !trimmed.isEmpty else { return }
        plan.steps.append(ProjectStep(title: trimmed))
        title = ""
    }

    @MainActor private func save() async {
        busy = true
        defer { busy = false }
        addStep()
        do {
            if plan != (original.plan ?? WorkPlan()) {
                var draft = original
                draft.plan = plan
                original = try await app.assignmentRepository.updateAssignment(draft)
                saved(original)
            }
            if enabled && original.needsAction && original.dueDate > Date() {
                try await AssignmentAlerts.schedule(original, id: identifier, date: reminder)
            } else {
                AssignmentAlerts.center.removePendingNotificationRequests(withIdentifiers: [identifier])
            }
            dismiss()
        } catch {
            message = error.localizedDescription
        }
    }
}
