import Core
import SwiftUI

struct EducationPicker: View {
    @AppStorage private var level: String
    private let levels = ["Choose level", "Middle school", "High school", "Community college",
                          "Undergraduate", "Graduate", "Trade or technical school", "Independent learner"]

    init(userID: String) {
        _level = AppStorage(wrappedValue: "Choose level", "education." + userID)
    }

    var body: some View {
        Picker("Education level", selection: $level) {
            ForEach(levels, id: \.self) { Text($0).tag($0) }
        }
        .pickerStyle(.menu)
    }
}

struct AcademicHome: View {
    let userID: String
    @EnvironmentObject private var app: AppState
    @Environment(\.scenePhase) private var phase
    @StateObject private var timer = StudySessionManager()
    @State private var classes: [Class] = []
    @State private var assignments: [Assignment] = []
    @State private var selected: Assignment?
    @State private var calendar = false
    @State private var day = Date()
    @State private var college = false
    @State private var loading = false
    @State private var error: String?
    @State private var now = Date()

    private var date: Date { calendar ? day : now }

    private var deadlines: [Assignment] {
        if calendar {
            return assignments.filter { Calendar.current.isDate($0.dueDate, inSameDayAs: day) }
        }
        return assignments.filter(\.needsAction)
    }

    private var meetings: [(course: Class, slot: Class.TimeSlot)] {
        let cal = Calendar.current
        let weekday = DayOfWeek.allCases[(cal.component(.weekday, from: date) + 5) % 7]
        return classes.flatMap { course in
            course.schedule.filter { $0.dayOfWeek == weekday }.map { (course: course, slot: $0) }
        }.sorted {
            cal.dateComponents([.hour, .minute], from: $0.slot.startTime).minutesOfDay <
            cal.dateComponents([.hour, .minute], from: $1.slot.startTime).minutesOfDay
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Picker("View", selection: $calendar) {
                    Text("Today").tag(false)
                    Text("Calendar").tag(true)
                }.pickerStyle(.segmented)
                if calendar {
                    DatePicker("Select day", selection: $day, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                } else {
                    Section(now.formatted(.dateTime.weekday(.wide).month().day())) {
                        DailyFocus(userID: userID, timer: timer)
                    }
                }
                if loading { ProgressView("Updating agenda") }
                if let error {
                    Text(error).foregroundStyle(.secondary)
                    Button("Try again") { Task { await load() } }
                }
                Section("Class schedule") {
                    ForEach(meetings, id: \.slot.id) { meeting in
                        VStack(alignment: .leading) {
                            Text(meeting.course.name).font(.headline)
                            Text("\(meeting.slot.startTime, style: .time) – \(meeting.slot.endTime, style: .time)")
                            if let location = meeting.course.location { Text(location).font(.caption) }
                        }
                    }
                    if meetings.isEmpty && !loading && error == nil {
                        Text(classes.isEmpty ? "Add your first class in Classes." : "No classes scheduled.")
                            .foregroundStyle(.secondary)
                    }
                }
                Section(calendar ? "Due on this day" : "Open assignments · earliest first") {
                    ForEach(deadlines) { work in
                        Button { selected = work } label: { row(work) }.buttonStyle(.plain)
                    }
                    if deadlines.isEmpty && !loading && error == nil {
                        Text(calendar ? "No deadlines." : "No open assignments. Add work from Classes.")
                            .foregroundStyle(.secondary)
                    }
                }
                Section("My education") {
                    EducationPicker(userID: userID)
                    Button("Explore colleges") { college = true }
                }
            }
            .navigationTitle(calendar ? "Calendar" : "Home")
            .refreshable { await load() }
            .task { await load() }
            .onChange(of: phase) { if $0 == .active { Task { await load() } } }
            .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { now = $0 }
            .sheet(item: $selected) { work in
                AssignmentPlanner(work: work, user: userID) { updated in
                    if let index = assignments.firstIndex(where: { $0.id == updated.id }) {
                        assignments[index] = updated
                    }
                }
            }
            .sheet(isPresented: $college) {
                VStack {
                    HStack { Spacer(); Button("Done") { college = false } }.padding()
                    CollegeHomeView()
                }.frame(minWidth: 320, minHeight: 440)
            }
        }
    }

    private func row(_ work: Assignment) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(classes.first { $0.id == work.classId }?.name ?? "").font(.caption).foregroundStyle(.secondary)
            Text(work.name).font(.headline)
            Text(work.statusLabel).font(.subheadline)
            if let steps = work.plan?.steps, !steps.isEmpty {
                ProgressView(value: Double(steps.filter(\.done).count), total: Double(steps.count))
                Text("\(steps.filter(\.done).count) of \(steps.count) steps").font(.caption)
            }
            let late = work.needsAction && work.dueDate < now
            Text("\(late ? "Overdue" : "Due") · \(work.dueDate.formatted(date: .abbreviated, time: .shortened))")
                .font(.caption).foregroundColor(late ? .red : .secondary)
        }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
    }

    @MainActor private func load() async {
        guard !loading, !userID.isEmpty else { return }
        loading = true
        defer { loading = false }
        now = Date()
        do {
            let courses = try await app.classRepository.getClasses(for: userID)
            var work: [Assignment] = []
            for course in courses {
                try Task.checkCancellation()
                work += try await app.assignmentRepository.getAssignments(for: course.id)
            }
            guard !Task.isCancelled, app.currentUser?.id == userID else { return }
            classes = courses
            assignments = work.sorted { $0.dueDate < $1.dueDate }
            error = nil
            let active = Set(work.filter(\.needsAction).map { AssignmentAlerts.prefix(userID) + $0.id })
            await AssignmentAlerts.reconcile(user: userID, active: active)
        } catch {
            if !Task.isCancelled { self.error = "Couldn’t update your agenda. " + error.localizedDescription }
        }
    }
}

private extension DateComponents {
    var minutesOfDay: Int { (hour ?? 0) * 60 + (minute ?? 0) }
}
