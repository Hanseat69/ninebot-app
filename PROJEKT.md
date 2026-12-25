# Projekt Scooterbrise

## Steckbrief

- **Was:** iOS-App (SwiftUI) für den Segway-Ninebot KickScooter F2 Pro D (Modell 051203D) per Bluetooth.
- **Stufe:** M – speichert Daten lokal auf dem iPhone, kein Server, ein Nutzer.
- **Plattform:** iOS 16+ (Fahrradrouten in der App ab iOS 26). Eine PWA ist nicht möglich: Safari auf dem iPhone kann kein Web Bluetooth (geprüft 2026-10-04, caniuse.com/web-bluetooth).
- **Build:** GitHub Actions (`.github/workflows/build-ipa.yml`, macOS 15 mit Xcode 26) erzeugt eine unsignierte `Scooterbrise.ipa`; Installation per Sideloadly mit der kostenlosen Apple-ID „BWTester“ (läuft nach 7 Tagen ab).
- **Version:** siehe `CHANGELOG.md`; einzige Quelle `project.yml`.

## Nicht anfassen

- **Verschlüsselung** (`NinebotCrypto.swift`, `AES128.swift`): 1:1-Portierung von NbCrypto aus miauth, Byte für Byte gegen die Referenz getestet (2026-09-29). Nur mit erneutem Referenztest ändern.
- **Tempolimit-Regler** endet bei 20 km/h (eKFV-Maximum in Deutschland). Nicht anheben.
- **Daten bleiben auf dem iPhone.** Einzige Internetverbindungen: Apple Karten und – nur wenn eingeschaltet – Open-Meteo mit auf ca. 1 km gerundetem Standort.

## Entscheidungen

| Datum | Entscheidung | Grund |
|---|---|---|
| 2026-09-29 | Protokoll nach ownbee/ninebot-ble und dnandha/miauth | ninebot-ble ist an der F-Serie entwickelt |
| 2026-09-29 | Name „Scooterbrise“, Icon Roller mit Sonne und Wolken | Wahl von Hanseat |
| 2026-09-29 | Wetter über Open-Meteo statt WeatherKit | WeatherKit braucht ein bezahltes Entwicklerkonto |
| 2026-09-29 | Kein Homescreen-Widget | braucht App Group; mit kostenloser Apple-ID beim Sideloading unzuverlässig |
| 2026-09-30 | Wartungsintervalle aus dem Produkt-Handbuch F2 (Abschnitt 3) | Herstellerangaben statt Schätzwerte |
| 2026-10-04 | Keine PWA, kein Zugriff auf Segway-Cloud | kein Web Bluetooth auf iOS; offizielle API nur für Sharing-Flotten |
| 2026-12-25 | Projekt-Standards Stufe M; Paket 1 als 1.1.0 | Fehler sichtbar machen vor dem ersten echten Test |
| 2026-12-25 | Paket 2 als 1.2.0; Dokumente in der Sicherung nur per Schalter | Sicherung im Klartext; PDFs enthalten persönliche Daten |

## Daten

Alle Dateien liegen im App-Container auf dem iPhone (Teil des normalen iPhone-Backups).

| Datei | Inhalt |
|---|---|
| `Documents/Fahrtenbuch/fahrten.json` | alle Fahrten mit GPS-Punkten |
| `Documents/Fahrtenbuch/akku.json` | Akku-Verlauf (ein Eintrag pro Tag) |
| `Documents/Fahrtenbuch/aktuelle-fahrt.json` | Zwischenstand der laufenden Fahrt |
| `Library/Application Support/Dokumente/` | Dokument-PDFs (Dateischutz „complete“) und `dokumente.json` |
| UserDefaults | gemerkter Scooter, Automatik, Wetter, Wartungsstand, Favoriten |
| `Documents/Sicherungen/` | automatische Sicherungen vor jedem Import (in der Dateien-App sichtbar) |

Sicherungsformat: JSON, `format: 1` (`Backup.swift`). Der gemerkte Scooter ist nicht enthalten, weil seine Bluetooth-Kennung je iPhone verschieden ist.

## Abhängigkeiten

- Keine Fremdbibliotheken. Nur Apple-Frameworks (SwiftUI, CoreBluetooth, CoreLocation, MapKit, ActivityKit, WidgetKit, PDFKit, VisionKit, LocalAuthentication, CryptoKit, Charts).
- Build-Werkzeug: XcodeGen (Homebrew, im CI-Lauf installiert).
- Externe Dienste: Open-Meteo (ohne Schlüssel, optional), Apple Karten.

## Grenzwerte

| Wert | Grenze | Quelle |
|---|---|---|
| Akku | 0–100 % | Definition |
| Akkuzustand | 1–100 % | Definition |
| Restreichweite | 0–150 km | Herstellerangabe theoretisch ca. 55 km (Produkt-Handbuch F2 Pro), großzügig gewählt |
| Kilometerstand | 0–100.000 km, nicht fallend, Zuwachs ≤ 1 km + 60 km/h × Zeit | Höchsttempo 20 km/h (D) bzw. 25 km/h (E), Handbuch |
| Tempolimit-Regler | 6–20 km/h | eKFV |
| Fahrt speichern | ab 1 Minute und 100 m | Festlegung 2026-09-29 |

## Bekannte Fehler

- Noch keiner aus dem echten Betrieb: die App ist bisher **nicht an einem echten F2 Pro getestet** (Stand 2026-12-25).

## Offene Fragen

- Klappen Handshake und Kopplung am echten F2 Pro?
- Stimmen die angezeigten Werte (Register aus ninebot-ble) beim F2 Pro?
- Funktioniert das Schreiben von Tempolimit, Rekuperation, Tempomat und Rücklicht? (Referenz liest diese Register nur.)
- Reifendruck: Handbuch nennt 42–48 psi (technische Daten) und 50–55 psi (Wartungsplan) – welcher gilt?
- ~~Liest Xcode die Version korrekt aus `project.yml`?~~ Ja, geprüft an der gebauten App 1.1.0 (2) am 2026-12-25.
- Ein Import mit Dokumenten ist nicht atomar: Bricht er nach den Fahrten ab, sind diese schon ersetzt. Abhilfe heute: die automatische Sicherung einspielen.

## Ideen

- ~~Paket 2 (Version 1.2.0): Fehlerbanner mit „Details kopieren“, globaler Fehler-Handler, JSON-Export/-Import mit Vorschau und automatischer Sicherung vor dem Import.~~ Erledigt in 1.2.0 (2026-12-25).
- Fahrtenbuch als eine Datei pro Fahrt (schneller bei vielen Fahrten).
- Teilen-Kopie von Dokumenten nach dem Teilen löschen.
- TestFlight-Verteilung mit bezahltem Apple-Entwicklerkonto (99 €/Jahr).
- Homescreen-Widget, sobald ein bezahltes Konto vorhanden ist.
