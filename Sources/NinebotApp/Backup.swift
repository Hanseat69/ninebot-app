//
//  Backup.swift
//  Datensicherung als JSON-Datei: Export, Import mit Prüfung und Vorschau,
//  automatische Sicherung des aktuellen Stands vor jedem Import.
//  Dokumente (PDFs) nur auf ausdrücklichen Wunsch, da sie persönliche Daten enthalten.
//

import Foundation
import SwiftUI
import PDFKit
import UniformTypeIdentifiers

struct DocumentBackup: Codable {
    var document: ScooterDocument
    var pdf: Data
}

struct BackupSettings: Codable {
    var autoConnect: Bool
    var weatherEnabled: Bool
}

struct BackupData: Codable {
    static let currentFormat = 1

    var format: Int
    var appVersion: String
    var created: Date
    var trips: [Trip]
    var batterySnapshots: [BatterySnapshot]
    var maintenance: [MaintenanceItem]
    var favorites: [FavoritePlace]
    var settings: BackupSettings
    /// nil = Sicherung ohne Dokumente; beim Import bleiben die vorhandenen erhalten.
    var documents: [DocumentBackup]?
}

enum BackupService {

    private static var encoder: JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }

    private static var decoder: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }

    /// Der aktuelle Stand aller Daten.
    static func collect(model: ScooterModel, documents: DocumentStore, includeDocuments: Bool) throws -> BackupData {
        var documentEntries: [DocumentBackup]? = nil
        if includeDocuments {
            documentEntries = try documents.backupEntries()
        }
        return BackupData(format: BackupData.currentFormat,
                   appVersion: AppInfo.version,
                   created: Date(),
                   trips: model.store.trips,
                   batterySnapshots: model.store.snapshots,
                   maintenance: model.maintenance.items,
                   favorites: FavoritePlaces.shared.places,
                   settings: BackupSettings(autoConnect: model.autoConnect, weatherEnabled: model.weatherEnabled),
                   documents: documentEntries)
    }

    /// Dateiname mit Version und Datum, z. B. „Scooterbrise-Sicherung-1.2.0-2026-12-26-0930.json“.
    static func fileName(for backup: BackupData, prefix: String = "Scooterbrise-Sicherung") -> String {
        let stamp = DateFormatter.fileName.string(from: backup.created)
        let docs = backup.documents == nil ? "" : "-mit-Dokumenten"
        return "\(prefix)-\(backup.appVersion)-\(stamp)\(docs).json"
    }

    static func write(_ backup: BackupData, to folder: URL, prefix: String = "Scooterbrise-Sicherung") throws -> URL {
        let url = folder.appendingPathComponent(fileName(for: backup, prefix: prefix))
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let data = try encoder.encode(backup)
            try data.write(to: url, options: [.atomic, .completeFileProtection])
            return url
        } catch {
            throw AppError(message: "Die Sicherung konnte nicht geschrieben werden: \(error.localizedDescription)")
        }
    }

    static func read(_ url: URL) throws -> BackupData {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            throw AppError(message: "Die Datei konnte nicht geöffnet werden: \(error.localizedDescription)")
        }
        do {
            return try decoder.decode(BackupData.self, from: data)
        } catch {
            throw AppError(message: "Das ist keine gültige Scooterbrise-Sicherung (\(error.localizedDescription)).")
        }
    }

    /// Ordner in der Dateien-App („Auf meinem iPhone → Scooterbrise → Sicherungen“).
    static var autoBackupFolder: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Sicherungen", isDirectory: true)
    }

    // MARK: - Plausibilität

    /// Prüft eine Sicherung vollständig. Leere Liste = in Ordnung.
    /// Nichts wird still korrigiert: bei einem Fund wird der ganze Import abgelehnt.
    static func validate(_ b: BackupData) -> [String] {
        var problems: [String] = []
        if b.format != BackupData.currentFormat {
            problems.append("Unbekanntes Sicherungsformat \(b.format) (erwartet \(BackupData.currentFormat)).")
        }
        if b.created > Date().addingTimeInterval(24 * 3600) {
            problems.append("Das Erstelldatum liegt in der Zukunft.")
        }
        for (i, t) in b.trips.enumerated() {
            let name = "Fahrt \(i + 1) (\(t.start.formatted(date: .numeric, time: .shortened)))"
            if t.end < t.start { problems.append("\(name): Ende liegt vor dem Start.") }
            if t.gpsDistance < 0 || t.gpsDistance > 500_000 { problems.append("\(name): GPS-Strecke unplausibel.") }
            for value in [t.startBattery, t.endBattery].compactMap({ $0 }) where !(0...100).contains(value) {
                problems.append("\(name): Akku \(value) % außerhalb 0–100.")
            }
            for value in [t.startOdometer, t.endOdometer].compactMap({ $0 }) where !(0...100_000).contains(value) {
                problems.append("\(name): Kilometerstand außerhalb 0–100.000.")
            }
            if t.points.contains(where: { !(-90...90).contains($0.latitude) || !(-180...180).contains($0.longitude) }) {
                problems.append("\(name): ungültige GPS-Koordinaten.")
            }
        }
        for s in b.batterySnapshots {
            if let p = s.percent, !(0...100).contains(p) { problems.append("Akku-Verlauf: Akku \(p) % außerhalb 0–100.") }
            if let h = s.health, !(1...100).contains(h) { problems.append("Akku-Verlauf: Akkuzustand \(h) % außerhalb 1–100.") }
        }
        for m in b.maintenance {
            if let km = m.intervalKm, km <= 0 { problems.append("Wartung „\(m.title)“: Intervall muss größer als 0 sein.") }
            if let months = m.intervalMonths, months <= 0 { problems.append("Wartung „\(m.title)“: Monatsintervall muss größer als 0 sein.") }
        }
        for f in b.favorites where !(-90...90).contains(f.latitude) || !(-180...180).contains(f.longitude) {
            problems.append("Favorit „\(f.name)“: ungültige Koordinaten.")
        }
        for d in b.documents ?? [] where PDFDocument(data: d.pdf) == nil {
            problems.append("Dokument „\(d.document.title.isEmpty ? d.document.kind.title : d.document.title)“: PDF beschädigt.")
        }
        return problems
    }

    // MARK: - Import

    /// Legt zuerst eine Sicherung des aktuellen Stands an, dann wird ersetzt.
    /// Gibt den Dateinamen der automatischen Sicherung zurück.
    static func apply(_ backup: BackupData, model: ScooterModel, documents: DocumentStore) throws -> String {
        let replacesDocuments = backup.documents != nil
        let current = try collect(model: model, documents: documents, includeDocuments: replacesDocuments)
        let autoURL = try write(current, to: autoBackupFolder, prefix: "Automatisch-vor-Import")

        try model.store.replaceAll(trips: backup.trips, snapshots: backup.batterySnapshots)
        model.maintenance.replaceAll(backup.maintenance)
        FavoritePlaces.shared.replaceAll(backup.favorites)
        model.autoConnect = backup.settings.autoConnect
        model.weatherEnabled = backup.settings.weatherEnabled
        if let entries = backup.documents {
            try documents.replaceAll(entries)
        }
        return autoURL.lastPathComponent
    }
}

