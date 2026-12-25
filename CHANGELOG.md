# Changelog – Scooterbrise

Versionsnummer nach SemVer (Fehler = Patch, Funktion = Minor, Bruch = Major).
Einzige Quelle: `MARKETING_VERSION` und `CURRENT_PROJECT_VERSION` in `project.yml`.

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
