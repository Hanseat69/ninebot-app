//
//  AppInfo.swift
//  Versionsanzeige und gemeinsame Hilfen für sichtbare Fehler.
//  Die Versionsnummer steht nur in project.yml (MARKETING_VERSION,
//  CURRENT_PROJECT_VERSION); hier wird sie nur aus dem Bundle gelesen.
//

import Foundation
import UIKit

enum AppInfo {
    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
    }

    static var build: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
    }

    /// Zum Anzeigen und zum Melden von Fehlern, z. B. „Scooterbrise 1.1.0 (2)“.
    static var versionText: String { "Scooterbrise \(version) (\(build))" }

    /// Technischer Text zum Kopieren und Weitergeben: Meldung, Version,
    /// Zeitpunkt, iOS-Version und Gerätemodell.
    static func diagnostics(for text: String, time: Date) -> String {
        [
            versionText,
            "Zeit: \(ISO8601DateFormatter().string(from: time))",
            "iOS \(UIDevice.current.systemVersion), Gerät \(deviceModel)",
            "",
            text,
        ].joined(separator: "\n")
    }

    /// Modellkennung wie „iPhone16,2“.
    static var deviceModel: String {
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: &info.machine) { raw in
            String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self)
        }
    }
}

/// Zentrale Stelle für Fehler, die nicht zu einem bestimmten Bildschirm gehören
/// (Absturz beim letzten Start, Export und Import). Angezeigt oben in der App.
final class ErrorCenter: ObservableObject {
    static let shared = ErrorCenter()

    @Published private(set) var issue: String?

    private enum Keys {
        static let crash = "lastCrash"
    }

    func report(_ text: String) {
        issue = text
    }

    func dismiss() {
        issue = nil
    }

    /// Globaler Fehler-Handler: hält eine unbehandelte Ausnahme fest, damit sie
    /// beim nächsten Start angezeigt werden kann (im Absturz selbst geht keine Anzeige).
    func installCrashHandler() {
        if let crash = UserDefaults.standard.string(forKey: Keys.crash) {
            UserDefaults.standard.removeObject(forKey: Keys.crash)
            report("Scooterbrise wurde beim letzten Mal unerwartet beendet.\n\(crash)")
        }
        NSSetUncaughtExceptionHandler { exception in
            let stack = exception.callStackSymbols.prefix(12).joined(separator: "\n")
            let text = "\(AppInfo.versionText), \(ISO8601DateFormatter().string(from: Date()))\n"
                + "\(exception.name.rawValue): \(exception.reason ?? "–")\n\(stack)"
            UserDefaults.standard.set(text, forKey: "lastCrash")
            UserDefaults.standard.synchronize()
        }
    }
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
