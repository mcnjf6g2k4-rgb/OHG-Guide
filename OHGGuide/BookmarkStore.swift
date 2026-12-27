import Foundation

struct Bookmark: Codable, Identifiable, Hashable {
    let title: String
    let url: URL
    var id: URL { url }
}

@MainActor
final class BookmarkStore: ObservableObject {
    @Published private(set) var items: [Bookmark] = []
    private let key = "bookmarks"

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode([Bookmark].self, from: data) {
            items = saved
        }
    }

    func contains(_ url: URL?) -> Bool {
        items.contains { $0.url == url }
    }

    func toggle(title: String, url: URL) {
        if contains(url) {
            items.removeAll { $0.url == url }
        } else {
            items.append(Bookmark(title: title, url: url))
        }
        save()
    }

    func remove(at offsets: IndexSet) {
        for index in offsets.sorted(by: >) {
            items.remove(at: index)
        }
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
