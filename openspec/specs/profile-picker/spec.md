# profile-picker Specification

## Purpose

Ein kleines Panel, in dem der Nutzer einen Link gezielt einem Brave-Profil zuordnet und dabei
festlegt, ob und auf welcher Ebene die Wahl als Regel gespeichert wird.

## Requirements

### Requirement: Panel per ⌥-Klick
Hält der Nutzer `⌥`, während ein Link aus einer beliebigen App bei BrowserSwitch ankommt,
SHALL die App den Link nicht sofort öffnen, sondern das Panel zeigen. Das gilt auch, wenn
bereits eine Regel passt.

#### Scenario: Unbekannter Link mit ⌥
- **GIVEN** keine Regel passt
- **WHEN** der Nutzer in Outlook mit gedrückter `⌥`-Taste auf einen Link klickt
- **THEN** erscheint das Panel, und der Link öffnet noch nicht

#### Scenario: Gemerkter Link mit ⌥
- **GIVEN** eine Host-Regel `contoso.sharepoint.com` → „Arbeit“
- **WHEN** der Nutzer mit `⌥` auf einen Link auf `contoso.sharepoint.com` klickt
- **THEN** erscheint das Panel und zeigt, dass die Regel auf „Arbeit“ zeigt

### Requirement: Panel aus „Letzte Links“
Wählt der Nutzer im Menü unter „Letzte Links“ einen Eintrag, SHALL die App das Panel für
diesen Link zeigen, vorbelegt wie beim `⌥`-Klick. Eine Wahl im Panel SHALL den Link erneut
im gewählten Profil öffnen und, außer bei „Nur einmal“, die Regel speichern.

#### Scenario: Nachträglich merken
- **GIVEN** ein Link auf `contoso.sharepoint.com` wurde ohne Regel im aktiven Profil „Kunde“ geöffnet, weil die Quell-App `⌥`-Klick nicht unterstützt
- **WHEN** der Nutzer im Menü unter „Letzte Links“ diesen Eintrag wählt und im Panel mit „Host“ die `2` (Arbeit) drückt
- **THEN** öffnet der Link in „Arbeit“
- **AND** öffnen spätere Links auf `contoso.sharepoint.com` ohne Rückfrage in „Arbeit“

### Requirement: Inhalt des Panels
Das Panel SHALL an der Mausposition erscheinen, ganz auf dem Bildschirm liegen und oben die
vollständige URL mit fett hervorgehobenem Host zeigen. Darunter SHALL es alle Brave-Profile
in Braves Reihenfolge mit Farbpunkt und Name auflisten, die ersten neun mit den Ziffern `1`–`9`.

#### Scenario: Drei Profile
- **GIVEN** Brave hat „Privat“, „Arbeit“ und „Kunde“
- **WHEN** das Panel für `https://contoso.sharepoint.com/sites/HR` erscheint
- **THEN** ist `contoso.sharepoint.com` fett, und die Profile stehen als `1` Privat, `2` Arbeit, `3` Kunde da

#### Scenario: Mehr als neun Profile
- **GIVEN** Brave hat elf Profile
- **WHEN** das Panel erscheint
- **THEN** haben die ersten neun eine Ziffer, die übrigen zwei sind nur per Maus wählbar

### Requirement: Fokus der Quell-App bleibt
Das Panel SHALL Tastatureingaben annehmen, ohne der Quell-App dauerhaft den Fokus zu nehmen:
Nach dem Schließen des Panels SHALL die App wieder vorne sein, die vorher vorne war, sofern
nicht Brave durch das Öffnen des Links nach vorne kommt.

#### Scenario: Abbrechen
- **GIVEN** das Panel wurde per `⌥`-Klick aus Outlook geöffnet
- **WHEN** der Nutzer `Esc` drückt
- **THEN** ist Outlook wieder vorne und nimmt Tastatureingaben an

### Requirement: Merk-Ebene wählen
Das Panel SHALL die Merk-Ebene zeigen und mit `Tab` vorwärts und `⇧Tab` rückwärts durch
Nur einmal · Dieser Link · Host · Ganze Domain schalten. Standard SHALL Host sein, bei einer
bestehenden Regel deren Ebene.

#### Scenario: Standard
- **GIVEN** keine Regel passt
- **WHEN** das Panel erscheint
- **THEN** ist „Host“ gewählt

#### Scenario: Umschalten
- **GIVEN** „Host“ ist gewählt
- **WHEN** der Nutzer zweimal `Tab` drückt
- **THEN** ist „Nur einmal“ gewählt

