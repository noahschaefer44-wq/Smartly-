import Foundation
import SmartlyCore

// Aufruf im Repo: swift run --package-path SmartlyCore pruefe Content Assets/Bilder [--medien]
let argumente = CommandLine.arguments.dropFirst()
let pfade = argumente.filter { !$0.hasPrefix("--") }
do {
    let inhalte = try Inhalte(ordner: URL(fileURLWithPath: pfade.first ?? "Content"))
    let namen = (try? FileManager.default.contentsOfDirectory(atPath: pfade.count > 1 ? pfade[1] : "Assets/Bilder")) ?? []
    let offen = Pruefung.offeneMedien(inhalte, bilder: Set(namen.map { ($0 as NSString).deletingPathExtension }))
    if argumente.contains("--medien") {
        // Ausgabe ist die Datei MEDIEN.md
        print("# Was noch fehlt\n\nErzeugt mit `pruefe --medien`. Ein Bild heißt wie die id und liegt in `Assets/Bilder`.")
        for m in Medium.allCases {
            let t = offen.filter { $0.1 == m }.map(\.0)
            if !t.isEmpty { print("\n## \(m.name) (\(t.count))\n\n" + t.map { "- [ ] \($0.titel) (`\($0.id)`)" }.joined(separator: "\n")) }
        }
        exit(0)
    }
    var fehler = Pruefung.fehler(inhalte)
    let lektionen = URL(fileURLWithPath: pfade.first ?? "Content").appending(path: "lektionen")
    var stunden: [Lehrstunde] = []
    for f in try FileManager.default.contentsOfDirectory(at: lektionen, includingPropertiesForKeys: nil) where f.pathExtension == "txt" {
        do { stunden += try Lehrstunde.lies(String(contentsOf: f, encoding: .utf8)) } catch { fehler.append("\(f.lastPathComponent): \(error)") }
    }
    for k in Spielkasten.alle where !stunden.contains(where: { $0.kasten == k.id }) { fehler.append("Schachtel \(k.id) ist leer") }
    // Fehler sollen etwas zeigen: Jede falsche Antwort hat eine Folge.
    for l in stunden { for (n, t) in l.schritte.enumerated() { if case let .wahl(_, a) = t.aufgabe, Set(t.folgen.keys) != Set(1..<a.count) { fehler.append("\(l.id), Schritt \(n + 1): Folge fehlt") } } }
    let raetsel = try Lehrstunde.lies(String(contentsOf: lektionen.deletingLastPathComponent().appending(path: "raetsel/raetsel.txt"), encoding: .utf8))
    if raetsel.count < 366 { fehler.append("Nur \(raetsel.count) Rätsel") }
    for e in inhalte.kataloge.first(where: { $0.id == "strategien" })?.eintraege ?? [] where !stunden.contains(where: { $0.id == Lehrstunde.ersatz(fuer: e.id) }) { fehler.append("Strategie \(e.id) hat keine Lektion") }
    print("\(stunden.count) Lektionen mit \(stunden.map(\.schritte.count).reduce(0, +)) Schritten")
    print("\(inhalte.bereiche.count) Bereiche, \(inhalte.bereiche.flatMap(\.kurse).count) Kurse, \(inhalte.themen.count) Themen, \(inhalte.spruenge.count) Denksprünge, \(inhalte.debatten.count) Debatten")
    print("\(inhalte.kataloge.count) Kataloge mit \(inhalte.kataloge.flatMap(\.eintraege).count) Einträgen, \(inhalte.begriffe.values.joined().count) Fachbegriffe, \(inhalte.profi.count) Profi-Texte")
    print("\(inhalte.seiten.count) ausgeschriebene Seiten, \(offen.count) Themen noch ohne Bild")
    fehler.forEach { print("Fehler: \($0)") }
    exit(fehler.isEmpty ? 0 : 1)
} catch {
    print("Fehler: \(error)")
    exit(1)
}
