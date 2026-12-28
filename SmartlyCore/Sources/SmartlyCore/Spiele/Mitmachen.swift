import Foundation

// Fast alles in den Lektionen macht man selbst: den Zug, der gleich kommt, und den Fehler samt Folgen.

extension Lehrstunde {
    /// Was man zwischen zwei Schritten selbst tut
    public struct Griff: Sendable, Hashable {
        public let von: Marke?, nach: Marke, text: String
    }

    /// Der Unterschied zum nächsten Schritt, als Handgriff. nil: Es bewegt sich nichts, dann geht es mit „Weiter“ weiter.
    public func griff(_ nr: Int) -> Griff? {
        guard schritte.indices.contains(nr + 1), schritte[nr].aufgabe == nil else { return nil }
        let a = schritte[nr].steine, b = schritte[nr + 1].steine
        func m(_ s: Stein) -> Marke { .init(x: s.x, y: s.y, farbe: "gruen", feld: s.id, b: s.b, h: max(s.h, 4)) }
        for s in b {
            guard let v = a.first(where: { $0.id == s.id }), hypot(v.x - s.x, v.y - s.y) > 0.6 else { continue }
            return .init(von: m(v), nach: m(s), text: zieht(s))
        }
        // Bei einer ganz neuen Stellung gibt es nichts anzufassen.
        let gleich = Set(a.map(\.id)).intersection(b.map(\.id))
        if gleich.isEmpty, a.count > 2 { return nil }
        if let s = b.first(where: { n in n.art != .wort && !a.contains { $0.id == n.id } }) { return .init(von: nil, nach: m(s), text: setzt(s)) }
        if let s = b.first(where: { n in a.contains { $0.id == n.id && $0 != n } && n.art != .wort }) { return .init(von: nil, nach: m(s), text: aendert(s)) }
        if let s = a.first(where: { v in v.art != .wort && !b.contains { $0.id == v.id } }) { return .init(von: nil, nach: m(s), text: "Nimm weg, was leuchtet") }
        return nil
    }

    private func zieht(_ s: Stein) -> String {
        switch s.art {
        case let .schach(n):
            let name = ["", "den Bauern", "den Springer", "den Läufer", "den Turm", "die Dame", "den König"][Int(abs(n))]
            return n > 0 ? "Zieh \(name) dorthin" : "Schwarz antwortet. Zieh \(name)"
        case .dame, .koenigin, .scheibe: return s.farbe == "orange" ? "Zieh deinen Stein dorthin" : "Slimely ist dran. Zieh seinen Stein"
        case .slime: return "Schieb die Figur weiter"
        case .truppe: return s.farbe == "rot" ? "Lass den Gegner marschieren" : "Schick sie dorthin"
        case .nebel: return "Versetz den Nebel"
        default: return "Schieb es dorthin"
        }
    }
    private func setzt(_ s: Stein) -> String {
        switch s.art {
        case .haus: "Bau hier"
        case .siedlung, .stadt: "Bau die Siedlung"
        case .strasse: "Bau die Straße"
        case .spielkarte, .rueckseite: "Deck die Karte auf"
        case .wuerfel: "Wirf den Würfel"
        case .scheibe where brett == .vier: "Wirf den Stein ein"
        case .scheibe, .dame, .koenigin: "Setz den Stein"
        case .schach: "Stell die Figur hin"
        default: "Tippe auf den Punkt"
        }
    }
    private func aendert(_ s: Stein) -> String {
        switch s.art { case .stadt: "Bau sie zur Stadt aus"; case .haus: "Bau weiter"; case .spielkarte, .rueckseite: "Dreh die Karten um"; case .wuerfel: "Würfle"; default: "Tippe darauf" }
    }

    // MARK: Folgen

    /// Was ein falscher Tipp aufs Brett auslöst. Geschriebene Folgen gehen vor, sonst rechnet das Spiel es aus.
    public func folge(_ nr: Int, x: Double, y: Double) -> Folge? {
        let s = schritte[nr]
        if let f = s.folgen[0] { return f }
        switch brett {
        case .schach: return schachfolge(nr, x, y)
        case .vier: return vierfolge(s, x)
        case .siedler: return inselfolge(s, x, y)
        case .immo: return feldfolge(s, x, y)
        default: return nil
        }
    }

