# Design

## Context

Der Stand nach `add-brave-profile-launch`:
- `BrowserSwitchCore` (nur Foundation, unter macOS und Linux getestet) liest Braves Profile
  (`BraveProfileSource`), baut Startargumente (`LaunchArguments`) und löst das eine
  gespeicherte Zielprofil auf (`TargetResolver`, `StoredTarget`).
- `BrowserSwitch` (AppKit): `AppDelegate.route(_:)` wählt pro Link zwischen
  `BraveLauncher.open(_:in:)` und `openWithoutProfile(_:)`. `TargetStore` speichert das
  Zielprofil in `UserDefaults`. `StatusMenu` listet die Profile zur Auswahl, und `Alerts`
  zeigt modale Hinweise.
- `openWithoutProfile` übergibt den Link per `NSWorkspace.open` ohne Profilvorgabe. Im
  Machbarkeitstest öffnete Brave ihn so im zuletzt aktiven Profil. Genau das soll jetzt bei
  unbekannten Links passieren.

Anforderungen: siehe die Specs `link-rules` und `profile-picker` sowie die Deltas zu
`target-profile-menu` und `brave-launch`.

## Goals / Non-Goals

**Goals:**
- Regelauswahl, Domain-Bestimmung, Regeldatei und Panel-Zustand als reine Logik in
  `BrowserSwitchCore`, vollständig per Unit-Test prüfbar.
- Die AppKit-Schicht bleibt dünn: Ereignis erkennen, Panel zeichnen, Brave starten.
- Bei einem Link ohne `⌥` keine spürbare Verzögerung durch die Regelprüfung.

**Non-Goals:**
- Datei-Watcher für `rules.json`. Die Datei wird wie `Local State` vor jedem Link neu gelesen.
- Vollständige Public Suffix List.
- Lösung des Absturzes aus `add-brave-profile-launch` 6.4 (siehe Risiken).

## Decisions

### Weiterleitung als reine Funktion
Neu im Core: `LinkRouter.decide(url:rules:profiles:optionHeld:) -> Route`, mit

```
Route = .openActive                         // ohne Profilvorgabe
      | .open(BraveProfile)                 // Regel passt, Profil vorhanden
      | .picker(PickerContext)              // ⌥ oder Regel auf gelöschtes Profil
      | .profilesUnreadable                 // bestehender Hinweis
```

Ablauf:

```
genaueste Regel suchen (nur http/https)
   │
keine Regel und kein ⌥ ──────────────────> openActive   (Local State wird nicht gelesen)
   │
Profile laden:  nie gestartet / leer ────> openActive
                nicht lesbar ────────────> profilesUnreadable
   │
   ├─ ⌥ gehalten ─────────────> picker(Regel als Vorbelegung, ggf. Hinweis)
   ├─ Regel, Profil vorhanden ─> open(profile)
   └─ Regel, Profil fehlt ─────> picker(Hinweis „gibt es nicht mehr“, Ebene der Regel)
```

Datei-URLs haben nie eine Regel. Mit ⌥ bekommen sie ein Panel, das nur „Nur einmal“ anbietet.

`AppDelegate.route(_:)` liest pro Link `rules.json` (und `Local State` nur bei Bedarf), ruft `decide` auf und
führt die Route aus. `TargetResolver`, `StoredTarget`, `TargetStore` und
`Alerts.profileMissing` entfallen samt `TargetResolverTests`.
*Alternative:* die Logik im `AppDelegate` lassen. Verworfen, weil die Fälle dann nur von
Hand auf dem Mac testbar wären.

### Regelmodell und Auswahl
`Rule { level: .link | .host | .domain, pattern: String, profileDirectory, profileName }`.
- `pattern` wird beim Speichern normalisiert: Host klein geschrieben, ohne Port und ohne
  abschließenden Punkt. Bei `.link` folgt der Pfad ohne Query und Fragment, ein leerer Pfad
  wird `/`. Die Groß- und Kleinschreibung des Pfads bleibt erhalten.
- Treffer: `.link`, wenn Host und Pfad gleich sind. `.host`, wenn der Host gleich ist.
  `.domain`, wenn der Host gleich der Domain ist oder auf `.<domain>` endet.
- Auswahl: erst `.link`, dann `.host`, dann `.domain`. Pro Ebene kann wegen der
  Normalisierung höchstens eine Regel passen. Doppelte Einträge aus Handbearbeitung löst
  die zuerst gelistete auf.
