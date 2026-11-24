# BrowserSwitch

macOS-Menüleisten-App, die sich als Standardbrowser einträgt und Links ins passende Brave-Profil leitet (z. B. Privat, Arbeit, Kunde).

Idee, Scope und Anforderungen: [proposal.md](proposal.md). Die Arbeit läuft über
[OpenSpec](https://github.com/Fission-AI/OpenSpec) unter [`openspec/`](openspec/).

**Stand:** Regeln und Auswahl-Panel (Change `add-rules-and-picker`).

## Bauen und installieren

Voraussetzung: macOS 15 oder neuer, Xcode 16 oder neuer (bzw. die passenden Command Line Tools).

```sh
git clone git@github.com:henpak/browser-switch.git
cd browser-switch
scripts/build-app.sh --open   # baut, signiert ad-hoc, installiert nach ~/Applications und startet
```

Danach erscheint oben in der Menüleiste ein Symbol mit Verzweigungspfeilen. Ein Dock-Symbol gibt es nicht.

Weitere Befehle:

```sh
swift test                              # Unit-Tests (Logik, ohne AppKit)
scripts/package-app.sh                  # nur bauen: build/BrowserSwitch.app
scripts/package-app.sh --universal --zip
```

## Als Standardbrowser festlegen

Im Menü von BrowserSwitch **Als Standardbrowser festlegen …** wählen und den Dialog von macOS
bestätigen. Alternativ unter **Systemeinstellungen → Schreibtisch & Dock → Standard-Webbrowser**.

Zurück zu Brave: dort Brave auswählen, danach kann BrowserSwitch beendet und
`~/Applications/BrowserSwitch.app` gelöscht werden.

## Bedienung

- **Gemerkte Links** öffnen ohne Rückfrage im Profil ihrer Regel.
- **Unbekannte Links** öffnen ohne Rückfrage im zuletzt aktiven Brave-Profil, also dem
  Profil, dessen Fenster in Brave zuletzt vorne war.
- **⌥-Klick auf einen Link** (z. B. in Outlook) öffnet das Auswahl-Panel. Nicht jede App
  öffnet Links bei ⌥-Klick; in Notizen etwa passiert dann nichts.
- **Menü → Letzte Links** zeigt die letzten 10 geöffneten Links mit ihrem Profil. Ein Eintrag
  öffnet das Panel für diesen Link, so lässt sich nachträglich eine Regel anlegen. Die Liste
  liegt nur im Speicher und ist nach einem Neustart der App leer.

Im Panel:

| Taste       | Wirkung                                                        |
|-------------|----------------------------------------------------------------|
| `1`–`9`     | Link im Profil öffnen und Regel auf der gewählten Ebene merken |
| `⇥` / `⇧⇥`  | Ebene wechseln: Nur einmal · Dieser Link · Host · Ganze Domain |
| `⌘C`        | URL kopieren                                                   |
| `esc`       | Abbrechen, nichts öffnet                                       |

Passen mehrere Regeln, gewinnt die genaueste: Dieser Link vor Host vor Ganze Domain. Für
Login-Seiten von Microsoft und Google bietet das Panel nur „Nur einmal“ an.

## Regeln

Die Regeln stehen in `~/Library/Application Support/BrowserSwitch/rules.json`, im Menü unter
**Regeln bearbeiten …**. Die Datei wird vor jedem Link neu gelesen, Änderungen wirken sofort.

```json
{
  "rules" : [
    {
      "level" : "host",
      "pattern" : "contoso.sharepoint.com",
      "profileDirectory" : "Profile 1",
      "profileName" : "Arbeit"
    }
  ],
  "version" : 1
}
```

- `level`: `link` (Host und Pfad), `host` oder `domain` (Domain mit allen Subdomains).
- `profileDirectory`: Braves Profilordner, z. B. `Default` oder `Profile 1`. Er bleibt beim
  Umbenennen des Profils gleich. `profileName` dient nur für Hinweise.
- Ist die Datei kein gültiges JSON, ignoriert BrowserSwitch alle Regeln, überschreibt die
  Datei nicht und zeigt im Menü „Regeldatei fehlerhaft“.

Protokoll der App (ohne URLs; in zsh ist `log` ein eingebauter Befehl, daher der volle Pfad):

```sh
/usr/bin/log stream --predicate 'subsystem == "io.github.henpak.browserswitch"' --info
```