    private static func feld(_ x: Double, _ y: Double) -> Int { min(7, max(0, Int(y / 12.5))) * 8 + min(7, max(0, Int(x / 12.5))) }
    private static func mitte(_ f: Int) -> (x: Double, y: Double) { ((Double(f % 8) + 0.5) * 12.5, (Double(f / 8) + 0.5) * 12.5) }

    private func schachfolge(_ nr: Int, _ x: Double, _ y: Double) -> Folge? {
        guard schritte.indices.contains(nr + 1) else { return nil }
        let a = schritte[nr].steine, ziel = Self.feld(x, y)
        // Die Figur, die im nächsten Schritt zieht, ist gemeint.
        guard let ich = a.first(where: { v in schritte[nr + 1].steine.contains { $0.id == v.id && ($0.x != v.x || $0.y != v.y) } }) else { return nil }
        var fen = ""
        for r in 0..<8 {
            var leer = 0
            for c in 0..<8 {
                let f = r * 8 + c
                if let t = a.first(where: { Self.feld($0.x, $0.y) == f }), case let .schach(n) = t.art {
                    if leer > 0 { fen += "\(leer)"; leer = 0 }
                    let z = Array("pnbrqk")[Int(abs(n)) - 1]
                    fen += n > 0 ? z.uppercased() : String(z)
                } else { leer += 1 }
            }
            if leer > 0 { fen += "\(leer)" }
            if r < 7 { fen += "/" }
        }
        guard var g = Schachspiel(fen: fen + " w - - 0 1") else { return nil }
        let von = Self.feld(ich.x, ich.y)
        guard let zug = g.zuege(von: von).first(where: { $0.nach == ziel }) else {
            return Folge(satz: "Dorthin darf diese Figur nicht ziehen.", bilder: [a])
        }
        func nach(_ l: [Stein], _ v: Int, _ n: Int) -> [Stein] {
            var l = l.filter { Self.feld($0.x, $0.y) != n }
            if let i = l.firstIndex(where: { Self.feld($0.x, $0.y) == v }) { let q = Self.mitte(n); (l[i].x, l[i].y) = (q.x, q.y) }
            return l
        }
        g.ziehe(zug)
        let eins = nach(a, von, ziel)
        var z = Zufall(UInt64(ziel) + 7)
        guard let zurueck = g.antwort(stufe: 2, zufall: &z) else { return Folge(satz: "Das geht, trifft aber nicht, was wir wollten.", bilder: [eins]) }
        let schlaegt = g.felder[zurueck.nach] > 0
        return Folge(satz: schlaegt ? "Dann schlägt Schwarz deine Figur, und du stehst mit leeren Händen da." : "Dann bringt Schwarz sich in Sicherheit. Die Chance ist weg.", bilder: [eins, nach(eins, zurueck.von, zurueck.nach)])
    }

    private func vierfolge(_ s: Schritt, _ x: Double) -> Folge? {
        var bild = Array(repeating: Array(repeating: Character("."), count: 7), count: 6)
        for t in s.steine { bild[min(5, max(0, Int(t.y / (86.0 / 6))))][min(6, max(0, Int(t.x / (100.0 / 7))))] = t.farbe == "orange" ? "x" : "o" }
        var g = VierGewinnt(bild.map { String($0) }, dran: 1)
        let spalte = min(6, max(0, Int(x / (100.0 / 7))))
        guard let f = g.landet(spalte) else { return Folge(satz: "Diese Spalte ist voll.", bilder: [s.steine]) }
        func stein(_ f: Int, _ farbe: String) -> Stein { Stein(id: "folge\(f)", art: .scheibe, x: (Double(f % 7) + 0.5) * 100 / 7, y: (5.5 - Double(f / 7)) * 86 / 6, b: 12, h: 12, farbe: farbe) }
        g.ziehe(spalte)
        let eins = s.steine + [stein(f, "orange")]
        guard let z = Vordenker.zug(g, stufe: 2, zufall: 5), let h = g.landet(z) else { return Folge(satz: "Das bringt dir hier noch nichts.", bilder: [eins]) }
        g.ziehe(z)
        return Folge(satz: g.ergebnis == -1 ? "Dann wirft Blau hier ein und hat vier. Vorbei." : "Dann macht Blau genau die Stelle zu, die du gebraucht hättest.", bilder: [eins, eins + [stein(h, "blau")]])
    }

