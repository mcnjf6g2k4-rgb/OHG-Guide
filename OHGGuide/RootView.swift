import SwiftUI

struct RootView: View {
    private enum Tab: Hashable {
        case guide, pokedex, locations, team, more
    }

    @State private var selection = Tab.guide
    @StateObject private var guide = BrowserModel(home: Site.url("guide"))
    @StateObject private var pokedex = BrowserModel(home: Site.url("pokemon"))
    @StateObject private var locations = BrowserModel(home: Site.url("locations"))
    @StateObject private var team = BrowserModel(home: Site.url("team-builder"))

    /// Erneutes Antippen des aktiven Tabs springt zu dessen Startseite.
    private var tabSelection: Binding<Tab> {
        Binding(
            get: { selection },
            set: { newValue in
                if newValue == selection { model(for: newValue)?.goHome() }
                selection = newValue
            }
        )
    }

    var body: some View {
        TabView(selection: tabSelection) {
            browserTab("Guide", icon: "map", model: guide).tag(Tab.guide)
            browserTab("Pokédex", icon: "list.bullet.rectangle", model: pokedex).tag(Tab.pokedex)
            browserTab("Orte", icon: "mappin.and.ellipse", model: locations).tag(Tab.locations)
            browserTab("Team", icon: "person.3", model: team).tag(Tab.team)
            MoreView()
                .tabItem { Label("Mehr", systemImage: "ellipsis.circle") }
                .tag(Tab.more)
        }
    }

    private func browserTab(_ title: String, icon: String, model: BrowserModel) -> some View {
        NavigationStack {
            BrowserView(fallbackTitle: title, model: model)
        }
        .tabItem { Label(title, systemImage: icon) }
    }

    private func model(for tab: Tab) -> BrowserModel? {
        switch tab {
        case .guide: return guide
        case .pokedex: return pokedex
        case .locations: return locations
        case .team: return team
        case .more: return nil
        }
    }
}

struct MoreView: View {
    @EnvironmentObject private var bookmarks: BookmarkStore

    var body: some View {
        NavigationStack {
            List {
                if !bookmarks.items.isEmpty {
                    Section("Lesezeichen") {
                        ForEach(bookmarks.items) { bookmark in
                            NavigationLink(value: bookmark) {
                                Label(bookmark.title, systemImage: "star")
                            }
                        }
                        .onDelete { bookmarks.remove(at: $0) }
                    }
                }
                pages("Werkzeuge", SitePage.tools)
                pages("Nachschlagen", SitePage.reference)
                pages("Info", SitePage.info)
                Section {
                    Link("Website im Browser öffnen", destination: Site.base)
                } footer: {
                    Text("Inoffizielle App. Alle Inhalte werden live von originheartgold.github.io geladen und gehören deren Autoren.")
                }
            }
            .navigationTitle("Mehr")
            .navigationDestination(for: SitePage.self) { page in
                PageScreen(title: page.title, url: page.url)
            }
            .navigationDestination(for: Bookmark.self) { bookmark in
                PageScreen(title: bookmark.title, url: bookmark.url)
            }
        }
    }

    private func pages(_ title: String, _ items: [SitePage]) -> some View {
        Section(title) {
            ForEach(items) { page in
                NavigationLink(value: page) {
                    Label(page.title, systemImage: page.icon)
                }
            }
        }
    }
}