// MARK: - Oberfläche

struct BackupView: View {
    @EnvironmentObject private var model: ScooterModel
    @EnvironmentObject private var documents: DocumentStore

    @State private var includeDocuments = false
    @State private var exportURL: URL?
    @State private var importing = false
    @State private var pending: BackupData?
    @State private var rejected: [String] = []
    @State private var doneMessage: String?

    var body: some View {
        List {
            Section {
                Toggle("Dokumente einschließen", isOn: $includeDocuments)
                    .onChange(of: includeDocuments) { on in
                        exportURL = nil
                        if on && !documents.isAccessible { documents.unlock() }
                    }
                Button {
                    export()
                } label: {
                    Label("Sicherung erstellen", systemImage: "externaldrive.badge.plus")
                }
                if let url = exportURL {
                    ShareLink(item: url) {
                        Label("Sicherung speichern oder teilen", systemImage: "square.and.arrow.up")
                    }
                    Text(url.lastPathComponent).font(.caption).foregroundColor(.secondary)
                }
            } header: {
                Text("Export")
            } footer: {
                Text("Enthält Fahrten, Akku-Verlauf, Wartung, Favoriten und Einstellungen. Am besten in der Dateien-App (z. B. iCloud Drive) speichern. Dokumente nur einschließen, wenn die Datei sicher aufbewahrt wird: Die PDFs sind darin nicht verschlüsselt.")
            }

            Section {
                Button {
                    importing = true
                } label: {
                    Label("Sicherung einspielen", systemImage: "externaldrive.badge.timemachine")
                }
            } header: {
                Text("Import")
            } footer: {
                Text("Vor dem Einspielen zeigt die App, was ersetzt wird, und sichert den aktuellen Stand automatisch unter „Dateien → Auf meinem iPhone → Scooterbrise → Sicherungen“.")
            }

            if !rejected.isEmpty {
                Section("Sicherung abgelehnt") {
                    ForEach(rejected, id: \.self) { problem in
                        Text(problem).font(.footnote)
                    }
                }
            }

            if let message = doneMessage {
                Section {
                    Label(message, systemImage: "checkmark.circle.fill").foregroundColor(.green)
                }
            }
        }
        .navigationTitle("Datensicherung")
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            load(result)
        }
        .sheet(isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } })) {
            if let backup = pending {
                ImportPreview(backup: backup, onConfirm: { apply(backup) }, onCancel: { pending = nil })
                    .environmentObject(model)
                    .environmentObject(documents)
            }
        }
    }

    private func export() {
        doneMessage = nil
        do {
            let backup = try BackupService.collect(model: model, documents: documents, includeDocuments: includeDocuments)
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent("Export", isDirectory: true)
            try? FileManager.default.removeItem(at: folder)   // alte Exporte aufräumen
            exportURL = try BackupService.write(backup, to: folder)
        } catch {
            ErrorCenter.shared.report("Export fehlgeschlagen: \(error.localizedDescription)")
        }
    }

    private func load(_ result: Result<URL, Error>) {
        rejected = []
        doneMessage = nil
        switch result {
        case .failure(let error):
            ErrorCenter.shared.report("Import: Datei nicht gewählt (\(error.localizedDescription)).")
        case .success(let url):
            do {
                let backup = try BackupService.read(url)
                let problems = BackupService.validate(backup)
                if problems.isEmpty {
                    pending = backup
                } else {
                    rejected = Array(problems.prefix(10)) + (problems.count > 10 ? ["… und \(problems.count - 10) weitere."] : [])
                }
            } catch {
                ErrorCenter.shared.report("Import fehlgeschlagen: \(error.localizedDescription)")
            }
        }
    }

    private func apply(_ backup: BackupData) {
        pending = nil
        do {
            let autoName = try BackupService.apply(backup, model: model, documents: documents)
            doneMessage = "Sicherung eingespielt. Der vorherige Stand liegt als „\(autoName)“ in den Sicherungen."
        } catch {
            ErrorCenter.shared.report("Import abgebrochen: \(error.localizedDescription) Bereits ersetzte Daten lassen sich aus der automatischen Sicherung zurückholen.")
        }
    }
}

