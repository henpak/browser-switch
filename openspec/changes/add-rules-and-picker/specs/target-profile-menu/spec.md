# Spec Delta

## ADDED Requirements

### Requirement: Regeln bearbeiten
Das Menü SHALL einen Eintrag „Regeln bearbeiten …“ enthalten, der `rules.json` im
Standard-Programm für JSON-Dateien öffnet und die Datei vorher anlegt, falls sie fehlt. Ist
die Regeldatei fehlerhaft, SHALL das Menü zusätzlich „Regeldatei fehlerhaft“ anzeigen.

#### Scenario: Datei öffnen
- **WHEN** der Nutzer im Menü „Regeln bearbeiten …“ wählt
- **THEN** öffnet `rules.json` im Standard-Programm für JSON-Dateien

#### Scenario: Noch keine Regeln
- **GIVEN** es wurde noch nie eine Regel gespeichert
- **WHEN** der Nutzer „Regeln bearbeiten …“ wählt
- **THEN** wird eine gültige, leere Regeldatei angelegt und geöffnet

#### Scenario: Fehlerhafte Datei
- **GIVEN** `rules.json` enthält ungültiges JSON
- **WHEN** der Nutzer das Menü öffnet
- **THEN** zeigt es „Regeldatei fehlerhaft“ über „Regeln bearbeiten …“

## REMOVED Requirements

### Requirement: Profile im Menü wählen
**Reason**: Die Profilauswahl war ein Testwerkzeug für den Machbarkeitstest. Links werden jetzt über Regeln zugeordnet, unbekannte Links öffnen im aktiven Profil.
**Migration**: Gezielte Zuordnung per `⌥`-Klick und Panel (`profile-picker`).

### Requirement: Wahl bleibt erhalten
**Reason**: Es gibt kein gespeichertes Zielprofil mehr.
**Migration**: Dauerhafte Zuordnungen sind Regeln in `rules.json` (`link-rules`).

### Requirement: Startwert ohne gespeicherte Wahl
**Reason**: Ohne Zielprofil gibt es keinen Startwert. Unbekannte Links öffnen im zuletzt aktiven Brave-Profil.
**Migration**: Keine nötig.

### Requirement: Gelöschtes Zielprofil sichtbar machen
**Reason**: Es gibt kein Zielprofil mehr, das gelöscht werden könnte.
**Migration**: Regeln auf gelöschte Profile führen zum Panel mit Hinweis (`profile-picker`).
