import XCTest
@testable import SmartlyCore

final class SpieleTests: XCTestCase {
    private func durch<S: Zugspiel>(_ s: S, _ n: UInt64) -> (S, Int) {
        var s = s, z = Zufall(n), k = 0
        while s.ergebnis == nil, k < 500 { s.ziehe(s.zuege().randomElement(using: &z)!); k += 1 }
        return (s, k)
    }

    func testZufallspartienEnden() {
        for n in 0..<30 as Range<UInt64> {
            XCTAssertNotNil(durch(VierGewinnt(), n).0.ergebnis)
            XCTAssertNotNil(durch(Dame(), n).0.ergebnis)
            let m = durch(Muehle(), n).0
            XCTAssertTrue(m.ergebnis != nil || m.anzahl(1) >= 3)
        }
    }

    func testVierGewinnt() {
        let gewinnt = VierGewinnt([".......", ".......", ".......", ".......", "ooo....", "xxx...."], dran: 1)
        XCTAssertEqual(Vordenker.zug(gewinnt, stufe: 2), 3)
        let wehrt = VierGewinnt([".......", ".......", ".......", ".......", ".......", "ooo.x.x"], dran: 1)
        XCTAssertEqual(Vordenker.zug(wehrt, stufe: 2), 3)
        XCTAssertEqual(VierGewinnt.reihen.count, 69)
    }

    func testMuehle() {
        XCTAssertEqual(Muehle.muehlen.count, 16)
        XCTAssertEqual(Muehle.nachbarn.map(\.count).reduce(0, +), 64)
        var f = [Int8](repeating: 0, count: 24)
        f[0] = 1; f[1] = 1; f[3] = 1; f[20] = 1; f[8] = -1; f[12] = -1; f[14] = -1
        let m = Muehle(felder: f, dran: 1)
        let z = Vordenker.zug(m, stufe: 2)
        XCTAssertEqual(z?.nach, 2)
        XCTAssertNotNil(z?.nimmt)
    }

    /// Die abgekürzte Suche muss dasselbe finden wie stures Durchrechnen.
    func testSucheStimmt() {
        func stur<S: Zugspiel>(_ s: S, _ t: Int) -> Int {
            if let e = s.ergebnis { return e == 0 ? 0 : e == s.dran ? 100_000 + t : -100_000 - t }
            if t == 0 { return s.wert() * s.dran }
            return s.zuege().map { var n = s; n.ziehe($0); return -stur(n, t - 1) }.max()!
        }
        func pruefe<S: Zugspiel>(_ start: S, zuege: Int) {
            var z = Zufall(7)
            for _ in 0..<6 {
                var s = start
                for _ in 0..<zuege where s.ergebnis == nil { s.ziehe(s.zuege().randomElement(using: &z)!) }
                guard s.ergebnis == nil else { continue }
                XCTAssertEqual(Vordenker.bewertet(s, tiefe: 3).first?.wert, stur(s, 3))
            }
        }
        pruefe(VierGewinnt(), zuege: 12); pruefe(Dame(), zuege: 20); pruefe(Muehle(), zuege: 26)
    }

    func testDameSchlagzwang() {
        let d = Dame(["........", "........", "...s....", "........", ".s......", "w.......", "......w.", "........"], dran: 1)
        XCTAssertEqual(d.zuege().map(\.weg), [[40, 26, 12]], "Zwei Steine auf einmal, und kein stiller Zug erlaubt")
        XCTAssertEqual(Dame().zuege().count, 7)
        var e = Dame(["........", "w.......", "........", "........", "........", "........", ".....s..", "........"], dran: 1)
        e.ziehe(e.zuege()[0])
        XCTAssertEqual(e.felder[1], 2)
    }

    // MARK: Schleimhausen

    func testImmobilienPartien() throws {
        XCTAssertEqual(Immobilien.brett.count, 40)
        for f in Immobilien.brett where f.gruppe != nil {
            let m = f.mieten, s = (1..<6).map { m[$0] - m[$0 - 1] }
            XCTAssertEqual(s.max(), s[2], "Größter Sprung beim dritten Haus")
        }
        var laengen: [Int] = [], haeuser = 0, handel = 0
        for n in 0..<40 as Range<UInt64> {
            var g = Immobilien(namen: ["A", "B", "C"], runden: n % 2 == 0 ? 20 : nil, saat: n), k = 0
            while g.ende == nil, k < 20_000 {
                let t = g.entscheidung(stufe: 1 + g.amZug, proben: 2)
                if case .baue = t { haeuser += 1 }
                if case .handel = t { handel += 1 }
                XCTAssertTrue(g.tu(t), "\(t) in \(g.phase)")
                for s in g.spieler { XCTAssertGreaterThanOrEqual(s.geld, 0) }
                k += 1
            }
            if n % 2 == 0 { XCTAssertNotNil(g.ende) }
            laengen.append(g.runde)
            XCTAssertEqual(try JSONDecoder().decode(Immobilien.self, from: JSONEncoder().encode(g)), g)
        }
        print("Runden", laengen, "Häuser", haeuser, "Handel", handel)
        XCTAssertGreaterThan(haeuser, 50)
    }

