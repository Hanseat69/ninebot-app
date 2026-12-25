# Changelog – Scooterbrise

Versionsnummer nach SemVer (Fehler = Patch, Funktion = Minor, Bruch = Major).
Einzige Quelle: `MARKETING_VERSION` und `CURRENT_PROJECT_VERSION` in `project.yml`.

## 1.2.0 (Build 3) – 2026-12-25

- Neu: Datensicherung (Scooter-Tab → Datensicherung). Export als JSON mit Version und Datum im Dateinamen: Fahrten, Akku-Verlauf, Wartung, Favoriten, Einstellungen; Dokumente nur per Schalter und nach Face ID.
- Neu: Import mit vollständiger Prüfung (Format, Daten, Akku- und Kilometerbereiche, Koordinaten, PDFs) und Vorschau „vorher → nachher“. Unplausible Sicherungen werden mit Begründung abgelehnt, nichts wird still korrigiert.
- Neu: Vor jedem Import automatische Sicherung des aktuellen Stands nach „Dateien → Auf meinem iPhone → Scooterbrise → Sicherungen“ (Ordner dafür in der Dateien-App freigegeben).
- Neu: Jede Fehlermeldung hat „Details kopieren“ (Meldung, Version, Zeitpunkt, iOS-Version, Gerät); auch bei fehlgeschlagener Verbindung.
- Neu: Globaler Fehler-Handler: Eine unbehandelte Ausnahme wird festgehalten und beim nächsten Start oben angezeigt. (Swift-Laufzeitfehler wie ein Absturz durch Programmfehler lassen sich so nicht abfangen.)
- Favoritenliste als gemeinsame Instanz, damit der Import sie ändern kann.

## 1.1.0 (Build 2) – 2026-12-25

- Neu: Versionsnummer sichtbar in Hilfe → Scooterbrise und unten im Scooter-Tab; einzige Quelle in `project.yml`.
- Neu: Plausibilitätsprüfung für Akku (0–100 %), Akkuzustand (1–100 %), Restreichweite (0–150 km) und Kilometerstand (0–100.000 km, nicht fallend, höchstens 60 km/h plus 1 km seit dem letzten Wert derselben Verbindung). Unplausible Werte werden verworfen und als Warnung mit Versionsnummer angezeigt.
- Fehler: Dokument speichern schlug still fehl; jetzt bleibt das Fenster offen und zeigt den Fehler.
- Fehler: Speicherfehler im Fahrtenbuch wurden verschluckt; jetzt rote Meldung im Scooter- und Fahrten-Tab.
- Fehler: Unlesbare Fahrtenbuch- oder Dokumentenliste wurde beim nächsten Speichern mit einer leeren Liste überschrieben; jetzt wird eine kaputte Datei als „…defekt-<Datum>…“ gesichert, und eine vorübergehend nicht lesbare Datei wird nicht überschrieben.
- Fehler: Sperrbildschirm-Anzeige blieb nach einem App-Abbruch mitten in der Fahrt stehen; wird jetzt beim Start beendet.
- Neu: `PROJEKT.md` und `CHANGELOG.md`.

## 1.0.0 (Build 1) – 2026-09-29

- Erste Fassung: Verbindung zum F2 Pro, Live-Werte, Einstellungen, automatisches Fahrtenbuch, Navigation, Wartung nach Herstellerplan, Dokumente mit Face ID, Wetter, Sperrbildschirm-Anzeige, Hilfe mit Handbuch. (Nachträglich als 1.0.0 eingetragen; die App zeigte damals keine Versionsnummer.)
