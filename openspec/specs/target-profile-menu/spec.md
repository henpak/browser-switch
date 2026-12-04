# target-profile-menu Specification

## Purpose

Ein Menü in der Menüleiste legt fest, in welches Brave-Profil alle eingehenden Links gehen.
Es dient in der ersten Phase als Testwerkzeug, solange es noch keine Regeln gibt.

## Requirements

### Requirement: Menüleisten-Symbol ohne Dock-Symbol
Die App SHALL nur als Symbol in der Menüleiste erscheinen, nicht im Dock und nicht im
App-Umschalter (⌘-Tab).

#### Scenario: App gestartet
- **WHEN** der Nutzer BrowserSwitch startet
- **THEN** erscheint ein Symbol in der Menüleiste, aber kein Dock-Symbol

### Requirement: Letzte Links
Das Menü SHALL unter „Letzte Links“ die zuletzt geöffneten Links zeigen, höchstens 10, den
neuesten zuerst, jeweils mit dem Profil, in dem sie geöffnet wurden. Ein mehrfach geöffneter
Link SHALL nur einmal, an seiner neuesten Position, erscheinen. Die Liste SHALL nur im
Speicher liegen und nach einem Neustart der App leer sein.

#### Scenario: Link geöffnet
- **GIVEN** eine Host-Regel `contoso.sharepoint.com` → „Arbeit“
- **WHEN** ein Link auf `contoso.sharepoint.com` geöffnet wurde und der Nutzer danach das Menü öffnet
- **THEN** steht dieser Link oben unter „Letzte Links“ mit dem Profil „Arbeit“

#### Scenario: Ohne Regel geöffnet
- **WHEN** ein unbekannter Link im zuletzt aktiven Profil geöffnet wurde
- **THEN** steht er unter „Letzte Links“ mit dem Vermerk „aktives Profil“

#### Scenario: Mehr als zehn Links
- **GIVEN** es wurden elf verschiedene Links geöffnet
- **WHEN** der Nutzer das Menü öffnet
- **THEN** stehen dort die zehn neuesten, der älteste fehlt

#### Scenario: Abgebrochenes Panel
- **WHEN** der Nutzer das Panel mit `Esc` schließt
- **THEN** erscheint der Link nicht unter „Letzte Links“, weil er nicht geöffnet wurde

#### Scenario: Neustart
- **WHEN** die App beendet und neu gestartet wird
- **THEN** ist „Letzte Links“ leer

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

### Requirement: Beenden
Das Menü SHALL einen Eintrag „BrowserSwitch beenden“ enthalten.

#### Scenario: Beenden
- **WHEN** der Nutzer „BrowserSwitch beenden“ wählt
- **THEN** beendet sich die App, und das Symbol verschwindet aus der Menüleiste
