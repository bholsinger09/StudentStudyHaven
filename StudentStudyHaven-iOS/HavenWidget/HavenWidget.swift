import SwiftUI
import WidgetKit

struct GoalEntry: TimelineEntry {
    let date: Date
    let minutes: Int
    let goal: Int
}

struct GoalProvider: TimelineProvider {
    func placeholder(in context: Context) -> GoalEntry {
        GoalEntry(date: Date(), minutes: 25, goal: 60)
    }

    func getSnapshot(in context: Context, completion: @escaping (GoalEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : entry())
    }

    func entry() -> GoalEntry {
        let store = UserDefaults(suiteName: "group.com.bholsinger.studentstudyhaven")
        let day = store?.object(forKey: "day") as? Date ?? .distantPast
        let minutes = Calendar.current.isDateInToday(day) ? store?.integer(forKey: "minutes") ?? 0 : 0
        return GoalEntry(date: Date(), minutes: minutes, goal: store?.integer(forKey: "goal") ?? 0)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<GoalEntry>) -> Void) {
        let today = entry()
        let midnight = Calendar.current.dateInterval(of: .day, for: today.date)!.end
        let tomorrow = GoalEntry(date: midnight, minutes: 0, goal: today.goal)
        completion(Timeline(entries: [today, tomorrow], policy: .atEnd))
    }
}

struct GoalView: View {
    let entry: GoalEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Daily focus", systemImage: "timer").font(.headline)
            if entry.goal > 0 {
                Text("\(entry.minutes) min").font(.title.bold())
                ProgressView(value: min(1, Double(entry.minutes) / Double(entry.goal))).tint(.indigo)
                Text("Goal · \(entry.goal) min").font(.caption)
            } else {
                Text("Open Study Haven to get started.")
            }
        }
    }
}

@main
struct HavenWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DailyFocus", provider: GoalProvider()) { entry in
            if #available(iOS 17, *) {
                GoalView(entry: entry).containerBackground(.indigo.opacity(0.1), for: .widget)
            } else {
                GoalView(entry: entry).padding()
            }
        }
        .configurationDisplayName("Daily focus")
        .description("Track completed focus minutes against your daily goal.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
