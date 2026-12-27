import Foundation

/// Alle Adressen der Website an einer Stelle.
enum Site {
    static let host = "originheartgold.github.io"
    static let base = URL(string: "https://originheartgold.github.io/")!

    static func url(_ path: String) -> URL {
        base.appendingPathComponent(path, isDirectory: true)
    }

    /// Entfernt den Namen der Website aus dem Seitentitel.
    static func shortTitle(_ title: String) -> String {
        title.components(separatedBy: " · ").first ?? title
    }
}

struct SitePage: Identifiable, Hashable {
    let title: String
    let icon: String
    let path: String
    var id: String { path }
    var url: URL { Site.url(path) }

    static let tools = [
        SitePage(title: "Schadensrechner", icon: "function", path: "damage-calc"),
        SitePage(title: "Kalender-Begegnungen", icon: "calendar", path: "calendar"),
        SitePage(title: "Spielstand-Editor", icon: "square.and.pencil", path: "save-editor"),
        SitePage(title: "Patch herunterladen", icon: "arrow.down.circle", path: "patch")
    ]

    static let reference = [
        SitePage(title: "Trainer", icon: "person.2", path: "trainers"),
        SitePage(title: "Items", icon: "bag", path: "items"),
        SitePage(title: "Attacken", icon: "bolt", path: "moves"),
        SitePage(title: "Fähigkeiten", icon: "sparkles", path: "abilities"),
        SitePage(title: "TMs und VMs", icon: "opticaldisc", path: "tms"),
        SitePage(title: "Attacken-Lehrer", icon: "graduationcap", path: "tutors"),
        SitePage(title: "Aprikoko-Bäume", icon: "leaf", path: "apricorn-trees"),
        SitePage(title: "Mechanik und Steuerung", icon: "gamecontroller", path: "mechanics"),
        SitePage(title: "Schwierigkeitsgrad", icon: "slider.horizontal.3", path: "difficulty"),
        SitePage(title: "Kamera-Codes", icon: "camera", path: "camera-codes")
    ]

    static let info = [
        SitePage(title: "FAQ", icon: "questionmark.circle", path: "faq"),
        SitePage(title: "Änderungen", icon: "clock.arrow.circlepath", path: "changelog"),
        SitePage(title: "Über den Guide", icon: "info.circle", path: "about")
    ]
}