### Requirement: Allgemeine Login-Seiten
Für Hosts allgemeiner Login-Seiten (mindestens `login.microsoftonline.com`,
`login.live.com`, `accounts.google.com`) SHALL das Panel nur „Nur einmal“ anbieten.

#### Scenario: Microsoft-Login
- **WHEN** das Panel für `https://login.microsoftonline.com/common/oauth2/...` erscheint
- **THEN** ist „Nur einmal“ gewählt, und `Tab` wechselt die Ebene nicht

### Requirement: Profil wählen
Eine Ziffer oder ein Klick auf ein Profil SHALL das Panel schließen, den Link in diesem
Profil öffnen und, außer bei „Nur einmal“, eine Regel der gewählten Ebene speichern. Eine
bestehende Regel mit gleicher Ebene und gleichem Muster SHALL dabei ersetzt werden.

#### Scenario: Host merken
- **GIVEN** keine Regel passt, „Host“ ist gewählt
- **WHEN** der Nutzer im Panel für `contoso.sharepoint.com` die `2` (Arbeit) drückt
- **THEN** öffnet der Link in „Arbeit“
- **AND** öffnen spätere Links auf `contoso.sharepoint.com` ohne Rückfrage in „Arbeit“

#### Scenario: Regel ersetzen
- **GIVEN** eine Host-Regel `contoso.sharepoint.com` → „Kunde“
- **WHEN** der Nutzer per `⌥`-Klick das Panel öffnet und mit „Host“ die `2` (Arbeit) drückt
- **THEN** gibt es für `contoso.sharepoint.com` nur noch die Host-Regel → „Arbeit“, und sie gilt sofort

#### Scenario: Nur einmal
- **GIVEN** „Nur einmal“ ist gewählt
- **WHEN** der Nutzer die `3` (Kunde) drückt
- **THEN** öffnet der Link in „Kunde“, und es wird keine Regel gespeichert oder geändert

### Requirement: Abbrechen und Kopieren
`Esc` und ein Klick außerhalb des Panels SHALL das Panel schließen, ohne den Link zu öffnen
oder Regeln zu ändern. `⌘C` SHALL die vollständige URL in die Zwischenablage legen, ohne
das Panel zu schließen.

#### Scenario: Esc
- **WHEN** der Nutzer im Panel `Esc` drückt
- **THEN** öffnet nichts, und die Regeln bleiben unverändert

#### Scenario: Kopieren
- **WHEN** der Nutzer im Panel `⌘C` drückt
- **THEN** liegt die URL in der Zwischenablage, und das Panel bleibt offen

### Requirement: Regel auf gelöschtes Profil
Zeigt die passende Regel auf ein Profil, das es in Brave nicht mehr gibt, SHALL die App das
Panel mit dem Hinweis „Profil ‚<Name>‘ gibt es nicht mehr“ zeigen, auch ohne `⌥`. Die
gewählte Ebene SHALL die Ebene dieser Regel sein, sodass eine Wahl die Regel ersetzt.

#### Scenario: Profil gelöscht
- **GIVEN** eine Host-Regel `contoso.sharepoint.com` → „Test“, das Profil „Test“ wurde in Brave gelöscht
- **WHEN** ein Link auf `contoso.sharepoint.com` ankommt
- **THEN** erscheint das Panel mit dem Hinweis „Profil ‚Test‘ gibt es nicht mehr“ und „Host“ gewählt
- **AND** Brave wird nicht gestartet und legt kein neues Profil an

### Requirement: Keine Profile lesbar
Kann die App Braves Profile nicht lesen, SHALL das Panel nicht erscheinen. Stattdessen SHALL
die App den bestehenden Hinweis mit „In Brave öffnen (ohne Profilwahl)“ und „Abbrechen“
zeigen. Wurde Brave noch nie gestartet und gibt es deshalb keine Profile, SHALL der Link
ohne Panel und ohne Profilvorgabe an Brave gehen.

#### Scenario: Profildaten unlesbar
- **GIVEN** Braves Profildaten sind nicht lesbar
- **WHEN** der Nutzer mit `⌥` auf einen Link klickt
- **THEN** erscheint der Hinweis „Brave-Profile nicht lesbar“ mit der URL statt des Panels

#### Scenario: Brave noch nie gestartet
- **GIVEN** Brave ist installiert, wurde aber noch nie gestartet
- **WHEN** der Nutzer mit `⌥` auf einen Link klickt
- **THEN** startet Brave mit dem Link, ohne dass das Panel erscheint