- Speichern ersetzt eine Regel mit gleicher Ebene und gleichem Muster (`RuleSet.upsert`).

### Registrierbare Domain ohne vollständige Public Suffix List
`RegistrableDomain.of(host:)` nimmt die letzten zwei Labels. Endet der Host auf ein
eingebautes mehrteiliges Suffix (z. B. `co.uk`, `org.uk`, `ac.uk`, `gov.uk`, `com.au`,
`co.at`, `or.at`, `co.jp`, `co.nz`, `com.br`, `co.za`), nimmt sie die letzten drei Labels.
Für IP-Adressen, `localhost` und Hosts mit nur einem Label gibt es keine Domain. Das Panel
bietet „Ganze Domain“ dann nicht an.
*Alternative:* Public Suffix List einbetten (rund 250 KB und laufende Pflege). Für die
typischen Ziele (SharePoint, Firmen- und Kundendomains) reicht die kurze Liste. Fehlt ein
Suffix, wird die Regel zu breit; der Nutzer sieht das am Muster im Panel.

### Regeldatei
`~/Library/Application Support/BrowserSwitch/rules.json`:

```json
{
  "version": 1,
  "rules": [
    { "level": "host", "pattern": "contoso.sharepoint.com",
      "profileDirectory": "Profile 1", "profileName": "Arbeit" }
  ]
}
```

- Lesen und Schreiben über `RuleFile` im Core, mit Foundation-`FileManager`. Es ist per
  Unit-Test mit einem temporären Verzeichnis prüfbar.
- Geschrieben wird mit `JSONEncoder` und `[.prettyPrinted, .sortedKeys]` atomar
  (`Data.write(options: .atomic)`), damit Diffs und Backups lesbar bleiben.
- Lesen liefert `.missing` (keine Regeln), `.ok(RuleSet)` oder `.invalid`. Bei `.invalid`
  verweigert `save` das Schreiben, damit Handarbeit des Nutzers nicht überschrieben wird.
- Unbekannte `level`-Werte oder fehlende Felder machen nur die betroffene Regel ungültig.
  Sie wird übersprungen und geloggt; die übrige Datei gilt weiter.
- Neu gelesen wird vor jedem Link und beim Öffnen des Menüs. So wirken Handänderungen sofort.

*Alternative:* `UserDefaults` bzw. Property List. Verworfen, weil das Proposal eine ohne App
lesbare und sicherbare Datei verlangt (F8).

### ⌥ erkennen
In `application(_:open:)` wird `NSEvent.modifierFlags.contains(.option)` geprüft. Das ist
der aktuelle Tastaturzustand, und der Nutzer hält `⌥` beim Klick in der Regel noch, wenn
macOS den Link zustellt. Das braucht keine Bedienungshilfen-Freigabe.
*Alternativen:* ein globaler Event-Monitor für Klicks (braucht die Bedienungshilfen-Freigabe
und sieht den Klick, nicht den Link) oder der Absender im Apple Event (enthält keine Tasten).

### Panel
- `PickerPanel: NSPanel` mit `[.nonactivatingPanel, .borderless]`. `canBecomeKey` wird mit
  `true` überschrieben, `level = .popUpMenu`, und das Panel erscheint auf allen Spaces.
  Als nicht aktivierendes Panel wird es Key-Fenster, ohne BrowserSwitch zu aktivieren. Die
  Quell-App bleibt vorne, und nach dem Schließen ist nichts zurückzuschalten.
- Position: `NSEvent.mouseLocation`, die linke obere Ecke liegt an der Maus und wird in den
  `visibleFrame` des Bildschirms unter der Maus geschoben.
- Inhalt: SwiftUI-View in `NSHostingView` (URL mit fettem Host als `AttributedString`,
  Profilzeilen mit Farbpunkt, Ebenen-Leiste). Tasten verarbeitet `keyDown` im Panel und
  nicht SwiftUI, damit `Tab`, Ziffern und `Esc` nicht vom Fokus-System abgefangen werden.
- Schließen bei `resignKey` (Klick außerhalb) wie `Esc`.
- Der Zustand (`PickerState`) liegt im Core: verfügbare Ebenen (ohne „Ganze Domain“ ohne
  Domain, nur „Nur einmal“ bei Login-Hosts und `file`-URLs), gewählte Ebene,
  `Tab`/`⇧Tab`, die Zuordnung von Ziffern zu Profilen und das Ergebnis
  `.openOnce(profile)` oder `.openAndSave(profile, Rule)`. Login-Hosts stehen als feste
  Liste im Core.
