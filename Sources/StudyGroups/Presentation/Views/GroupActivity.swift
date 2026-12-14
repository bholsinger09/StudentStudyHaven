import Core
import SwiftUI

public struct GroupActivity {
    let groups: StudyGroupRepositoryProtocol
    let messages: GroupMessageRepositoryProtocol
    let sessions: GroupStudySessionRepositoryProtocol
    let senderName: String
    let isDemo: Bool

    public init(groups: StudyGroupRepositoryProtocol, messages: GroupMessageRepositoryProtocol,
                sessions: GroupStudySessionRepositoryProtocol, senderName: String, isDemo: Bool) {
        self.groups = groups
        self.messages = messages
        self.sessions = sessions
        self.senderName = senderName
        self.isDemo = isDemo
    }

    var scope: String {
        isDemo ? "Sample data for this session only." : "Private to your iCloud account. Other members can’t see these yet."
    }
}

struct GroupChatView: View {
    let groupId: String
    let userId: String
    let activity: GroupActivity
    @State private var messages: [GroupMessage] = []
    @State private var draft = ""
    @State private var busy = false
    @State private var failure: String?

    var body: some View {
        VStack {
            Text(activity.scope).font(.caption).foregroundStyle(.secondary)
            List {
                if messages.isEmpty && !busy && failure == nil { Text("No messages yet") }
                ForEach(messages) { message in
                    VStack(alignment: .leading, spacing: 5) {
                        Text(message.senderName).font(.headline)
                        Text(verbatim: message.content)
                        Text(message.timestamp, style: .relative).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .refreshable { await load() }
            if let failure { Text(failure).foregroundStyle(.red) }
            HStack {
                TextField("Type a message", text: $draft, axis: .vertical)
                    .lineLimit(1...5).textFieldStyle(.roundedBorder).disabled(busy)
                Button("Send") { Task { await send() } }
                    .disabled(busy || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }.padding()
        }
        .task(id: groupId) { await load() }
    }

    @MainActor private func load() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            messages = try await activity.messages.getMessages(for: groupId, limit: 100)
            failure = nil
        } catch { if !Task.isCancelled { failure = error.localizedDescription } }
    }

    @MainActor private func send() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            let send = SendGroupMessageUseCase(groupMessageRepository: activity.messages,
                                               studyGroupRepository: activity.groups)
            let saved = try await send.execute(studyGroupId: groupId, senderId: userId,
                                               senderName: activity.senderName, content: draft)
            messages.insert(saved, at: 0)
            draft = ""
            failure = nil
        } catch { failure = error.localizedDescription }
    }
}

struct GroupSessionsView: View {
    let groupId: String
    let userId: String
    let activity: GroupActivity
    @State private var sessions: [GroupStudySession] = []
    @State private var adding = false
    @State private var loading = false
    @State private var failure: String?

    var body: some View {
        VStack {
            Text(activity.scope).font(.caption).foregroundStyle(.secondary)
            List {
                if let failure {
                    Text(failure).foregroundStyle(.red)
                    Button("Retry") { Task { await load() } }.disabled(loading)
                }
                if sessions.isEmpty && !loading && failure == nil { Text("No study sessions yet") }
                ForEach(sessions.sorted { $0.scheduledAt < $1.scheduledAt }) { session in
                    VStack(alignment: .leading, spacing: 5) {
                        Text(session.title).font(.headline)
                        Text("\(session.scheduledAt.formatted()) · \(session.durationMinutes) min")
                        if let place = session.location { Text(place) }
                        if let link = session.meetingLink { Text(verbatim: link).textSelection(.enabled) }
                        Text(session.status.rawValue.capitalized).font(.caption)
                    }
                }
            }
            .refreshable { await load() }
            Button("Schedule Session") { adding = true }
                .buttonStyle(.borderedProminent).disabled(loading).padding()
        }
        .task(id: groupId) { await load() }
        .sheet(isPresented: $adding) {
            ScheduleGroupSession(groupId: groupId, userId: userId, activity: activity) {
                sessions.append($0)
            }
        }
    }

    @MainActor private func load() async {
        guard !loading else { return }
        loading = true
        defer { loading = false }
        do {
            sessions = try await activity.sessions.getStudySessions(for: groupId)
            failure = nil
        } catch { if !Task.isCancelled { failure = error.localizedDescription } }
    }
}

private struct ScheduleGroupSession: View {
    let groupId: String
    let userId: String
    let activity: GroupActivity
    let saved: (GroupStudySession) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var start = Date().addingTimeInterval(3600)
    @State private var minutes = 60
    @State private var virtual = false
    @State private var location = ""
    @State private var link = ""
    @State private var saving = false
    @State private var failure: String?

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                DatePicker("Starts", selection: $start, in: Date()...)
                Stepper("\(minutes) minutes", value: $minutes, in: 15...360, step: 15)
                Toggle("Virtual", isOn: $virtual)
                if virtual { TextField("Meeting link", text: $link) }
                else { TextField("Location (optional)", text: $location) }
                if let failure { Text(failure).foregroundStyle(.red) }
            }
            .disabled(saving)
            .navigationTitle("Schedule Session")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.disabled(saving)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { Task { await save() } }.disabled(saving)
                }
            }
            .interactiveDismissDisabled(saving)
        }
        .frame(minWidth: 310, minHeight: 350)
    }

    @MainActor private func save() async {
        guard !saving else { return }
        saving = true
        defer { saving = false }
        do {
            let schedule = ScheduleStudySessionUseCase(studySessionRepository: activity.sessions,
                                                       studyGroupRepository: activity.groups)
            let session = try await schedule.execute(
                studyGroupId: groupId, title: title, description: nil, scheduledAt: start,
                durationMinutes: minutes, location: virtual || location.isEmpty ? nil : location,
                isVirtual: virtual, meetingLink: virtual ? link.trimmingCharacters(in: .whitespacesAndNewlines) : nil,
                createdBy: userId, maxAttendees: nil)
            saved(session)
            dismiss()
        } catch { failure = error.localizedDescription }
    }
}
