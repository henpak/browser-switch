# Proposal

## Why

Der Machbarkeitstest ist bestanden: BrowserSwitch öffnet Links zuverlässig im gewünschten
Brave-Profil (Tasks 6.1–6.3 von `add-brave-profile-launch`). Bisher gehen aber alle Links in
das eine Profil, das im Menü angehakt ist. Das ist ein Testwerkzeug, kein Alltagswerkzeug.
Jetzt soll die App selbst entscheiden: Gemerkte Links öffnen im richtigen Profil, alles
andere stört nicht.

Der Nutzer will dabei **nicht** bei jedem unbekannten Link gefragt werden. Abweichend vom
Projekt-Proposal (`proposal.md` im Repo, F5) öffnen unbekannte Links deshalb still im
gerade aktiven Brave-Profil. Das Auswahl-Panel erscheint nur auf ausdrücklichen Wunsch per
`⌥`-Klick, und die Wahl dort wird zur Regel.

## What Changes

- **Regeln:** Ein Link wird über Regeln einem Brave-Profil zugeordnet. Es gibt drei
  Merk-Ebenen: Dieser Link, Host und Ganze Domain. Passen mehrere, gewinnt die genaueste.
  Die Regeln liegen lokal in einer lesbaren JSON-Datei und überstehen Neustarts.
- **Unbekannte Links:** Ohne passende Regel öffnet der Link ohne Rückfrage im gerade
  aktiven Brave-Profil. Brave wählt das Profil dabei selbst.
- **Auswahl-Panel per `⌥`-Klick:** Wer beim Klick auf einen Link in einer beliebigen App
  `⌥` hält, bekommt ein Panel an der Mausposition. Es zeigt die URL mit fettem Host und die
  Profile mit Farbe und Ziffer. Die Merk-Ebene wird mit `Tab` umgeschaltet, Standard ist Host.
  Eine Ziffer öffnet den Link im Profil und speichert die Regel, eine bestehende Regel
  derselben Ebene wird ersetzt. `Esc` bricht ab, `⌘C` kopiert die URL.
- **Letzte Links im Menü:** Das Menü zeigt die letzten 10 geöffneten Links mit ihrem Profil
  (nur im Speicher). Ein Klick auf einen Eintrag öffnet das Panel für diesen Link: So lässt
  sich nachträglich eine Regel anlegen oder der Link in einem anderen Profil öffnen. Das
  deckt Apps ab, in denen `⌥`-Klick keinen Link öffnet (z. B. Notizen).
- **Gelöschtes Profil:** Zeigt die passende Regel auf ein Profil, das es in Brave nicht
  mehr gibt, erscheint das Panel mit einem Hinweis, statt Brave mit diesem Profil zu starten.
- **Allgemeine Login-Seiten** (Microsoft, Google): Das Panel bietet dort nur „Nur einmal“ an,
  damit keine Regel alle Logins in ein Profil zwingt.
- **BREAKING:** Die Profilauswahl „Alle Links öffnen in:“ im Menü entfällt samt
  gespeichertem Zielprofil. Das Menü bekommt stattdessen „Regeln bearbeiten …“. Der Eintrag
  öffnet die Regeldatei im Standard-Editor.
- Das Projekt-Proposal `proposal.md` wird an die neue Bedienung angepasst (F5, F7, F12,
  offene Frage und Akzeptanzkriterien).

**Nicht in diesem Change:** Einstellungsfenster (F9), umgeleitete
Links von Sicherheitsdiensten (F10), Regeln nach Quell-App (F11) und eine Brave-Erweiterung
für Rechtsklick in Brave. Einen eigenen Eintrag im Rechtsklick-Menü fremder Apps (Outlook,
Teams) kann eine Mac-App nicht anlegen. Der `⌥`-Klick ersetzt ihn.

## Capabilities

### New Capabilities
- `link-rules`: Regeln mit Merk-Ebenen, Auswahl der genauesten Regel, Weiterleitung mit
  und ohne Regel, Speicherung in einer lesbaren Datei.
- `profile-picker`: Das Auswahl-Panel. Es öffnet per `⌥`-Klick, aus „Letzte Links“ oder
  bei Regeln auf gelöschte Profile und wird per Tastatur bedient.

### Modified Capabilities
- `target-profile-menu`: Die Profilauswahl, das gespeicherte Zielprofil und dessen
  Startwert entfallen. Neu sind „Letzte Links“ und „Regeln bearbeiten …“.
- `brave-launch`: „Kein Öffnen in unbekanntem Profil“ bezieht sich jetzt auf das Profil
  einer Regel. Statt eines Hinweisdialogs erscheint das Panel.

Diese beiden Capabilities stammen aus `add-brave-profile-launch`, der noch nicht archiviert
ist (6.4 offen). Er muss vor diesem Change archiviert werden, damit die Deltas eine
Grundlage haben.

## Impact

- `BrowserSwitchCore`: neue Typen für Regel, Merk-Ebene, Regelauswahl, Domain-Bestimmung
  und Regeldatei (Lesen/Schreiben), alle mit Unit-Tests. `TargetResolver` und `StoredTarget`
  entfallen.
- `BrowserSwitch` (AppKit): neues Panel (`NSPanel`), Weiterleitung in `AppDelegate`
  umgebaut, `TargetStore` entfällt, `StatusMenu` verkleinert, `Alerts.profileMissing`
  entfällt.
- Neue Datei `~/Library/Application Support/BrowserSwitch/rules.json`. Die alten
  `UserDefaults`-Schlüssel des Zielprofils werden nicht mehr gelesen.
- README und `proposal.md` werden angepasst.