    func testStaerkeZaehlt() {
        func siege(_ a: Int, _ b: Int, spiele: UInt64) -> [Int] {
            var siege = [0, 0]
            for n in 0..<spiele {
                // Abwechselnd anfangen, sonst zählt der erste Zug mit.
                let st = n % 2 == 0 ? [a, b] : [b, a]
                var g = Immobilien(namen: ["Eins", "Zwei"], runden: nil, saat: n &* 977), k = 0
                while g.ende == nil, k < 3_000 { g.tu(g.entscheidung(stufe: st[g.amZug])); k += 1 }
                if let e = g.ende { siege[st[e] == a ? 0 : 1] += 1 }
            }
            return siege
        }
        let mittel = siege(1, 2, spiele: 60), schwer = siege(1, 3, spiele: 16)
        print("Runden Stärke", mittel, schwer)
        XCTAssertGreaterThan(mittel[1], mittel[0])
        XCTAssertGreaterThan(schwer[1], schwer[0])
    }

    // MARK: Neuland

    func testSiedlerBrett() {
        XCTAssertEqual(Siedler.hexe.count, 19)
        XCTAssertEqual(Siedler.ecken.count, 54)
        XCTAssertEqual(Siedler.kanten.count, 72)
        XCTAssertEqual(Siedler.hafenkanten.count, 9)
        let s = Siedler(namen: ["A", "B"], ziel: 6, saat: 4)
        XCTAssertEqual(s.land.count { $0.rohstoff == nil }, 1)
        for (i, h) in s.land.enumerated() where [6, 8].contains(h.zahl) { for n in Siedler.nachbarhexe[i] { XCTAssertFalse([6, 8].contains(s.land[n].zahl)) } }
    }

    func testSiedlerPartien() throws {
        var runden: [Int] = [], staedte = 0, handel = 0
        for n in 0..<30 as Range<UInt64> {
            var g = Siedler(namen: ["A", "B", "C"], ziel: [6, 8, 10][Int(n % 3)], saat: n), k = 0
            while g.ende == nil, k < 9_000 {
                let t = g.entscheidung(stufe: g.amZug == 0 ? 1 : 2)
                if case .stadt = t { staedte += 1 }
                if case .handel = t { handel += 1 }
                XCTAssertTrue(g.tu(t), "\(t) in \(g.phase)")
                for r in 0..<5 { XCTAssertEqual(g.bank[r] + g.spieler.reduce(0) { $0 + $1.karten[r] }, 19) }
                k += 1
            }
            XCTAssertNotNil(g.ende, "Partie \(n) endet nicht: \(g.spieler.indices.map { g.punkte($0) })")
            runden.append(g.runde)
            XCTAssertEqual(try JSONDecoder().decode(Siedler.self, from: JSONEncoder().encode(g)), g)
        }
        print("Runden Siedler", runden, "Städte", staedte, "Handel", handel)
    }

    func testSiedlerStaerke() {
        func siege(_ a: Int, _ b: Int, _ spiele: UInt64) -> [Int] {
            var siege = [0, 0]
            for n in 0..<spiele {
                let st = n % 2 == 0 ? [a, b] : [b, a]
                var g = Siedler(namen: ["Eins", "Zwei"], ziel: 8, saat: n &* 31), k = 0
                while g.ende == nil, k < 9_000 { g.tu(g.entscheidung(stufe: st[g.amZug], proben: 30)); k += 1 }
                if let e = g.ende { siege[st[e] == a ? 0 : 1] += 1 }
            }
            return siege
        }
        let mittel = siege(1, 2, 200), schwer = siege(2, 3, 40)
        print("Runden Stärke Neuland", mittel, schwer)
        XCTAssertGreaterThan(mittel[1], mittel[0])
        XCTAssertGreaterThan(schwer[1], schwer[0])
    }

    // MARK: Poker

    func testPokerblatt() {
        func k(_ t: String) -> [Spielkarte] { t.split(separator: " ").map { Spielkarte(String($0))! } }
        let l = ["Ah Kd 9c 7s 5h 3d 2c", "Ah Ad 9c 7s 5h 3d 2c", "Ah Ad 9c 9s 5h 3d 2c", "Ah Ad Ac 9s 5h 3d 2c", "Ah 2d 3c 4s 5h 9d Kc", "6h 2d 3c 4s 5h 9d Kc",
                 "Ah 9h 7h 5h 2h Kd Qc", "Ah Ad Ac 9s 9h 3d 2c", "Ah Ad Ac As 9h 3d 2c", "5h 6h 7h 8h 9h Ad Ac", "Th Jh Qh Kh Ah 2d 3c"]
        let w = l.map { Pokerblatt.wert(k($0)) }
        XCTAssertEqual(w, w.sorted())
        XCTAssertEqual(Set(w).count, w.count)
        XCTAssertEqual(w.map { Pokerblatt.art($0) }, [0, 1, 2, 3, 4, 4, 5, 6, 7, 8, 8])
        XCTAssertGreaterThan(Pokerblatt.wert(k("Ah Ad Ac Ks Kh Kd 2c")), Pokerblatt.wert(k("Ah Ad Ac Qs Qh 3d 2c")), "Zwei Drillinge sind ein Full House")
        var z = Zufall(1)
        XCTAssertEqual(Pokerblatt.chance(k("Ah Ad"), tisch: [], gegner: 1, proben: 20_000, zufall: &z), 0.852, accuracy: 0.012)
        XCTAssertEqual(Pokerblatt.chance(k("7h 2d"), tisch: [], gegner: 1, proben: 20_000, zufall: &z), 0.346, accuracy: 0.012)
    }

