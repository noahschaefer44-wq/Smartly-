import XCTest
@testable import SmartlyCore

final class SmartlyCoreTests: XCTestCase {
    static let content = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().appendingPathComponent("Content")
    static let i = try! Inhalte(ordner: content)
    var i: Inhalte { Self.i }
    let kal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Berlin")!; return c }()
    func tag(_ t: Int, _ h: Int = 12) -> Date { kal.date(from: DateComponents(year: 2027, month: 3, day: t, hour: h))! }

    func testInhalteOhneFehler() { XCTAssertEqual(Pruefung.fehler(i), []) }

    func testLektionenHinUndZurueck() throws {
        for v in i.vertiefungen.values { XCTAssertEqual(try JSONDecoder().decode(Vertiefung.self, from: JSONEncoder().encode(v)), v) }
    }

    func testEuropaZahlen() {
        XCTAssertEqual(i.europa.laender.filter { $0.eu != nil }.count, 27)
        XCTAssertEqual(i.europa.laender.filter { $0.euro != nil }.count, 21)
        XCTAssertEqual(i.europa.laender.filter(\.schengen).count, 29)
    }

    func testKarteTreffer() {
        XCTAssertEqual(i.europa.land(x: 480, y: 540)?.id, "DE")
        XCTAssertEqual(i.europa.land(x: 926, y: 661)?.id, "UA", "Krim")
        XCTAssertNil(i.europa.land(x: 100, y: 400), "Atlantik")
        XCTAssertFalse(i.europa.trifft("ME", x: 480, y: 540))
    }

    func testMotor() {
        XCTAssertEqual(Motorstellung(winkel: 0).kolbenY, 4.2, accuracy: 1e-9)
        XCTAssertEqual(Motorstellung(winkel: 180).kolbenY, 2.2, accuracy: 1e-9)
        for w in stride(from: 0.0, to: 720, by: 1) {
            let m = Motorstellung(winkel: w)
            XCTAssertEqual(hypot(m.hubzapfen.x, m.kolbenY - m.hubzapfen.y), 3.2, accuracy: 1e-9, "Pleuel bleibt gleich lang")
            if m.takt == .verdichten || m.takt == .arbeiten { XCTAssertEqual(m.einlassHub + m.auslassHub, 0) }
        }
        XCTAssertEqual(Motorstellung(winkel: -90).winkel, 630)
    }

    func testWiederholen() {
        var s = Lernstand()
        s.thema("bach", richtig: false, am: tag(1), kalender: kal)
        XCTAssertTrue(s.fertig.contains("bach"))
        XCTAssertTrue(s.faellig(am: tag(1)).isEmpty)
        XCTAssertEqual(s.faellig(am: tag(2)).count, 1)
        s.thema("bach", richtig: true, am: tag(2), kalender: kal)
        XCTAssertEqual(s.faellig(am: tag(5)).count, 1)
        s.thema("bach", richtig: true, am: tag(3), kalender: kal)
        XCTAssertEqual(s.faellig(am: tag(5)).count, 1, "zu früh nochmal richtig verlängert nichts")
        XCTAssertEqual(s.karten.count, 1)
        s.thema("bach", schritt: 1, richtig: true, am: tag(3), kalender: kal)
        XCTAssertEqual(s.karten.count, 2)
    }

    /// 28. März 2027 ist die Umstellung auf Sommerzeit.
    func testSerieUeberZeitumstellung() {
        var s = Lernstand()
        for t in 26...29 { s.beendet(lektion: "x\(t)", am: tag(t, 23), kalender: kal) }
        XCTAssertEqual(s.serie(am: tag(29), kalender: kal), 4)
        XCTAssertEqual(s.serie(am: tag(30), kalender: kal), 4, "heute noch offen")
        XCTAssertEqual(s.serie(am: tag(31), kalender: kal), 0)
    }