/// Vorschau: was wird durch was ersetzt.
private struct ImportPreview: View {
    @EnvironmentObject private var model: ScooterModel
    @EnvironmentObject private var documents: DocumentStore
    let backup: BackupData
    let onConfirm: () -> Void
    let onCancel: () -> Void

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ValueRow(title: "Erstellt", value: backup.created.formatted(date: .abbreviated, time: .shortened))
                    ValueRow(title: "Mit Version", value: backup.appVersion)
                } header: {
                    Text("Sicherung")
                }
                Section {
                    row("Fahrten", model.store.trips.count, backup.trips.count)
                    row("Akku-Messungen", model.store.snapshots.count, backup.batterySnapshots.count)
                    row("Wartungspunkte", model.maintenance.items.count, backup.maintenance.count)
                    row("Favoriten", FavoritePlaces.shared.places.count, backup.favorites.count)
                    if let docs = backup.documents {
                        row("Dokumente", documents.documents.count, docs.count)
                    } else {
                        ValueRow(title: "Dokumente", value: "bleiben unverändert")
                    }
                } header: {
                    Text("Wird ersetzt")
                } footer: {
                    Text("Der aktuelle Stand wird vorher automatisch gesichert.")
                }
                if backup.documents != nil && !documents.isAccessible {
                    Section {
                        Button("Dokumente mit Face ID entsperren") { documents.unlock() }
                    } footer: {
                        Text("Nötig, weil die Sicherung Dokumente enthält.")
                    }
                }
            }
            .navigationTitle("Einspielen?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Ersetzen", action: onConfirm)
                        .disabled(backup.documents != nil && !documents.isAccessible)
                }
            }
        }
    }

    private func row(_ title: String, _ now: Int, _ new: Int) -> some View {
        ValueRow(title: title, value: "\(now) → \(new)")
    }
}
