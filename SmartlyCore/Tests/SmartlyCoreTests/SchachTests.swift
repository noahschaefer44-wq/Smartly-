import XCTest
@testable import SmartlyCore

final class SchachTests: XCTestCase {
    /// Bekannte Vergleichswerte (Perft) decken Rochade, En passant, Umwandlung und Fesselungen ab.
    func testRegeln() throws {
        XCTAssertEqual(Schachspiel().zaehle(3), 8902)
        XCTAssertEqual(try XCTUnwrap(Schachspiel(fen: "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq -")).zaehle(2), 2039)
        XCTAssertEqual(try XCTUnwrap(Schachspiel(fen: "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - -")).zaehle(3), 2812)
        XCTAssertEqual(try XCTUnwrap(Schachspiel(fen: "r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq -")).zaehle(3), 9467)
    }

    func testEnde() throws {
        var s = Schachspiel()
        for (a, b) in [("f2", "f3"), ("e7", "e5"), ("g2", "g4"), ("d8", "h4")] { XCTAssertTrue(s.ziehe(.init(Brett.feld(a)!, Brett.feld(b)!))) }
        XCTAssertEqual(s.ende, .matt(weissGewinnt: false))
        XCTAssertEqual(try XCTUnwrap(Schachspiel(fen: "7k/5Q2/6K1/8/8/8/8/8 b - -")).ende, .patt)
        XCTAssertEqual(try XCTUnwrap(Schachspiel(fen: "7k/8/6K1/8/8/8/8/7N w - -")).ende, .zuWenig)
    }

    func testGegner() throws {
        var g = SystemRandomNumberGenerator()
        let matt = try XCTUnwrap(Schachspiel(fen: "6k1/5ppp/8/8/8/8/8/K2R4 w - -"))
        for n in 1...3 { XCTAssertEqual(matt.name(try XCTUnwrap(matt.antwort(stufe: n, zufall: &g))), "Td8#") }
        let dame = try XCTUnwrap(Schachspiel(fen: "4k3/8/8/3q4/4P3/8/8/4K3 w - -"))
        XCTAssertEqual(dame.name(try XCTUnwrap(dame.antwort(stufe: 3, zufall: &g))), "exd5")
        var s = Schachspiel(), n = 0
        while s.ende == nil, n < 40 { XCTAssertTrue(s.ziehe(try XCTUnwrap(s.antwort(stufe: 1 + n % 2, zufall: &g)))); n += 1 }
    }
}
