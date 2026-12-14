import Foundation

/// Bridge the gap between a confirmed write and its appearance in a list query.
/// Expire entries so another device's changes eventually take precedence.
package actor RecentWrites<Item: Identifiable> where Item.ID == String {
    private var changes: [String: (item: Item?, expiry: Date)] = [:]

    package init() {}

    package func saved(_ item: Item, now: Date = Date()) {
        changes[item.id] = (item, now.addingTimeInterval(90))
    }

    package func deleted(_ id: String, now: Date = Date()) {
        changes[id] = (nil, now.addingTimeInterval(90))
    }

    package func merging(_ remote: [Item], now: Date = Date(), matching: (Item) -> Bool) -> [Item] {
        changes = changes.filter { $0.value.expiry > now }
        var result = remote.filter { item in
            guard let change = changes[item.id] else { return true }
            return change.item != nil
        }
        let ids = Set(remote.map(\.id))
        for change in changes.values {
            if let item = change.item, !ids.contains(item.id), matching(item) {
                result.append(item)
            }
        }
        return result
    }
}