    func testPokerPartien() throws {
        var siege = [0, 0, 0], haende: [Int] = []
        for n in 0..<60 as Range<UInt64> {
            let st = [[1, 2, 3], [3, 1, 2], [2, 3, 1]][Int(n % 3)]
            var g = Poker(namen: ["A", "B", "C"], haende: nil, saat: n), k = 0
            while g.ende == nil, k < 20_000 {
                XCTAssertEqual(g.spieler.reduce(0) { $0 + $1.chips } + (g.phase == .bieten ? g.topf : 0), 3000)
                let t = g.entscheidung(stufe: st[g.dran])
                XCTAssertTrue(g.tu(t), "\(t)")
                k += 1
            }
            siege[st[g.ende!] - 1] += 1
            haende.append(g.hand)
            XCTAssertEqual(try JSONDecoder().decode(Poker.self, from: JSONEncoder().encode(g)), g)
        }
        print("Runden Poker", siege, "Hände", haende)
        XCTAssertGreaterThan(siege[2], siege[0])
    }
}

final class LehrstundenTests: XCTestCase {
    static func alle() throws -> [Lehrstunde] {
        let o = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "../../../Content/lektionen").standardizedFileURL
        return try FileManager.default.contentsOfDirectory(at: o, includingPropertiesForKeys: nil).filter { $0.pathExtension == "txt" }.flatMap { try Lehrstunde.lies(String(contentsOf: $0, encoding: .utf8)) }
    }

    func testAlleLektionen() throws {
        let l = try Self.alle()
        XCTAssertGreaterThan(l.count, 60)
        XCTAssertEqual(Set(l.map(\.id)).count, l.count)
        XCTAssertEqual(Set(l.map(\.kasten)), Set(Spielkasten.alle.map(\.id)))
        for x in l { for s in x.schritte { XCTAssertEqual(Set(s.steine.map(\.id)).count, s.steine.count, x.id) } }
    }

    func testTippen() throws {
        let l = try XCTUnwrap(Self.alle().first { $0.id == "gabel" })
        let s = try XCTUnwrap(l.schritte.first { $0.aufgabe != nil })
        guard case let .tippe(z, _, _) = s.aufgabe else { return XCTFail("keine Tippaufgabe") }
        let f6 = try XCTUnwrap(Lehrstunde.punkt("f6", auf: .schach)), g6 = try XCTUnwrap(Lehrstunde.punkt("g6", auf: .schach))
        XCTAssertTrue(l.trifft(f6.x, f6.y, z))
        XCTAssertFalse(l.trifft(g6.x, g6.y, z))
    }
}

final class AnredeTests: XCTestCase {
    /// Spielt Partien und prüft, dass jeder Satz über „Du“ ein bekanntes Verb hat.
    func testAlleSaetze() {
        var alle = Set<String>()
        for n in 0..<6 as Range<UInt64> {
            var a = Immobilien(namen: ["Du", "Slimely", "Glibbi"], runden: 60, saat: n), b = Siedler(namen: ["Du", "Slimely", "Glibbi"], ziel: 10, saat: n), k = 0
            while a.ende == nil, k < 4000 { a.tu(a.entscheidung(stufe: 1 + Int(n % 2), proben: 1)); alle.formUnion(a.meldungen.suffix(6)); k += 1 }
            k = 0
            while b.ende == nil, k < 4000 { b.tu(b.entscheidung(stufe: 2)); alle.formUnion(b.meldungen.suffix(6)); k += 1 }
        }
        for m in alle where m.contains("Du") {
            let w = m.components(separatedBy: " ")
            if w[0] == "Du" { XCTAssertNotNil(Anrede.tun[w[1]], m) }
        }
        let fertig = Set(alle.filter { $0.contains("Du") }.map { Anrede.du($0).filter { !$0.isNumber } }).sorted()
        if ProcessInfo.processInfo.environment["SAETZE"] != nil { fertig.forEach { print("Runden", $0) } }
        XCTAssertEqual(Anrede.du("Slimely nimmt Du eine Karte weg."), "Slimely nimmt dir eine Karte weg.")
        XCTAssertEqual(Anrede.du("Du und Glibbi tauschen."), "Du und Glibbi tauscht.")
        XCTAssertEqual(Anrede.du("Glibbi zahlt 40 Miete an Du."), "Glibbi zahlt 40 Miete an dich.")
    }
}