- *Ausweichweg*, falls ein nicht aktivierendes Panel in der Praxis keine Tasten bekommt:
  vor dem Zeigen die vorderste App merken (`NSWorkspace.frontmostApplication`),
  BrowserSwitch aktivieren und bei `Esc` die gemerkte App wieder aktivieren.

### Letzte Links
`RecentLinks` im Core: eine Liste mit fester Länge 10 aus `(url, profileName?)`. `add`
entfernt einen vorhandenen Eintrag mit gleicher URL und setzt den neuen an den Anfang.
`profileName == nil` steht für „aktives Profil“. Der `AppDelegate` trägt jeden Link ein,
den er tatsächlich an Brave gibt (`openActive`, `open`, Panel-Ergebnis), aber keinen
abgebrochenen. Die Liste liegt nur im Speicher: URLs können vertraulich sein und gehören
nicht auf die Platte und nicht ins Log.

Ein Klick auf einen Eintrag ruft dieselbe Weiterleitung wie ein `⌥`-Klick auf
(`route(url, optionHeld: true)`). Das Panel erscheint an der Mausposition, also unter dem
Menü. Im Menü steht pro Eintrag Host und Pfad, gekürzt auf etwa 60 Zeichen, und rechts das
Profil. Die volle URL steht im Tooltip.

*Alternative:* „Nächsten Link nachfragen“ als Schalter im Menü. Verworfen vom Nutzer:
Nachträgliches Zuordnen passt besser, weil man meist erst nach dem Öffnen merkt, dass das
Profil falsch war.

### Menü
Die Profilliste und `selectProfile` entfallen. Neu ist „Regeln bearbeiten …“: Die Datei
wird bei Bedarf leer angelegt und mit `NSWorkspace.open` geöffnet. Hat macOS kein Programm
für `.json`, öffnet sie in TextEdit. Bei `.invalid` steht „Regeldatei fehlerhaft“ deaktiviert
darüber. Der Standardbrowser-Eintrag und „Beenden“ bleiben.

## Risks / Trade-offs

- [Der Nutzer lässt `⌥` los, bevor der Link ankommt (langsame Quell-App)] → Früh im
  Change auf dem Mac mit Outlook, Teams und Terminal prüfen (Task 1.1). Klappt es nicht
  zuverlässig, wird mit dem Nutzer eine andere Taste oder ein anderer Auslöser entschieden,
  bevor das Panel gebaut wird.
- [Quell-Apps reagieren selbst auf `⌥`-Klick] → Bestätigt in Task 1.1: Notizen öffnet bei
  `⌥`-Klick keinen Link. Abgedeckt durch „Letzte Links“, `⌥` bleibt für Apps wie Outlook.
- [Gelöschtes Profil steht noch in `Local State`] → Das ist der zurückgestellte Fehler 6.4:
  Brave entfernt ein gelöschtes Profil verzögert, die App hält es für vorhanden und Brave
  stürzt beim Start mit diesem Profil ab. Er betrifft jetzt Regeln statt des Zielprofils.
  Die Lösung wurde am 2026-12-04 bewusst aus dem Abschluss beider Changes ausgeklammert
  und bleibt ein bekanntes Restrisiko.
- [Kurze Suffix-Liste macht „Ganze Domain“ bei seltenen Endungen zu breit] → Das Panel zeigt
  das Muster vor dem Speichern, und die Regel ist in `rules.json` korrigierbar.
- [Handbearbeitung erzeugt Duplikate oder Tippfehler] → Ungültige Einträge werden
  übersprungen. Bei ungültigem JSON schreibt die App nicht und zeigt den Fehler im Menü.

## Migration Plan

- `add-brave-profile-launch` muss vor diesem Change archiviert werden, sonst lehnt
  `openspec archive` die Deltas zu `brave-launch` und `target-profile-menu` ab.
- Beim ersten Start entfernt die App die alten `UserDefaults`-Schlüssel
  `targetProfileDirectory` und `targetProfileName`. Ein früheres Zielprofil wird nicht in
  eine Regel übernommen, es war ein Testwert.
- Zurück zu einer älteren Version: Sie ignoriert `rules.json`, die Datei bleibt erhalten.

## Open Questions

- Genaue Liste der mehrteiligen Suffixe und der Login-Hosts. Sie wird bei der Umsetzung
  festgelegt und kann jederzeit ergänzt werden, ohne Specs oder Aufbau zu ändern.
