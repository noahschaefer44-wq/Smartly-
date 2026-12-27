import XCTest
@testable import SmartlyCore

final class ArchivTests: XCTestCase {
    /// Kleines Archiv ohne Kompression, gleicher Aufbau wie das echte.
    static func archiv() throws -> Archiv {
        let o = FileManager.default.temporaryDirectory.appendingPathComponent("wissen-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: o, withIntermediateDirectories: true)
        let artikel = [
            #"{"t":"VW Golf I","s":[["Hersteller","VW"],["Klasse","Kompaktklasse"]],"b":[[0,0,3,250,130,"Golf_&_Co.svg.png","Golf"]],"x":[["p","Der VW Golf I ist ein Kompaktwagen. Er löste den Käfer ab."],["b",0],["h",1,"Geschichte"],["p","Der Golf kam 1974 auf den Markt und rettete das Unternehmen nach schwierigen Jahren vor dem Aus."],["h",1,"Kritik"],["p","Bemängelt wurde der schlechte Rostschutz der ersten Jahrgänge, der viele Autos früh auf den Schrott brachte."],["h",1,"Technik"],["l",["Frontantrieb","quer eingebauter Motor"]],["t",[["Motor","PS"],["1.6","75"]]]],"v":[1],"k":"","w":{"laenge":3.705,"hoehe":1.395,"kw":81,"gewicht":780}}"#,
            #"{"t":"Mercedes-Benz A-Klasse","s":[["Klasse","Kompaktklasse"]],"b":[],"x":[["p","Text."]],"v":[],"k":"","w":{"laenge":4.419,"hoehe":1.44,"kw":80}}"#,
            #"{"t":"Rudolf Diesel","s":[],"b":[],"x":[["p","Text."]],"v":[],"k":"","w":{}}"#,
        ]
        var texte = Data(), zeilen: [String] = []
        let kopf = [("VW Golf I", "Kompaktwagen", "0", "1974", "", "0", "DEU", "", "", "900"), ("Mercedes-Benz A-Klasse", "", "1", "1997", "", "0", "DEU", "48371", "10898", "800"),
                    ("Rudolf Diesel", "Ingenieur", "2", "1858", "1913", "1", "DEU", "", "", "700")]
        for (a, k) in zip(artikel, kopf) {
            let d = Data(a.utf8)
            zeilen.append([k.0, k.1, k.2, k.3, k.4, k.5, k.6, k.7, k.8, k.9, "0", "\(texte.count)", "\(d.count)", "0", "0", "3"].joined(separator: "\t"))
            texte.append(d)
        }
        try texte.write(to: o.appendingPathComponent("texte.bin"))
        try Data("abc".utf8).write(to: o.appendingPathComponent("bilder-0.bin"))
        try Data(zeilen.joined(separator: "\n").utf8).write(to: o.appendingPathComponent("register.tsv"))
        try Data(#"{"stand":"2026-12","pakete":1,"eigene":{"t:a-klasse":1},"ranglisten":[],"rubriken":[{"id":0,"bereich":"autos","titel":"VW","marke":true,"anzahl":1},{"id":1,"bereich":"autos","titel":"Mercedes","marke":true,"anzahl":1},{"id":2,"bereich":"technik","titel":"Forscher","marke":false,"anzahl":1}]}"#.utf8)
            .write(to: o.appendingPathComponent("beiwerk.json"))
        return try Archiv(ordner: o) { $0 }
    }

    func testRegisterUndArtikel() throws {
        let a = try Self.archiv()
        XCTAssertEqual(a.koepfe.count, 3)
        XCTAssertEqual(a.koepfe[1].breite, 48.371)
        XCTAssertNil(a.koepfe[0].breite)
        let g = try XCTUnwrap(a.artikel(0))
        XCTAssertEqual(g.bausteine.count, 9)
        XCTAssertEqual(a.bild(g.bilder[0].ort), Data("abc".utf8))
        XCTAssertEqual(g.bilder[0].herkunft?.absoluteString, "https://de.wikipedia.org/wiki/Datei:Golf_%26_Co.svg")
        XCTAssertEqual(a.nummer(eigen: "t:a-klasse"), 1)
        XCTAssertEqual(a.eigenes(zu: 1), "t:a-klasse")
        XCTAssertNil(a.artikel(99))
    }

    func testPaketKommtSpaeter() throws {
        let t = FileManager.default.temporaryDirectory.appendingPathComponent("p-\(UUID().uuidString)"), app = t.appendingPathComponent("a"), nach = t.appendingPathComponent("b")
        for o in [app, nach] { try FileManager.default.createDirectory(at: o, withIntermediateDirectories: true) }
        let p = Pakete(anzahl: 2, orte: [app, nach])
        XCTAssertNil(p.paket(1))
        try Data("x".utf8).write(to: nach.appendingPathComponent("bilder-1.bin"))
        XCTAssertEqual(p.paket(1), Data("x".utf8), "ohne Neustart nutzbar")
        XCTAssertNil(p.paket(2))
    }

    func testFrageVerraetNichts() {
        func k(_ t: String, _ u: String) throws -> Seitenkopf { try XCTUnwrap(Archiv.register(Data([t, u, "0", "", "", "0", "", "", "", "900", "0", "0", "1", "", "", ""].joined(separator: "\t").utf8)).first) }
        XCTAssertTrue(try Archiv.fragbar(k("Pablo Escobar", "Kolumbianischer Drogenbaron und Schmuggler")))
        XCTAssertFalse(try Archiv.fragbar(k("Aufstand der Gruppe Wagner", "Meuterei der Söldnertruppe Wagner im Juni 2023")))
        XCTAssertFalse(try Archiv.fragbar(k("Mafia", "Kurz")))
    }

    func testSuche() throws {
        let a = try Self.archiv()
        XCTAssertEqual(a.suche("golf").map(\.nr), [0])
        XCTAssertEqual(a.suche("Klasse merc").map(\.nr), [1])
        XCTAssertEqual(a.suche("DIESEL").map(\.nr), [2])
        XCTAssertTrue(a.suche("zz").isEmpty)
        XCTAssertTrue(a.suche("i").isEmpty, "Ein Buchstabe trifft fast alles")
    }

    func testStufenUndKritik() throws {
        let g = try XCTUnwrap(Self.archiv().artikel(0))
        XCTAssertEqual(g.auswahl(.einstieg).count, 1)
        XCTAssertEqual(g.auswahl(.mittel).filter { if case .titel = $0 { true } else { false } }.count, 2)
        XCTAssertEqual(g.auswahl(.profi), g.bausteine)
        XCTAssertEqual(g.kritik.count, 1)
        XCTAssertEqual(Artikel.kuerze("Das war es. Danach kam am 3. Mai noch viel mehr Text.", auf: 32), "Das war es.")
    }

    func testZeitUndLand() throws {
        let a = try Self.archiv()
        XCTAssertEqual(a.imJahr(1913).gestorben.map(\.nr), [2])
        XCTAssertEqual(a.imJahr(1858).geboren.map(\.nr), [2])
        XCTAssertEqual(a.imJahr(1974).geschehen.map(\.nr), [0])
        XCTAssertTrue(a.imJahr(1500).leer)
        XCTAssertEqual(a.imLand("DEU").count, 3)
        XCTAssertEqual(a.orte(["autos"]).map(\.nr), [1])
    }

    func testVergleich() throws {
        let a = try Self.archiv()
        let v = Vergleich(try XCTUnwrap(a.artikel(0)), try XCTUnwrap(a.artikel(1)))
        XCTAssertEqual(v.masse?.links.0, 3.705)
        XCTAssertEqual(v.zeilen.first { $0.was == "Leistung" }?.links, "110 PS")
        XCTAssertEqual(v.zeilen.first { $0.was == "Länge" }?.groesser, 1)
        XCTAssertEqual(v.zeilen.last?.was, "Klasse")
    }

    func testZahlen() {
        XCTAssertEqual(Zahlen.schreibe(83_500_000), "83,5 Mio.")
        XCTAssertEqual(Zahlen.schreibe(12345), "12.345")
        XCTAssertEqual(Zahlen.schreibe(1780), "1780")
        XCTAssertEqual(Zahlen.schreibe(4.419), "4,42")
    }

    func testEcke() {
        let w = Seitenwissen(titel: "Kreatin", absaetze: ["Kreatin ist ein Stoff, den der Körper selbst herstellt.", "Für gesunde Nieren gilt Kreatin in üblichen Mengen als unbedenklich.", "Es zieht Wasser in den Muskel, deshalb steigt das Gewicht."], kritik: ["Nicht jeder spricht darauf an."])
        XCTAssertEqual(w.passend("Ist das schlecht für die Niere?").first, "Für gesunde Nieren gilt Kreatin in üblichen Mengen als unbedenklich.")
        var g = Eckgespraech(wissen: w)
        g.sage("Warum steigt das Gewicht?")
        XCTAssertTrue(g.ohneKI().contains("Wasser"))
        XCTAssertTrue(g.eingabe.contains("Wasser"))
        g.modus = .gegenseite
        XCTAssertEqual(g.ohneKI(), "Nicht jeder spricht darauf an.")
        let lang = Seitenwissen(titel: "X", absaetze: (0..<80).map { "Absatz \($0) über Gewicht und Muskel. " + String(repeating: "Noch ein Satz dazu. ", count: 40) }, kritik: Array(repeating: String(repeating: "Kritik ist wichtig. ", count: 50), count: 6))
        for m in Eckmodus.allCases {
            var e = Eckgespraech(wissen: lang, modus: m)
            for _ in 0..<10 { e.sage(String(repeating: "Gewicht und Muskel ", count: 60)); e.antwortet(String(repeating: "Antwort. ", count: 100)) }
            e.sage("Gewicht?")
            XCTAssertLessThan(Debattentext.tokenSchaetzung(e.anweisung + e.eingabe) + Eckgespraech.maxAntwortToken, 4_096)
        }
    }

    func testMythen() {
        var z = Zufall(1)
        var r = Mythenrunde((0..<20).map { .init(id: "\($0)", aussage: "a", wahr: $0 % 2 == 0, erklaerung: "", bereich: "") }, zufall: &z)
        while let k = r.aktuelle { r.antworte(k.wahr) }
        XCTAssertEqual(r.richtig, 12)
    }

    func testVorlesetext() {
        XCTAssertEqual(Vorlesetext.text("Citroëns DS", aussprache: ["Citroën": "Zitroän"]), "Zitroäns DS")
        XCTAssertTrue(Vorlesetext.text("Er hat 80 kW und wiegt 780 kg.").contains("achtzig Kilowatt"))
        XCTAssertTrue(Vorlesetext.text("44 v. Chr.").contains("vor Christus"))
        XCTAssertTrue(Vorlesetext.stuecke(String(repeating: "Ein Satz mit Inhalt. ", count: 60)).allSatisfy { $0.count <= 240 })
    }
}
