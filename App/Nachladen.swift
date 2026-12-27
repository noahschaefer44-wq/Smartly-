import CryptoKit
import Network
import OSLog
import SmartlyCore
import SwiftUI

/// Was nicht in der IPA steckt: weitere Bilder, 3D-Modelle und Slimelys Stimme. iOS lädt es im WLAN,
/// auch wenn Smartly zu ist. Jede Datei wird mit ihrer Prüfsumme verglichen, bevor sie benutzt wird.
@MainActor @Observable
final class Nachladen {
    static let gemeinsam = Nachladen()
    nonisolated static let kennung = "app.smartly.lernen.nachladen"
    nonisolated static let ordner = URL.applicationSupportDirectory.appending(path: "Nachgeladen", directoryHint: .isDirectory)
    nonisolated static let wissen = ordner.appending(path: "Wissen", directoryHint: .isDirectory)

    /// `name`: Platz im Ordner, etwa „Wissen/bilder-1.bin“ oder „Stimme/onnx/vocoder.onnx“
    struct Datei: Decodable, Hashable, Sendable { let name: String, url: String?, groesse: Int, summe: String }
    private struct Liste: Decodable { let quelle: String, dateien: [Datei] }

    private(set) var fehlend: [Datei] = []
    private(set) var laeuft = false
    private(set) var gesamt = 0
    @ObservationIgnored private var quelle = ""
    @ObservationIgnored private var netz: URLSession!
    @ObservationIgnored private let bote = Bote()
    /// Lädt iOS nicht im Hintergrund, übernimmt Smartly selbst, solange es offen ist.
    @ObservationIgnored private var selbst = false
    nonisolated fileprivate static let protokoll = Logger(subsystem: "app.smartly.lernen", category: "Nachladen")
    @ObservationIgnored private var versuche: [String: Int] = [:]

    var offenMB: Int { fehlend.map(\.groesse).reduce(0, +) / 1_000_000 }
    var gesamtMB: Int { gesamt / 1_000_000 }

    /// Zuerst in der App, dann bei den nachgeladenen Dateien
    nonisolated static func ort(_ name: String) -> URL? {
        if let u = Bundle.main.resourceURL?.appending(path: name), FileManager.default.fileExists(atPath: u.path) { return u }
        let u = ordner.appending(path: name)
        return FileManager.default.fileExists(atPath: u.path) ? u : nil
    }

    private init() {
        // Ältere Fassungen legten ihre Bildpakete hier ab. Sie passen nicht mehr zum Verzeichnis.
        try? FileManager.default.removeItem(at: .applicationSupportDirectory.appending(path: "Wissen"))
        guard let u = Bundle.main.url(forResource: "Content/nachladen", withExtension: "json"), let l = try? JSONDecoder().decode(Liste.self, from: Data(contentsOf: u)) else { return }
        quelle = l.quelle
        let weg = l.dateien.filter { !FileManager.default.fileExists(atPath: Bundle.main.resourceURL?.appending(path: $0.name).path ?? "") }
        raeumeAuf(weg)
        gesamt = weg.map(\.groesse).reduce(0, +)
        fehlend = weg.filter { !FileManager.default.fileExists(atPath: Self.ordner.appending(path: $0.name).path) }
        bote.fertig = { [weak self] name, gut in Task { @MainActor in self?.angekommen(name, gut) } }
        oeffne()
    }

    private func oeffne() {
        let k = selbst ? URLSessionConfiguration.default : .background(withIdentifier: Self.kennung)
        if !selbst { k.isDiscretionary = false; k.sessionSendsLaunchEvents = true }
        k.urlCache = nil
        k.waitsForConnectivity = true
        k.httpMaximumConnectionsPerHost = 2
        netz = URLSession(configuration: k, delegate: bote, delegateQueue: nil)
    }

    /// Kommt trotz WLAN nach einer halben Minute kein Byte an, geht es ohne den Hintergrunddienst weiter.
    private func pruefeObLaedt() async {
        try? await Task.sleep(for: .seconds(30))
        guard !selbst, !fehlend.isEmpty, bote.bytes == 0, await Self.imWLAN() else { return }
        await wechsle()
    }

    private func wechsle() async {
        guard !selbst else { return }
        Self.protokoll.notice("Hintergrunddienst lädt nicht, Smartly lädt selbst")
        selbst = true
        netz.invalidateAndCancel()
        versuche = [:]
        oeffne()
        await lade()
    }

    private nonisolated static func imWLAN() async -> Bool {
        let m = NWPathMonitor()
        defer { m.cancel() }
        for await p in m { return p.status == .satisfied && !p.isExpensive }
        return false
    }

