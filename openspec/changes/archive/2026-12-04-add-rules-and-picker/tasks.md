# Tasks

## 1. ⌥-Erkennung vorab prüfen (auf dem Mac, mit dem Nutzer)

- [x] 1.1 In `application(_:open:)` vorübergehend `NSEvent.modifierFlags.contains(.option)` loggen, bauen mit `scripts/build-app.sh --open`, dann mit dem Nutzer je fünfmal `⌥`-Klick und normalen Klick aus Outlook, Teams und Terminal (`open`) testen; prüfen: `log stream` zeigt bei jedem `⌥`-Klick `option=true` und sonst `false`, und keine der Apps löst beim `⌥`-Klick eine störende eigene Aktion aus. Scheitert das, vor Gruppe 4 mit dem Nutzer eine andere Taste festlegen und die Spec `profile-picker` anpassen
  - **Ergebnis (2026-11-24):** In Outlook kommt `⌥`-Klick mit `option=true` an, das Panel erscheint. Notizen öffnet bei `⌥`-Klick keinen Link. Statt einer anderen Taste entscheidet der Nutzer: „Letzte Links“ im Menü (Tasks 3.4 und 4.7). Teams noch ungetestet, Teil von 5.1.

## 2. Regeln im Core

- [x] 2.1 `RegistrableDomain.of(host:)` mit eingebauter Liste mehrteiliger Suffixe; prüfen: Unit-Tests für `contoso.sharepoint.com` → `sharepoint.com`, `portal.kunde.co.uk` → `kunde.co.uk`, `kunde.co.uk` → `kunde.co.uk`, IP-Adresse, `localhost` und einteiligen Host → keine Domain
- [x] 2.2 `Rule`, `RuleLevel` und Normalisierung des Musters pro Ebene aus einer URL; prüfen: Unit-Tests für das Beispiel aus der Spec (Query, Fragment, Port, Groß- und Kleinschreibung des Hosts, leerer Pfad → `/`)
- [x] 2.3 `RuleSet` mit Auswahl der genauesten Regel und `upsert`; prüfen: Unit-Tests für die Szenarien „Host schlägt Domain“, „Anderer Host derselben Domain“, Domain-Treffer auf Subdomain, Ersetzen bei gleicher Ebene und gleichem Muster, Erhalt anderer Ebenen
- [x] 2.4 `RuleFile` (Lesen als `.missing`/`.ok`/`.invalid`, atomares Schreiben mit sortierten Schlüsseln, Überspringen einzelner ungültiger Einträge, Schreibverweigerung bei `.invalid`, Anlegen einer leeren Datei); prüfen: Unit-Tests mit temporärem Verzeichnis, inkl. Rundlauf Schreiben → Lesen und unveränderter Datei nach verweigertem Schreiben

## 3. Weiterleitung und Panel-Zustand im Core

- [x] 3.1 `LinkRouter.decide` mit `Route` laut Design (Datei-URL, Profile unlesbar, Brave nie gestartet, `⌥`, Regel mit vorhandenem Profil, Regel auf gelöschtes Profil, keine Regel); prüfen: ein Unit-Test pro Zweig des Ablaufdiagramms in `design.md`
- [x] 3.2 `PickerState` (verfügbare Ebenen, Standard Host bzw. Ebene der bestehenden Regel, `Tab`/`⇧Tab`, nur „Nur einmal“ bei Login-Hosts und Datei-URLs, ohne „Ganze Domain“ ohne Domain, Ziffern `1`–`9` → Profil, Ergebnis `.openOnce`/`.openAndSave`); prüfen: Unit-Tests für die Szenarien „Standard“, „Umschalten“, „Microsoft-Login“, „Mehr als neun Profile“, „Host merken“, „Nur einmal“
- [x] 3.3 `TargetResolver`, `StoredTarget` und `TargetResolverTests` entfernen; prüfen: `swift build` und `swift test` grün, `grep -r TargetResolver Sources Tests` ohne Treffer
- [x] 3.4 `RecentLinks` (höchstens 10, neueste zuerst, Duplikate nach vorn, Profilname oder „aktives Profil“); prüfen: Unit-Tests für Reihenfolge, Duplikat, elf Einträge → zehn

## 4. App: Weiterleitung, Panel, Menü

