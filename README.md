# OHG Guide für iPhone und iPad

Inoffizielle App für https://originheartgold.github.io/. Sie lädt die Seiten live und enthält selbst keine Inhalte der Website. Ab iOS 16, zum Bauen braucht es Xcode 16 oder neuer.

## Mit einem Mac

1. `OHGGuide.xcodeproj` in Xcode öffnen.
2. Beim Target **OHGGuide** unter **Signing & Capabilities** dein Team (deine Apple-ID) wählen. Falls die Bundle-ID vergeben ist, eine eigene eintragen.
3. iPhone anschließen, als Ziel wählen und auf **Run** drücken.
4. Am iPhone den Entwicklermodus einschalten und dem Entwickler vertrauen, wenn iOS danach fragt.

## Ohne Mac

1. Den Inhalt dieses Ordners samt `.github` in ein GitHub-Repository laden.
2. Unter **Actions** den Lauf **App bauen** abwarten und `OHGGuide` herunterladen. Darin liegt `OHGGuide.ipa`.
3. Die IPA am PC mit Sideloadly oder AltStore und deiner Apple-ID signieren und installieren.

Mit einer kostenlosen Apple-ID läuft die App 7 Tage und muss dann neu signiert werden.

## Anpassen

- Seiten und Menü: `OHGGuide/Site.swift`
- Tabs: `OHGGuide/RootView.swift`