    private func inselfolge(_ s: Schritt, _ x: Double, _ y: Double) -> Folge? {
        guard case let .tippe(z, _, _) = s.aufgabe, let art = z.first?.feld.first else { return nil }
        let g = Siedler(namen: ["A", "B"], ziel: 10, saat: insel)
        func weit(_ p: (x: Double, y: Double)) -> Double { let q = Siedler.platz(p); return hypot(q.x - x, q.y - y) }
        if art == "h" {
            guard let h = Siedler.hexe.indices.min(by: { weit(Siedler.hexe[$0]) < weit(Siedler.hexe[$1]) }) else { return nil }
            let q = Siedler.platz(Siedler.hexe[h])
            var l = s.steine
            if let i = l.firstIndex(where: { $0.art == .nebel }) { (l[i].x, l[i].y) = (q.x, q.y) }
            let n = Siedler.hexecken[h].count { e in l.contains { t in (t.art == .siedlung || t.art == .stadt) && t.farbe == "blau" && hypot(Siedler.platz(Siedler.ecken[e]).x - t.x, Siedler.platz(Siedler.ecken[e]).y - t.y) < 1 } }
            return Folge(satz: n == 0 ? "Hier steht Blau gar nicht. Er merkt nicht einmal, dass du dran warst." : "Das ärgert Blau nur selten. Die Zahl kommt auf \(Siedler.chance(g.land[h].zahl)) von 36 Würfen.", bilder: [l])
        }
        guard let e = Siedler.ecken.indices.min(by: { weit(Siedler.ecken[$0]) < weit(Siedler.ecken[$1]) }) else { return nil }
        let q = Siedler.platz(Siedler.ecken[e])
        func gebaut(_ e: Int) -> Bool { let p = Siedler.platz(Siedler.ecken[e]); return s.steine.contains { ($0.art == .siedlung || $0.art == .stadt) && hypot($0.x - p.x, $0.y - p.y) < 1 } }
        if gebaut(e) { return Folge(satz: "Hier steht schon jemand.", bilder: [s.steine]) }
        let bilder = [s.steine + [Stein(id: "folge", art: .siedlung, x: q.x, y: q.y, b: 7, h: 7, farbe: "orange")]]
        if Siedler.eckecken[e].contains(where: gebaut) { return Folge(satz: "Zu nah. Die nächste Siedlung steht nur eine Kreuzung weiter, das ist verboten.", bilder: [s.steine]) }
        let l = Siedler.eckhexe[e].map { g.land[$0] }, n = l.reduce(0) { $0 + Siedler.chance($1.zahl) }
        let was = l.compactMap { h in h.rohstoff.map { "\($0.name) auf der \(h.zahl)" } }
        return Folge(satz: "Hier gibt es " + was.formatted() + ". Das sind \(n) Punkte" + (n >= 10 ? ", aber nicht, was gerade fehlt." : ", also selten Ernte."), bilder: bilder)
    }

    private func feldfolge(_ s: Schritt, _ x: Double, _ y: Double) -> Folge? {
        guard let f = (0..<40).first(where: { let q = Immobilien.rahmen($0); return x >= q.x && x < q.x + q.b && y >= q.y && y < q.y + q.h }) else { return nil }
        let w = (f - Immobilien.glas + 40) % 40, n = (2...12).contains(w) ? 6 - abs(7 - w) : 0
        return Folge(satz: "Das ist \(Immobilien.brett[f].name). " + (n == 0 ? "Vom Glas aus kommt man mit einem Wurf nicht hierher." : "Vom Glas aus sind es \(w) Felder, das klappt bei \(n) von 36 Würfen."), bilder: [s.steine])
    }
}
