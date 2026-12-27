import SwiftUI

@main
struct OHGGuideApp: App {
    @StateObject private var bookmarks = BookmarkStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(bookmarks)
        }
    }
}
