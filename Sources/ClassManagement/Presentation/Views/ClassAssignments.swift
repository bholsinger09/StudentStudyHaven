import Core
import GradeTracking
import SwiftUI

struct ClassAssignments: View {
    let classItem: Class
    let classes: ClassRepositoryProtocol
    let work: AssignmentRepositoryProtocol
    @AppStorage("classAssignmentOrder") private var order = AssignmentOrder.earliest
    @State private var items: [Assignment] = []
    @State private var adding = false
    @State private var editing: Assignment?
    @State private var loading = true
    @State private var failure: String?
    @State private var revision = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Assignments").font(.headline)
                Spacer()
                Menu {
                    Picker("Sort by", selection: $order) {
                        ForEach(AssignmentOrder.allCases, id: \.self) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }
                } label: {
                    Label("Sort", systemImage: "arrow.up.arrow.down")
                }
                .accessibilityValue(order.rawValue)
            }
            Button { adding = true } label: {
                Label("Add Assignment", systemImage: "plus.circle.fill")
                    .frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            if loading { ProgressView() }
            if let failure {
                Text(failure).font(.callout).foregroundStyle(.secondary)
                Button("Retry") { Task { await load() } }
            } else if !loading && items.isEmpty {
                Text("No assignments yet").foregroundStyle(.secondary)
            }
            if !items.isEmpty {
                Text("Sorted by · " + order.rawValue).font(.caption).foregroundStyle(.secondary)
            }
            ForEach(order.sorted(items)) { item in
                Divider()
                Button { editing = item } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.name).font(.headline)
                        Text("Due \(item.dueDate.formatted(date: .abbreviated, time: .shortened))")
                        Text("\(item.type.rawValue) · \(item.statusLabel)").foregroundStyle(.secondary)
                    }
                    .font(.subheadline)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .task(id: classItem.id) { await load() }
        .sheet(isPresented: $adding) {
            AddAssignmentView(classRepository: classes, userId: classItem.userId,
                              assignmentRepository: work, fixedClass: classItem) { saved in
                if !items.contains(where: { $0.id == saved.id }) { items.append(saved) }
                Task { await load() }
            }
        }
        .sheet(item: $editing, onDismiss: { Task { await load() } }) { item in
            NavigationStack {
                EditAssignmentView(assignment: item, classRepository: classes,
                                   userId: classItem.userId, assignmentRepository: work)
            }
        }
    }

    @MainActor private func load() async {
        revision += 1
        let request = revision
        loading = true
        failure = nil
        defer { if revision == request { loading = false } }
        do {
            let result = try await work.getAssignments(for: classItem.id)
            if request == revision { items = result }
        } catch {
            if request == revision && !Task.isCancelled { failure = error.localizedDescription }
        }
    }
}
