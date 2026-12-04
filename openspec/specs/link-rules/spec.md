# link-rules Specification

## Purpose

BrowserSwitch merkt sich, welche Links in welches Brave-Profil gehören, und öffnet gemerkte
Links ohne Rückfrage dort. Unbekannte Links stören den Nutzer nicht.

## Requirements

### Requirement: Merk-Ebenen
Eine Regel SHALL genau eine von drei Ebenen haben und einem Profil über seine interne
Kennung zugeordnet sein:
- **Dieser Link:** Host und Pfad, ohne Query, Fragment und Port.
- **Host:** genau dieser Host.
- **Ganze Domain:** die registrierbare Domain mit allen Subdomains.
Hosts SHALL ohne Unterscheidung von Groß- und Kleinschreibung verglichen werden.

#### Scenario: Ebenen an einem Beispiel
- **GIVEN** der Link `https://contoso.sharepoint.com/sites/HR/Doc.aspx?x=1#top`
- **WHEN** daraus eine Regel jeder Ebene gebildet wird
- **THEN** passt „Dieser Link“ auf `contoso.sharepoint.com/sites/HR/Doc.aspx`
- **AND** „Host“ auf alles unter `contoso.sharepoint.com`
- **AND** „Ganze Domain“ auf alles unter `sharepoint.com` und dessen Subdomains

#### Scenario: Mehrteilige Endung
- **GIVEN** der Link `https://portal.kunde.co.uk/login`
- **WHEN** daraus eine Regel der Ebene „Ganze Domain“ gebildet wird
- **THEN** passt sie auf `kunde.co.uk` und dessen Subdomains, nicht auf alle `co.uk`-Hosts

#### Scenario: Groß- und Kleinschreibung
- **GIVEN** eine Host-Regel für `contoso.sharepoint.com`
- **WHEN** der Link `https://Contoso.SharePoint.com/x` ankommt
- **THEN** passt die Regel

### Requirement: Genaueste Regel gewinnt
Passen mehrere Regeln auf einen Link, SHALL die genaueste gelten: Dieser Link vor Host vor
Ganze Domain.

#### Scenario: Host schlägt Domain
- **GIVEN** eine Domain-Regel `sharepoint.com` → „Kunde“ und eine Host-Regel `contoso.sharepoint.com` → „Arbeit“
- **WHEN** ein Link auf `contoso.sharepoint.com` ankommt
- **THEN** öffnet er in „Arbeit“

#### Scenario: Anderer Host derselben Domain
- **GIVEN** nur eine Host-Regel `contoso.sharepoint.com` → „Arbeit“
- **WHEN** ein Link auf `fabrikam.sharepoint.com` ankommt
- **THEN** gilt keine Regel

### Requirement: Gemerkte Links ohne Rückfrage öffnen
Gibt es eine passende Regel und existiert ihr Profil in Brave, SHALL die App den Link ohne
Rückfrage in diesem Profil öffnen.

#### Scenario: Regel vorhanden
- **GIVEN** eine Host-Regel `contoso.sharepoint.com` → „Arbeit“, das Fenster von „Kunde“ ist vorne
- **WHEN** ein Link auf `contoso.sharepoint.com` aus Outlook ankommt
- **THEN** öffnet er ohne Rückfrage in einem Arbeits-Fenster

### Requirement: Unbekannte Links im aktiven Profil öffnen
Passt keine Regel, SHALL die App den Link ohne Rückfrage an Brave geben, ohne ein Profil
vorzugeben, sodass er im zuletzt aktiven Brave-Profil öffnet.

#### Scenario: Keine Regel
- **GIVEN** keine Regel passt, in Brave ist zuletzt das Fenster von „Kunde“ aktiv gewesen
- **WHEN** ein Link ankommt
- **THEN** öffnet er ohne Panel und ohne Rückfrage im Profil „Kunde“

#### Scenario: Lokale Datei
- **WHEN** eine lokale HTML-Datei an die App geht
- **THEN** gelten keine Regeln, und sie öffnet im zuletzt aktiven Profil

### Requirement: Regeln in lesbarer Datei
Die App SHALL Regeln lokal in einer JSON-Datei unter
`~/Library/Application Support/BrowserSwitch/rules.json` speichern. Die Datei SHALL ohne
die App lesbar und kopierbar sein und Neustarts von App und Mac überstehen. Jede Regel SHALL
dort Ebene, Muster, Profilkennung und den Profilnamen zum Zeitpunkt des Speicherns enthalten.

#### Scenario: Neustart
- **GIVEN** eine Host-Regel `contoso.sharepoint.com` → „Arbeit“ wurde gespeichert
- **WHEN** die App beendet und neu gestartet wird
- **THEN** öffnet ein Link auf `contoso.sharepoint.com` weiterhin in „Arbeit“

#### Scenario: Von Hand geändert
- **GIVEN** der Nutzer hat in `rules.json` eine Regel gelöscht und die Datei gespeichert
- **WHEN** danach ein Link ankommt, auf den nur diese Regel gepasst hätte
- **THEN** gilt sie nicht mehr, ohne dass die App neu gestartet werden muss

### Requirement: Unlesbare Regeldatei
Ist `rules.json` vorhanden, aber nicht lesbar oder kein gültiges JSON, SHALL die App sie
nicht überschreiben, Links behandeln, als gäbe es keine Regeln, und das Problem im Menü
anzeigen.

#### Scenario: Kaputtes JSON
- **GIVEN** `rules.json` enthält ungültiges JSON
- **WHEN** ein Link ankommt
- **THEN** öffnet er im zuletzt aktiven Profil
- **AND** das Menü zeigt „Regeldatei fehlerhaft“
- **AND** die Datei bleibt unverändert, auch wenn im Panel eine neue Regel gewählt wird
