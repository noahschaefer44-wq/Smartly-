import XCTest
@testable import SmartlyCore

final class PfadTests: XCTestCase {
    private static let ordner = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "../../../Content")
    static func lektionen() throws -> [Lehrstunde] {
        try FileManager.default.contentsOfDirectory(at: ordner.appending(path: "lektionen"), includingPropertiesForKeys: nil).filter { $0.pathExtension == "txt" }.flatMap { try Lehrstunde.lies(String(contentsOf: $0, encoding: .utf8)) }
    }

    /// Jede Spiellektion liegt auf genau einem Weg, jeder Fall in genau einer Lage.
    func testNichtsFehlt() throws {
        let alle = try Self.lektionen()
        for k in Spielkasten.alle where k.spiel != nil {
            XCTAssertEqual(Lernpfad.plan[k.id]!.flatMap { $0 }.sorted(), alle.filter { $0.kasten == k.id }.map(\.id).sorted(), k.id)
        }
        XCTAssertEqual(Lebenslage.alle.flatMap(\.faelle).sorted(), alle.filter { ["militaer", "denken", "debattieren"].contains($0.kasten) }.map(\.id).sorted())
        XCTAssertEqual(Set(Kleidung.alle.map(\.id)).count, 21)
        for k in Kleidung.alle { XCTAssertNotNil(Stationsspiel(id: k.station), k.id) }
    }

    /// In den Fällen hat jede Entscheidung eine Folge, bei den Spielen jede falsche Antwort.
    func testFolgen() throws {
        for l in try Self.lektionen() {
            for (n, s) in l.schritte.enumerated() {
                if case let .wahl(_, a) = s.aufgabe { XCTAssertEqual(Set(s.folgen.keys), Set(1..<a.count), "\(l.id) \(n)") }
                if case .tippe = s.aufgabe, ["karte", "tafel"].contains(l.brett.rawValue), l.kasten != "poker", l.kasten != "klassiker" { XCTAssertNotNil(s.folgen[0], "\(l.id) \(n)") }
                for f in s.folgen.values { for b in f.bilder { XCTAssertEqual(Set(b.map(\.id)).count, b.count) } }
            }
        }
    }

    /// Daneben tippen darf nie abstürzen und bei Brettspielen soll etwas passieren.
    func testGerechneteFolgen() throws {
        var mit = 0, ohne: [String] = []
        for l in try Self.lektionen() where [.schach, .vier, .siedler, .immo].contains(l.brett) {
            for (n, s) in l.schritte.enumerated() {
                guard case let .tippe(z, _, _) = s.aufgabe else { continue }
                var gab = false
                for x in stride(from: 6.0, to: 100, by: 12.5) { for y in stride(from: 6.0, to: l.brett.hoehe, by: 25) where !l.trifft(x, y, z) { if l.folge(n, x: x, y: y) != nil { gab = true } } }
                if gab { mit += 1 } else { ohne.append("\(l.id) \(n)") }
            }
        }
        XCTAssertGreaterThan(mit, 20)
        XCTAssertEqual(ohne, [])
    }

    func testReihenfolge() throws {
        let p = try XCTUnwrap(Lernpfad("schach") { $0 })
        XCTAssertEqual(p.hier([])?.id, "schach-figuren")
        XCTAssertFalse(p.offen(p.stationen[1], []))
        // Alte Lektionen zählen weiter.
        XCTAssertEqual(p.hier(["schach-figuren"])?.art, .lektion)
        XCTAssertFalse(p.offen(stufe: 1, []))
        XCTAssertTrue(p.offen(stufe: 1, ["tor:schach:1"]))
        XCTAssertEqual(p.hier(["tor:schach:1"])?.id, "gabel")
        // Das Tor zum Profi überspringt beide Stufen davor.
        XCTAssertEqual(p.hier(["tor:schach:2"])?.stufe, 2)
        var f = Set<String>()
        while let s = p.hier(f) { f.insert(s.id) }
        XCTAssertEqual(p.geschafft(f), p.laenge)
        XCTAssertTrue(p.pokal(f))
    }

    func testTore() throws {
        let alle = try Self.lektionen()
        var z = Zufall(3)
        for k in Spielwelt.kaesten {
            let p = try XCTUnwrap(Lernpfad(k) { $0 })
            for n in 1...2 {
                let f = p.tor(n, aus: alle, zufall: &z)
                XCTAssertGreaterThanOrEqual(f.count, 2, "\(k) \(n)")
                XCTAssertEqual(Set(f).count, f.count)
            }
        }
    }

    /// Alle Partien auf den Wegen lassen sich starten, und man ist am Zug oder gleich danach.
    func testStationsspiele() throws {
        for k in Spielwelt.kaesten { for n in 0..<3 { for boss in [false, true] {
            let s = try XCTUnwrap(Stationsspiel(k, n, boss: boss, saat: 7)), w = "\(k) \(n) \(boss)"
            XCTAssertFalse(s.auftrag.isEmpty)
            switch s.start() {
            case let .schach(f): if let f { let g = try XCTUnwrap(Schachspiel(fen: f), w); XCTAssertNil(g.ende, w); XCTAssertTrue(g.weissAmZug) }
            case let .dame(g): XCTAssertNil(g.ergebnis, w); if !boss { XCTAssertGreaterThan(Vordenker.bewertet(g, tiefe: 6)[0].wert, 90, w) }
            case let .muehle(g): XCTAssertNil(g.ergebnis, w); if !boss { XCTAssertGreaterThan(Vordenker.bewertet(g, tiefe: 4)[0].wert, 0, w) }
            case let .vier(g): XCTAssertNil(g.ergebnis, w); if !boss { XCTAssertGreaterThan(Vordenker.bewertet(g, tiefe: 6)[0].wert, -20, w) }
            case let .schleimhausen(g): XCTAssertNil(g.ende, w); XCTAssertEqual(g.amZug, 0, w); if n == 1, !boss { XCTAssertTrue((0..<8).contains { g.komplett($0, 0) }) }
            case let .neuland(g): XCTAssertNil(g.ende, w); if !boss { XCTAssertNotEqual(g.phase, .setzen, w) }
            case let .poker(g): XCTAssertNil(g.ende, w)
            }
        } } }
    }

    func testRaetsel() throws {
        let l = try Lehrstunde.lies(String(contentsOf: Self.ordner.appending(path: "raetsel/raetsel.txt"), encoding: .utf8))
        XCTAssertEqual(l.count, 366)
        for r in l { XCTAssertNotNil(r.schritte.first?.aufgabe, r.id); for s in r.schritte { XCTAssertEqual(Set(s.steine.map(\.id)).count, s.steine.count, r.id) } }
    }

    func testGriffe() throws {
        let alle = try Self.lektionen()
        var hand = 0, weiter = 0
        for l in alle { for n in l.schritte.indices.dropLast() where l.schritte[n].aufgabe == nil { if l.griff(n) != nil { hand += 1 } else { weiter += 1 } } }
        print("Runden Griffe \(hand), nur Weiter \(weiter)")
        XCTAssertGreaterThan(hand, 100)
    }

    func testKleider() {
        var s = Lernstand()
        s.hut = "melone"
        XCTAssertEqual(s.tracht, [])
        s.lektionFertig("boss:monopoly:0")
        XCTAssertEqual(s.tracht.count, 1)
        let d = try! JSONDecoder().decode(Lernstand.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(d.hut, "melone")
    }
}
