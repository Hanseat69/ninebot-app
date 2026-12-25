//
//  AppInfo.swift
//  Versionsanzeige und gemeinsame Hilfen für sichtbare Fehler.
//  Die Versionsnummer steht nur in project.yml (MARKETING_VERSION,
//  CURRENT_PROJECT_VERSION); hier wird sie nur aus dem Bundle gelesen.
//

import Foundation

enum AppInfo {
    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
    }

    static var build: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
    }

    /// Zum Anzeigen und zum Melden von Fehlern, z. B. „Scooterbrise 1.1.0 (2)“.
    static var versionText: String { "Scooterbrise \(version) (\(build))" }
}

/// Fehler mit einem Text, der so in der Oberfläche angezeigt werden kann.
struct AppError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

enum FileSafety {
    /// Eine vorhandene, aber unlesbare Datei wird umbenannt statt später
    /// überschrieben, damit nichts verloren geht. Gibt den neuen Namen zurück.
    static func setAside(_ url: URL) -> String? {
        let stamp = DateFormatter.fileName.string(from: Date())
        let backup = url.deletingPathExtension()
            .appendingPathExtension("defekt-\(stamp)")
            .appendingPathExtension(url.pathExtension)
        do {
            try FileManager.default.moveItem(at: url, to: backup)
            return backup.lastPathComponent
        } catch {
            return nil
        }
    }
}
