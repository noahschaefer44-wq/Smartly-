import XCTest
@testable import SmartlyCore

final class NeuesTests: XCTestCase {
    private let kal = { var k = Calendar(identifier: .gregorian); k.timeZone = .gmt; return k }()
    private func tag(_ n: Int, _ h: Int = 12) -> Date { Date(timeIntervalSince1970: Double(n * 86_400 + h * 3_600)) }

    func testAlterLernstandBleibt() throws {
        let s = try JSONDecoder().decode(Lernstand.self, from: Data(#"{"fertig":["a","b"],"gemerkt":["a"],"schleimsache":"gibtsnicht"}"#.utf8))
        XCTAssertEqual(s.fertig.count, 2)
        XCTAssertEqual(s.punkte, 10)
        XCTAssertEqual(s.schleimsache, .none)
        XCTAssertTrue(s.verlauf.isEmpty)
    }

    func testVerlaufNachTagen() throws {
        var s = Lernstand()
        s.besucht("t:wein", "Wein", am: tag(1), kalender: kal)
        s.besucht("w:Rolex", "Rolex", am: tag(1, 13), kalender: kal)
        s.besucht("t:wein", "Wein", am: tag(1, 14), kalender: kal)
        s.besucht("t:wein", "Wein", am: tag(2), kalender: kal)
        let v = s.verlauf(kalender: kal)
        XCTAssertEqual(v.map { $0.besuche.map(\.titel) }, [["Wein"], ["Wein", "Rolex"]])
        XCTAssertEqual(s.verlauf(suche: "rol", kalender: kal).flatMap(\.besuche).count, 1)
        XCTAssertEqual(s.punkte, 6, "Wiederkommen zählt nicht doppelt")
        let zurueck = try JSONDecoder().decode(Lernstand.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(zurueck.verlauf, s.verlauf)
        s.verlaufLoeschen(v[0].besuche[0])
        XCTAssertEqual(s.verlauf.count, 2)
    }

    func testLevel() {
        var s = Lernstand()
        XCTAssertEqual(s.level, 1)
        s.verdient(Lernstand.punkte(bis: 2) - 1)
        XCTAssertEqual(s.level, 1)
        s.verdient(1)
        XCTAssertEqual(s.level, 2)
        XCTAssertEqual(s.levelAnteil, 0)
    }

    func testSchaetzen() {
        let f = Schaetzfrage(nr: 0, titel: "", liste: "", einheit: "km/h", wert: 300, von: 100, bis: 500)
        XCTAssertEqual(f.punkte(300), 10)
        XCTAssertEqual(f.punkte(325), 10)
        XCTAssertEqual(f.punkte(500), 0)
        XCTAssertGreaterThan(f.punkte(360), 5)
        XCTAssertEqual(f.gerundet(301.3), 302)
    }

    func testThemaImSatz() throws {
        let a = try ArchivTests.archiv()
        XCTAssertEqual(a.thema(in: "Erzähl mir was über Rudolf Diesel")?.titel, "Rudolf Diesel")
        XCTAssertEqual(a.thema(in: "was kann der VW Golf I denn?")?.titel, "VW Golf I")
        XCTAssertNil(a.thema(in: "und warum das"))
        XCTAssertNil(a.thema(in: ""))
    }

    func testTrefferNurBeiUebereinstimmung() {
        let w = Seitenwissen(titel: "", absaetze: ["Kernkraftwerke liefern Strom auch bei Flaute und Dunkelheit.", "Der Müll muss lange sicher gelagert werden."])
        XCTAssertEqual(w.treffer("Der Strom kommt auch bei Flaute", mindestens: 2).count, 1)
        XCTAssertTrue(w.treffer("Ich mag Hunde", mindestens: 2).isEmpty)
        XCTAssertFalse(w.passend("Ich mag Hunde").isEmpty)
    }

    func testTextblock() {
        let d = Data("eins\nzwei\ndrei".utf8)
        XCTAssertEqual((0..<4).map { Archiv.zeile($0, in: d).map { String(decoding: $0, as: UTF8.self) } }, ["eins", "zwei", "drei", nil])
    }

    func testSzenen() {
        XCTAssertGreaterThan(SlimeSzene.alle.count, 35)
        for s in SlimeSzene.alle {
            let l = SlimeSzene.buehne(s, .init(farbe: 0x5B8DEF))
            XCTAssertGreaterThan(l.count, 3, s.id)
            XCTAssertFalse(l.flatMap(\.formen).contains { $0.color == SlimeSzene.eigen }, s.id)
            // Mitten im Zerfließen liegt nur die Pfütze da.
            var m = SlimeSzene.Moment(farbe: 0x5B8DEF); m.seit = 0.6
            XCTAssertEqual(SlimeSzene.buehne(s, m).count, 1, s.id)
        }
        XCTAssertEqual(SlimeSzene.fuer(bereich: "autos")?.id, "autos")
        XCTAssertEqual(SlimeSzene.fuer(bereich: "technik", titel: ["Raumfahrt"])?.id, "weltall")
        XCTAssertNil(SlimeSzene.fuer(bereich: nil, titel: ["Irgendwas"]))
    }

    func testMitEchtemArchiv() throws {
        guard let p = ProcessInfo.processInfo.environment["WISSEN"], let c = ProcessInfo.processInfo.environment["CONTENT"] else { throw XCTSkip("ohne WISSEN") }
        let a = try Archiv(ordner: URL(fileURLWithPath: p)) { d in
            let q = Process(), ein = Pipe(), aus = Pipe()
            q.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
            q.arguments = ["-c", "import sys,lzma;sys.stdout.buffer.write(lzma.decompress(sys.stdin.buffer.read()))"]
            (q.standardInput, q.standardOutput) = (ein, aus)
            try? q.run()
            DispatchQueue.global().async { ein.fileHandleForWriting.write(d); try? ein.fileHandleForWriting.close() }
            return aus.fileHandleForReading.readDataToEndOfFile()
        }
        let i = try Inhalte(ordner: URL(fileURLWithPath: c))
        var z = SystemRandomNumberGenerator()
        for _ in 0..<12 { if let f = a.bilderfrage(zufall: &z), case let .auswahl(_, x, _, _) = f.schritt.inhalt { print("BILD", x) } }
        for _ in 0..<16 { if let f = a.schaetzfrage(zufall: &z) { print("SCHAETZ", f.liste, "|", f.titel, f.text(f.wert), f.von, f.bis) } }
        for t in ["Erzähl mir etwas über Rolex", "Warum ist die Titanic gesunken?", "Was macht der Porsche 911 anders?", "Ich mag Uhren", "Was hältst du von Napoleon?", "Und wie alt wurde er?", "Kennst du dich mit Wein aus?", "Lass uns über Autos reden", "Hallo Slimely", "Erkläre mir schwarze Löcher", "Wer war Caesar?", "Guten Tag, Ich will was über Rom wissen", "Warum denn?", "Was ist der Zweite Weltkrieg?"] { print("THEMA", t, "->", a.thema(in: t)?.titel ?? "-") }
        for (id, s) in [("atomkraft", "Atomkraft ist gefährlich, siehe Tschernobyl, und der Müll strahlt ewig"), ("verbrenner", "Die Batterien brauchen seltene Rohstoffe und der Strom ist dreckig"), ("rente", "Die Leute leben länger, also müssen sie länger arbeiten"), ("tempolimit", "Weniger Unfälle und weniger Tote bei Tempo 130"), ("werk-autor", "Wagner war Antisemit, trotzdem ist seine Musik großartig")] {
            var r = Debattenrunde(debatte: i.debatten.first { $0.id == id }!, ich: .pro)
            r.sage(s)
            print("HINT", id, r.hintergrund(a).map { $0.prefix(170) })
        }
        for k in i.schnellkurse { for m in k.mehr where a.kopf(titel: m) == nil { XCTFail("\(k.id): \(m)") } }
    }
}