- [x] 4.1 `AppDelegate.route(_:)` auf `LinkRouter` umstellen (Regeldatei und `Local State` pro Link lesen, `⌥` auswerten), `TargetStore` und `Alerts.profileMissing` entfernen, alte `UserDefaults`-Schlüssel beim Start löschen; prüfen: mit einer von Hand angelegten Host-Regel öffnet `open https://<host>` im Regelprofil, ein anderer Host im zuletzt aktiven Profil (`log stream` zeigt `open in profile` bzw. `open without profile`)
- [x] 4.2 `PickerPanel` (nicht aktivierendes `NSPanel`, Position an der Maus innerhalb des Bildschirms, SwiftUI-Inhalt mit fettem Host, Farbpunkten, Ziffern und Ebenen-Leiste, Hinweiszeile für gelöschtes Profil, Tasten über `keyDown`, Schließen bei `Esc` und `resignKey`, `⌘C` kopiert); prüfen: `⌥`-Klick aus Outlook zeigt das Panel an der Maus, `Tab` wechselt die Ebene, `Esc` schließt es und Outlook nimmt danach Tastatureingaben an. Bekommt das Panel keine Tasten, den Ausweichweg aus `design.md` umsetzen
- [x] 4.3 Panel-Ergebnis ausführen: in Brave öffnen und Regel per `RuleFile` speichern; prüfen: Szenarien „Host merken“, „Regel ersetzen“ und „Nur einmal“ aus `profile-picker` auf dem Mac, Inhalt von `rules.json` danach wie erwartet
- [x] 4.4 `StatusMenu`: Profilliste entfernen, „Regeln bearbeiten …“ (Datei bei Bedarf anlegen, Standard-Programm, sonst TextEdit) und „Regeldatei fehlerhaft“ ergänzen; prüfen: Szenarien aus dem Delta `target-profile-menu` auf dem Mac
- [x] 4.7 „Letzte Links“ im Menü: jeden an Brave übergebenen Link in `RecentLinks` eintragen (nicht bei Abbruch), Untermenü mit gekürztem Host und Pfad, Profil und voller URL im Tooltip, Klick öffnet das Panel wie `⌥`-Klick; prüfen: Szenarien „Letzte Links“ aus `target-profile-menu` und „Nachträglich merken“ aus `profile-picker` auf dem Mac
- [x] 4.5 README anpassen (Bedienung mit Regeln und `⌥`-Klick, Ort und Format von `rules.json`, Abschnitt „Machbarkeitstest“ durch kurze Testanleitung ersetzen); prüfen: alle Befehle und Pfade im README stimmen mit Code und Skripten überein
- [x] 4.6 Projekt-Proposal `proposal.md` anpassen (F5 und F7: Panel per `⌥`, unbekannte Links im aktiven Profil; F12 ohne „Standardprofil statt Panel“; offene Frage zu unbekannten Links als entschieden markieren; Akzeptanzkriterien „unbekannter Link zeigt Panel“ und „`⌥`-Klick“ entsprechend umformulieren); prüfen: kein Widerspruch mehr zu den Specs dieses Changes
  - **Abnahme (2026-12-04):** Die App-Tasks 4.2, 4.3, 4.4 und 4.7 wurden gemeinsam mit dem Nutzer auf dem Mac abgenommen.

## 5. Gesamttest auf dem Mac

- [x] 5.1 Mit dem Nutzer alle Szenarien aus `link-rules`, `profile-picker` und `target-profile-menu` durchgehen, `⌥`-Klick auch in Teams, außer „Regel auf gelöschtes Profil“ (hängt am offenen Fehler 6.4); prüfen: jedes Szenario verhält sich wie beschrieben, gemerkte Links öffnen ohne spürbare Verzögerung
  - **Abnahme (2026-12-04):** Alle in diesem Task enthaltenen Szenarien einschließlich `⌥`-Klick in Teams bestanden. „Regel auf gelöschtes Profil“ bleibt entsprechend der Entscheidung zu 6.4 ausgenommen.

## Workflow follow-up

- `add-brave-profile-launch` vorher archivieren (6.4 ist bewusst ausgeklammert), sonst lehnt `openspec archive` die Deltas zu `brave-launch` und `target-profile-menu` ab.
- Danach diesen Change archivieren.
