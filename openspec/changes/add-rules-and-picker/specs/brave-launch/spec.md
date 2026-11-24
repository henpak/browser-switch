# Spec Delta

## MODIFIED Requirements

### Requirement: Kein Öffnen in unbekanntem Profil
Die App SHALL vor jedem Öffnen in einem bestimmten Profil prüfen, ob dieses Profil in Brave
noch existiert. Existiert es nicht, SHALL sie Brave nicht mit diesem Profil starten (Brave
würde sonst still ein neues, leeres Profil anlegen) und stattdessen das Auswahl-Panel mit
einem Hinweis zeigen.

#### Scenario: Zielprofil wurde gelöscht
- **GIVEN** eine Regel zeigt auf „Arbeit“, das Profil wurde in Brave gelöscht
- **WHEN** ein Link ankommt, auf den diese Regel passt
- **THEN** zeigt die App das Panel mit dem Hinweis „Profil ‚Arbeit‘ gibt es nicht mehr“ und der URL
- **AND** Brave legt kein neues Profil an
