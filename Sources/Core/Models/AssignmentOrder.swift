import Foundation

package enum AssignmentOrder: String, CaseIterable {
    case earliest = "Due soonest"
    case latest = "Due latest"
    case name = "Name A–Z"
    case newest = "Recently added"
    case status = "Status"
    case type = "Type"

    package func sorted(_ items: [Assignment]) -> [Assignment] {
        items.sorted { a, b in
            switch self {
            case .latest where a.dueDate != b.dueDate: return a.dueDate > b.dueDate
            case .newest where a.createdAt != b.createdAt: return a.createdAt > b.createdAt
            case .status where a.statusLabel != b.statusLabel: return a.statusLabel < b.statusLabel
            case .type where a.type != b.type: return a.type.rawValue < b.type.rawValue
            default: break
            }
            if self != .name && a.dueDate != b.dueDate { return a.dueDate < b.dueDate }
            let comparison = a.name.localizedStandardCompare(b.name)
            return comparison == .orderedSame ? a.id < b.id : comparison == .orderedAscending
        }
    }
}