    func testAlterLernstandBleibtLesbar() throws {
        let s = try JSONDecoder().decode(Lernstand.self, from: Data(#"{"fertig":["motor-1"]}"#.utf8))
        XCTAssertEqual(s.fertig, ["motor-1"])
        XCTAssertEqual(s.faden, [])
    }

    func testGespraechsfaden() {
        var s = Lernstand()
        s.geoeffnet("a-klasse")
        s.gesprungen(von: "a-klasse", zu: "elchtest")
        s.geoeffnet("elchtest")
        s.gesprungen(von: "elchtest", zu: "schweden")
        s.geoeffnet("schweden")
        XCTAssertEqual(s.faden, ["a-klasse", "elchtest", "schweden"])
        s.fadenSpeichern(); s.fadenSpeichern()
        XCTAssertEqual(s.faeden.count, 1)
        s.geoeffnet("elchtest")
        XCTAssertEqual(s.faden, ["a-klasse", "elchtest"], "zurückgewischt")
        s.geoeffnet("bach")
        XCTAssertEqual(s.faden, ["bach"])
        XCTAssertEqual(s.spruenge, 2)
    }

    func testSprungnetz() {
        let w = i.netz.weg(von: "a-klasse", nach: "mozart")!
        XCTAssertEqual(w.first, "a-klasse"); XCTAssertEqual(w.last, "mozart")
        XCTAssertLessThanOrEqual(w.count - 1, 5, "das Beispiel aus dem Konzept")
        for (a, b) in zip(w, w.dropFirst()) {
            XCTAssertTrue(i.netz.nachbarn(a).contains { $0.id == b })
            XCTAssertTrue(i.netz.nachbarn(b).contains { $0.id == a }, "geht auch zurück")
        }
    }

    func testSprungspiel() {
        for n in 0..<50 {
            var z = Zufall(UInt64(n))
            var s = Sprungspiel.neu(i, zufall: &z)!
            XCTAssertTrue((3...5).contains(s.bester))
            for id in i.netz.weg(von: s.start, nach: s.ziel)!.dropFirst() { s.springe(zu: id, netz: i.netz) }
            XCTAssertTrue(s.geschafft)
            XCTAssertEqual(s.spruenge, s.bester)
        }
        var s = Sprungspiel(start: "a-klasse", ziel: "mozart", netz: i.netz)!
        s.springe(zu: "mozart", netz: i.netz)
        XCTAssertEqual(s.weg, ["a-klasse"], "nicht verbunden")
    }

    func testThemaDesTagesKommtErstNachAllenWieder() {
        XCTAssertEqual(i.themaDesTages(tag(3, 1), kalender: kal), i.themaDesTages(tag(3, 23), kalender: kal))
        let alle = (0..<i.themen.count).map { i.themaDesTages(kal.date(byAdding: .day, value: $0, to: tag(1))!, kalender: kal).id }
        XCTAssertEqual(Set(alle).count, i.themen.count)
    }

    func testWochenquiz() {
        let a = i.wochenquiz(tag(9), fertig: ["bach", "mozart"], kalender: kal)
        XCTAssertEqual(a.count, 10)
        XCTAssertEqual(Set(a.map(\.id)).count, 10)
        XCTAssertTrue(a.contains { $0.id == "bach" })
        XCTAssertEqual(a, i.wochenquiz(tag(11), fertig: ["bach", "mozart"], kalender: kal))
        XCTAssertNotEqual(a, i.wochenquiz(tag(16), fertig: ["bach", "mozart"], kalender: kal))
    }

    func testSuche() {
        XCTAssertEqual(i.suche("a-kl").first?.id, "a-klasse")
        XCTAssertEqual(i.suche("hakkinen").first?.id, "haekkinen", "ohne Umlaut")
        XCTAssertTrue(i.suche("mercedes").contains { $0.id == "w123" })
        XCTAssertTrue(i.suche("  ").isEmpty)
        XCTAssertTrue(i.suche("xyzzy").isEmpty)
    }

    func testAufgabenFindbar() {
        XCTAssertNotNil(i.aufgabe(lektion: "a-klasse", schritt: 4))
        XCTAssertNil(i.aufgabe(lektion: "a-klasse", schritt: 5))
        XCTAssertNotNil(i.aufgabe(lektion: "motor-1", schritt: 4))
        XCTAssertNil(i.aufgabe(lektion: "motor-1", schritt: 0), "keine Aufgabe")
    }

    func testKataloge() {
        XCTAssertGreaterThanOrEqual(i.kataloge.first { $0.id == "firmen" }!.eintraege.count, 100)
        XCTAssertEqual(i.sucheEintraege("nvidia").first?.eintrag.titel, "Nvidia")
        XCTAssertEqual(i.kataloge.first { $0.id == "filme" }!.eintraege.first { $0.titel == "Oldboy" }?.jahr, 2003)
        XCTAssertTrue(i.sucheEintraege("").isEmpty)
    }

    func testWeiterlesen() {
        XCTAssertEqual(Weiterlesen.wikipedia("H&M")?.absoluteString, "https://de.wikipedia.org/w/index.php?go=Go&search=H%26M")
        XCTAssertEqual(Weiterlesen.wikipedia("en:Atomic Habits")?.host, "en.wikipedia.org")
    }

    func testRechner() {
        XCTAssertEqual(Rechner.zinseszins(start: 100, rate: 0, prozent: 7, jahre: 10).last!, 196.72, accuracy: 0.01)
        XCTAssertEqual(Rechner.zinseszins(start: 0, rate: 100, prozent: 0, jahre: 30).last!, 36_000, accuracy: 0.01)
        let r = Rechner.rendite(preis: 300_000, kaltmiete: 750, nebenkostenProzent: 10, kostenImMonat: 200)
        XCTAssertEqual(r.brutto, 3, accuracy: 1e-9)
        XCTAssertEqual(r.netto, 2, accuracy: 1e-9)
        var z = Zufall(1)
        let e = Rechner.ziegen(runden: 100_000, zufall: &z)
        XCTAssertEqual(e.wechseln + e.bleiben, 100_000)
        XCTAssertEqual(Double(e.wechseln) / 100_000, 2 / 3.0, accuracy: 0.01)
        XCTAssertEqual(Double(Rechner.roulette(runden: 400_000, zufall: &z).last!) / 400_000, -1 / 37.0, accuracy: 0.01)
        XCTAssertEqual(Rechner.schneeball(wirbt: 6, runden: 3), [6, 36, 216])
        XCTAssertEqual(Rechner.schneeball(wirbt: 10, runden: 40).last, Int.max, "läuft nicht über")
    }

    func testBrett() {
        func ende(_ id: String) -> String { let p = i.partien.first { $0.id == id }!; return Brett(p, bis: p.zuege.count).fen }
        // Vergleichswerte aus python-chess
        XCTAssertEqual(Brett().fen, "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR")
        XCTAssertEqual(ende("opernpartie"), "1n1Rkb1r/p4ppp/4q3/4p1B1/4P3/8/PPP2PPP/2K5")
        XCTAssertEqual(ende("schaefermatt"), "r1bqkb1r/pppp1Qpp/2n2n2/4p3/2B1P3/8/PPPP1PPP/RNB1K1NR")
        var b = Brett()
        for (v, n) in [("e2", "e4"), ("a7", "a6"), ("e4", "e5"), ("d7", "d5"), ("e5", "d6")] { b.ziehe(.init(von: v, nach: n, name: "", hinweis: nil)) }
        XCTAssertEqual(b.fen, "rnbqkbnr/1pp1pppp/p2P4/8/8/8/PPPP1PPP/RNBQKBNR", "en passant")
    }

    func testDebatteKontertPassend() {
        let d = i.debatten(zu: "verbrenner")[0]
        var r = Debattenrunde(debatte: d, ich: .pro)
        r.sage("Da hängen doch viele Arbeitsplätze in der Industrie dran.")
        XCTAssertEqual(r.naechstes()?.id, "c3")
        while let a = r.naechstes() { r.antwortet(r.ohneKI(a), mit: a) }
        XCTAssertTrue(r.zuEnde)
        XCTAssertFalse(r.tipps.contains { $0.id == "p2" })
    }

    func testDebatteReagiert() {
        let d = i.debatten.first { $0.id == "tempolimit" }!
        var r = Debattenrunde(debatte: d, ich: .pro, haerte: .hart)
        r.sage("Ich bin dafür.")
        XCTAssertEqual(r.naechsterZug(), .begruendung)
        r.antwortet(r.rede(.begruendung), zug: .begruendung)
        r.sage("Weil es dann weniger Unfälle gibt, der Bremsweg ist kürzer.")
        guard case let .argument(a)? = r.naechsterZug() else { return XCTFail() }
        XCTAssertEqual(a.id, "c2")
        XCTAssertTrue(r.rede(.argument(a)).contains(a.text))
        r.antwortet(r.rede(.argument(a)), zug: .argument(a))
        r.sage("Woher weißt du das?")
        XCTAssertEqual(r.naechsterZug(), .erklaeren(a))
        r.antwortet("x", zug: .erklaeren(a))
        r.sage("Mag sein.")
        r.antwortet("x", zug: r.naechsterZug()!)
        r.sage("Ich mag Pizza.")
        XCTAssertEqual(r.naechsterZug().map { if case .ausgewichen = $0 { true } else { false } }, true)
        for _ in 0..<20 where !r.beendet { r.sage("Das Klima profitiert, weil CO2 gespart wird, und auf der Landstraße gilt das genauso."); if let z = r.naechsterZug() { r.antwortet(r.rede(z), zug: z) } }
        XCTAssertTrue(r.zuEnde && r.beendet, "endet nach dem Schlusswort")
        XCTAssertNil(r.naechsterZug())
        XCTAssertEqual(r.auswertung.punkte.count, 3)
        XCTAssertTrue(r.auswertung.staerkster?.contains("Klima") == true)
        XCTAssertTrue(r.auswertung.gefehlt.allSatisfy { $0.id != "p2" })
        let locker = { var l = Debattenrunde(debatte: d, ich: .pro, haerte: .locker); l.sage("Ja."); return l }()
        if case .argument? = locker.naechsterZug() {} else { XCTFail("locker bohrt nicht nach") }
    }

    func testAlleDebattenLaufenDurch() {
        for d in i.debatten { for s in Haltung.allCases { for h in Haerte.allCases {
            var r = Debattenrunde(debatte: d, ich: s, haerte: h), n = 0
            while !r.beendet, n < 40 { r.sage(n % 2 == 0 ? "Finde ich gut." : "Nein, weil \(d.argumente(s)[n % d.argumente(s).count].text)"); if let z = r.naechsterZug() { r.antwortet(r.rede(z), zug: z) }; n += 1 }
            XCTAssertTrue(r.beendet, d.id)
        } } }
    }

    func testErfundeneZahlen() {
        XCTAssertFalse(Debattentext.erfindetZahlen("Das sind 1.300 Fälle in 2025.", erlaubt: "2025 gab es 1300 Fälle"))
        XCTAssertTrue(Debattentext.erfindetZahlen("80 Prozent sehen das so.", erlaubt: "Viele sehen das so."))
    }

    func testStimmeOhneBlubbern() {
        let ton = (0..<22_050).map { Float(sin(Double($0) * 0.02)) * 0.4 }, x = ton + [Float](repeating: 0, count: 22_050) + ton
        for h in Schleimstimme.Hoehe.allCases {
            let y = Schleimstimme.hebe(x, h.faktor)
            XCTAssertEqual(y[Int(24_000 / h.faktor)..<Int(42_000 / h.faktor)].map { abs($0) }.max(), 0)
        }
        XCTAssertEqual(Schleimstimme.rund(3), 2)
        XCTAssertGreaterThan(Gespraechspause.geduld("Das ist schlecht, weil"), Gespraechspause.geduld("Warum denn?"))
    }

    func testJederFilmHatEinPoster() {
        for k in i.kataloge where k.hatPoster { for e in k.eintraege { XCTAssertNotNil(i.poster(zu: e.wiki), "\(k.id): \(e.titel)") } }
        for (t, a) in i.poster { XCTAssertEqual(URL(string: a)?.scheme, "https", t) }
    }

    func testMitschrift() {
        var m = Mitschrift()
        m.nimm("Ich finde das", abschnittZuEnde: false)
        m.nimm("Ich finde das gut weil es hilft", abschnittZuEnde: true)
        m.nimm("Außerdem", abschnittZuEnde: false)
        XCTAssertEqual(m.text, "Ich finde das gut weil es hilft Außerdem")
        m.laufZuEnde()
        m.nimm("Punkt.", abschnittZuEnde: false)
        XCTAssertTrue(m.text.hasSuffix("Außerdem Punkt."))
    }

    func testLangerVerlaufPasstInsBudget() {
        for d in i.debatten {
            var r = Debattenrunde(debatte: d, ich: .contra)
            for _ in 0..<40 { r.sage(String(repeating: "Das wird viel zu teuer. ", count: 30)) }
            let a = r.naechstes()!
            let t = Debattentext.tokenSchaetzung(Debattentext.anweisung(d, seite: .pro) + Debattentext.eingabe(r, argument: a))
            XCTAssertLessThan(t + Debattentext.maxAntwortToken, 4_096, d.id)
        }
    }

    func testAbzeichen() {
        var s = Lernstand()
        XCTAssertTrue(Abzeichen.alle(s, i).allSatisfy { !$0.erreicht })
        for t in i.bereiche[0].kurse.flatMap(\.themen) { s.thema(t.id, richtig: true) }
        XCTAssertTrue(Abzeichen.alle(s, i).first { $0.id == i.bereiche[0].id }!.erreicht)
    }
}
