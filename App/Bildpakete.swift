import CryptoKit
import SmartlyCore
import SwiftUI

/// Vier Bildpakete passen nicht mehr in die IPA. Sie kommen einmal per WLAN nach und bleiben dann auf dem iPhone.
@MainActor @Observable
final class Bildpakete {
    static let gemeinsam = Bildpakete()
    nonisolated static let ordner = URL.applicationSupportDirectory.appending(path: "Wissen", directoryHint: .isDirectory)

    struct Paket: Decodable, Hashable { let nr: Int, teile: Int, groesse: Int, summe: String }
    private struct Liste: Decodable { let quelle: String, pakete: [Paket] }
    private struct Fehler: Error {}

    private(set) var fehlend: [Paket] = []
    private(set) var laeuft = false
    private(set) var problem = false
    @ObservationIgnored private var quelle = ""

    var megabyte: Int { fehlend.map(\.groesse).reduce(0, +) / 1_000_000 }

    private init() {
        guard let u = Bundle.main.url(forResource: "Content/bildpakete", withExtension: "json"), let l = try? JSONDecoder().decode(Liste.self, from: Data(contentsOf: u)) else { return }
        quelle = l.quelle
        fehlend = l.pakete.filter { p in
            Bundle.main.url(forResource: "Wissen/bilder-\(p.nr)", withExtension: "bin") == nil && !FileManager.default.fileExists(atPath: Self.ziel(p).path)
        }
    }

    private nonisolated static func ziel(_ p: Paket) -> URL { ordner.appending(path: "bilder-\(p.nr).bin") }

    /// Von allein nur im WLAN. `mobil` ist die ausdrückliche Zustimmung per Knopf.
    func lade(mobil: Bool = false) async {
        guard !laeuft, !fehlend.isEmpty else { return }
        laeuft = true
        problem = false
        defer { laeuft = false }
        let k = URLSessionConfiguration.default
        k.allowsExpensiveNetworkAccess = mobil
        k.allowsConstrainedNetworkAccess = mobil
        k.urlCache = nil
        let netz = URLSession(configuration: k)
        defer { netz.finishTasksAndInvalidate() }
        while let p = fehlend.first {
            do {
                try await Self.hole(p, quelle, netz)
                fehlend.removeFirst()
            } catch { problem = true; return }
        }
    }

    private nonisolated static func hole(_ p: Paket, _ quelle: String, _ netz: URLSession) async throws {
        let fm = FileManager.default
        try fm.createDirectory(at: ordner, withIntermediateDirectories: true)
        var o = ordner, w = URLResourceValues()
        w.isExcludedFromBackup = true
        try? o.setResourceValues(w)
        let halb = ordner.appending(path: "bilder-\(p.nr).halb")
        fm.createFile(atPath: halb.path, contents: nil)
        defer { try? fm.removeItem(at: halb) }
        let aus = try FileHandle(forWritingTo: halb)
        var summe = SHA256()
        for t in 0..<p.teile {
            guard let url = URL(string: quelle + "bilder-\(p.nr).bin.0\(t)") else { throw Fehler() }
            let (d, a) = try await netz.download(from: url)
            defer { try? fm.removeItem(at: d) }
            guard (a as? HTTPURLResponse)?.statusCode == 200 else { throw Fehler() }
            let ein = try FileHandle(forReadingFrom: d)
            while let b = try ein.read(upToCount: 4 << 20), !b.isEmpty { summe.update(data: b); try aus.write(contentsOf: b) }
            try ein.close()
        }
        try aus.close()
        guard summe.finalize().map({ String(format: "%02x", $0) }).joined() == p.summe else { throw Fehler() }
        try? fm.removeItem(at: ziel(p))
        try fm.moveItem(at: halb, to: ziel(p))
    }
}

/// Zeile unter „Ich“, solange noch Bilder fehlen
struct BildpaketStand: View {
    @Environment(Bildpakete.self) private var pakete

    var body: some View {
        if !pakete.fehlend.isEmpty {
            HStack(spacing: 12) {
                if pakete.laeuft { ProgressView() }
                Text(pakete.laeuft ? "Bilder für weniger bekannte Seiten laden, noch \(pakete.megabyte) MB. Lass Smartly solange offen."
                     : "Bilder für weniger bekannte Seiten fehlen noch, \(pakete.megabyte) MB. Im WLAN laden sie beim Öffnen von allein.")
            }
            if !pakete.laeuft {
                Button(pakete.problem ? "Noch mal versuchen, auch ohne WLAN" : "Jetzt laden, auch ohne WLAN") { Task { await pakete.lade(mobil: true) } }
                    .font(.saira(.body, fett: true)).frame(minHeight: 44)
            }
        }
    }
}