    private func raeumeAuf(_ l: [Datei]) {
        let soll = Dictionary(l.map { ($0.name, $0.groesse) }) { a, _ in a }
        for d in ["Wissen", "Stimme/onnx", "Stimme/voice_styles"] {
            let o = Self.ordner.appending(path: d)
            for u in (try? FileManager.default.contentsOfDirectory(at: o, includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey])) ?? [] {
                let w = try? u.resourceValues(forKeys: [.fileSizeKey])
                if soll[d + "/" + u.lastPathComponent] != w?.fileSize { try? FileManager.default.removeItem(at: u) }
            }
        }
    }

    /// Von allein nur im WLAN. `mobil` ist die ausdrückliche Zustimmung per Knopf.
    func lade(mobil: Bool = false) async {
        guard !fehlend.isEmpty, let netz else { return }
        laeuft = true
        let alt = await netz.allTasks
        if mobil { alt.forEach { $0.cancel() } }
        let schon = mobil ? [] : Set(alt.filter { $0.state == .running || $0.state == .suspended }.compactMap(\.taskDescription))
        for (n, d) in fehlend.enumerated() where !schon.contains(d.name) { starte(d, mobil, 1 - Float(n) / Float(fehlend.count)) }
        Self.protokoll.notice("\(self.fehlend.count) Dateien fehlen, \(schon.count) laufen schon")
        if !selbst, !mobil { Task { await pruefeObLaedt() } }
    }

    /// Ein Modell, das gerade jemand ansehen will, kommt zuerst dran.
    func vorziehen(_ name: String) async {
        guard let netz, let d = fehlend.first(where: { $0.name == name }) else { return }
        if let t = await netz.allTasks.first(where: { $0.taskDescription == name }) { t.priority = 1 } else { starte(d, false, 1) }
    }

    private func starte(_ d: Datei, _ mobil: Bool, _ rang: Float) {
        guard let u = URL(string: d.url ?? quelle + (d.name as NSString).lastPathComponent + ".00") else { return }
        var f = URLRequest(url: u)
        f.allowsExpensiveNetworkAccess = mobil
        f.allowsConstrainedNetworkAccess = mobil
        let t = netz.downloadTask(with: f)
        t.taskDescription = d.name
        t.priority = rang
        bote.merke(d)
        t.countOfBytesClientExpectsToReceive = Int64(d.groesse)
        t.resume()
    }

    private func angekommen(_ name: String, _ gut: Bool) {
        if gut {
            fehlend.removeAll { $0.name == name }
        } else if let d = fehlend.first(where: { $0.name == name }), versuche[name, default: 0] < 3 {
            versuche[name, default: 0] += 1
            if !selbst, bote.bytes == 0 { Task { await wechsle() }; return }
            starte(d, false, 0.5)
            return
        }
        if fehlend.isEmpty || fehlend.allSatisfy({ versuche[$0.name, default: 0] >= 3 }) { laeuft = false }
    }

}

/// Nimmt fertige Dateien entgegen. iOS löscht sie, sobald die Methode endet, deshalb läuft hier alles sofort.
private final class Bote: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    var fertig: @Sendable (String, Bool) -> Void = { _, _ in }
    private let schloss = NSLock()
    private var summen: [String: String] = [:]
    private var geladen: Int64 = 0
    var bytes: Int64 { schloss.withLock { geladen } }

    func urlSession(_ s: URLSession, downloadTask t: URLSessionDownloadTask, didWriteData n: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) { schloss.withLock { geladen += n } }
    func merke(_ d: Nachladen.Datei) { schloss.withLock { summen[d.name] = d.summe } }

    /// Nach einem Neustart im Hintergrund ist `summen` noch leer, dann gilt die Liste aus der App.
    private func summe(_ name: String) -> String? {
        if let s = schloss.withLock({ summen[name] }) { return s }
        struct L: Decodable { let dateien: [Nachladen.Datei] }
        guard let u = Bundle.main.url(forResource: "Content/nachladen", withExtension: "json"), let l = try? JSONDecoder().decode(L.self, from: Data(contentsOf: u)) else { return nil }
        return l.dateien.first { $0.name == name }?.summe
    }

    func urlSession(_ s: URLSession, downloadTask t: URLSessionDownloadTask, didFinishDownloadingTo ort: URL) {
        guard let name = t.taskDescription else { return }
        Nachladen.protokoll.notice("\(name) angekommen, Status \((t.response as? HTTPURLResponse)?.statusCode ?? 0)")
        guard (t.response as? HTTPURLResponse)?.statusCode == 200, let soll = summe(name), Self.pruefe(ort) == soll else { fertig(name, false); return }
        let ziel = Nachladen.ordner.appending(path: name), fm = FileManager.default
        do {
            try fm.createDirectory(at: ziel.deletingLastPathComponent(), withIntermediateDirectories: true)
            var o = Nachladen.ordner, w = URLResourceValues()
            w.isExcludedFromBackup = true
            try? o.setResourceValues(w)
            try? fm.removeItem(at: ziel)
            try fm.moveItem(at: ort, to: ziel)
            fertig(name, true)
        } catch { fertig(name, false) }
    }

    func urlSession(_ s: URLSession, task t: URLSessionTask, didCompleteWithError f: (any Error)?) {
        guard let f, (f as? URLError)?.code != .cancelled, let name = t.taskDescription else { return }
        Nachladen.protokoll.error("\(name): \(f.localizedDescription)")
        fertig(name, false)
    }

    private static func pruefe(_ u: URL) -> String? {
        guard let h = try? FileHandle(forReadingFrom: u) else { return nil }
        defer { try? h.close() }
        var s = SHA256()
        while let b = try? h.read(upToCount: 4 << 20), !b.isEmpty { s.update(data: b) }
        return s.finalize().map { String(format: "%02x", $0) }.joined()
    }
}

struct Nachladestand: View {
    @Environment(Nachladen.self) private var nach

    var body: some View {
        if !nach.fehlend.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Es kommen noch \(nach.offenMB) MB: mehr Bilder, 3D-Modelle und Slimelys Stimme. Im WLAN lädt das von allein, auch wenn Smartly zu ist.")
                ProgressView(value: Double(nach.gesamtMB - nach.offenMB), total: Double(max(1, nach.gesamtMB))).tint(Farbe.slimely).accessibilityLabel("Schon geladen")
                Button("Auch ohne WLAN laden") { Task { await nach.lade(mobil: true) } }.font(.saira(.body, fett: true)).frame(minHeight: 44)
            }
        }
    }
}
