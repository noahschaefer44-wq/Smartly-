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
}
