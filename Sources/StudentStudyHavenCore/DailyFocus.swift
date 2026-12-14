import Core
import SwiftUI
import WidgetKit

enum GoalSnapshot {
    static func publish(minutes: Int, goal: Int) {
        #if os(iOS)
        let store = UserDefaults(suiteName: "group.com.bholsinger.studentstudyhaven")
        store?.set(Date(), forKey: "day")
        store?.set(minutes, forKey: "minutes")
        store?.set(goal, forKey: "goal")
        WidgetCenter.shared.reloadTimelines(ofKind: "DailyFocus")
        #endif
    }
}

struct DailyFocus: View {
    @ObservedObject private var timer: StudySessionManager
    private let userID: String
    @AppStorage private var goal: Int
    @AppStorage private var minutes: Int
    @AppStorage private var day: Double
    @Environment(\.scenePhase) private var phase

    init(userID: String, timer: StudySessionManager) {
        self.userID = userID
        self.timer = timer
        _goal = AppStorage(wrappedValue: 60, "focusGoal." + userID)
        _minutes = AppStorage(wrappedValue: 0, "focusMinutes." + userID)
        _day = AppStorage(wrappedValue: 0, "focusDay." + userID)
    }

    private func refresh() {
        if !Calendar.current.isDateInToday(Date(timeIntervalSince1970: day)) {
            day = Date().timeIntervalSince1970
            minutes = 0
        }
        GoalSnapshot.publish(minutes: minutes, goal: goal)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Stepper("Daily goal · \(goal) min", value: $goal, in: 5...480, step: 5)
            ProgressView(value: min(1, Double(minutes) / Double(goal))).tint(.indigo)
            Text("\(minutes) min completed today").font(.caption).foregroundStyle(.secondary)
            HStack {
                VStack(alignment: .leading) {
                    Text(timer.currentType.displayName).font(.caption)
                    Text(timer.formattedTimeRemaining).font(.title.monospacedDigit().bold())
                }
                Spacer()
                Button(timer.state == .running ? "Pause" : timer.state == .paused ? "Resume" : "Start") {
                    if timer.state == .running { timer.pause() } else { timer.start() }
                }.buttonStyle(.borderedProminent).tint(.indigo)
                Menu {
                    Button("Reset timer") { timer.reset() }
                    Button("Skip interval") { timer.skip() }
                } label: { Image(systemName: "ellipsis.circle") }
                .accessibilityLabel("Timer options")
            }
        }
        .padding(.vertical, 6)
        .onAppear {
            refresh()
            timer.onFocusCompleted = { [userID] duration, end in
                guard Calendar.current.isDateInToday(end) else { return }
                let store = UserDefaults.standard
                let last = Date(timeIntervalSince1970: store.double(forKey: "focusDay." + userID))
                let total = duration + (Calendar.current.isDateInToday(last)
                    ? store.integer(forKey: "focusMinutes." + userID) : 0)
                store.set(end.timeIntervalSince1970, forKey: "focusDay." + userID)
                store.set(total, forKey: "focusMinutes." + userID)
                let target = store.object(forKey: "focusGoal." + userID) as? Int ?? 60
                GoalSnapshot.publish(minutes: total, goal: target)
            }
        }
        .onChange(of: goal) { _ in refresh() }
        .onChange(of: phase) { if $0 == .active { refresh() } }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in refresh() }
    }
}
