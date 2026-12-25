import Foundation

public enum Rechner {
    /// Guthaben am Ende jedes Jahres, Rate jeweils am Monatsende eingezahlt.
    public static func zinseszins(start: Double, rate: Double, prozent: Double, jahre: Int) -> [Double] {
        let m = pow(1 + prozent / 100, 1.0 / 12)
        var g = start
        var werte = [start]
        for _ in 0..<max(0, jahre) {
            for _ in 0..<12 { g = g * m + rate }
            werte.append(g)
        }
        return werte
    }

    /// Bruttorendite auf den Kaufpreis, Nettorendite nach Verwaltung und auf Kaufpreis samt Nebenkosten.
    public static func rendite(preis: Double, kaltmiete: Double, nebenkostenProzent: Double, kostenImMonat: Double) -> (brutto: Double, netto: Double) {
        guard preis > 0 else { return (0, 0) }
        return (kaltmiete * 12 / preis * 100,
                (kaltmiete - kostenImMonat) * 12 / (preis * (1 + nebenkostenProzent / 100)) * 100)
    }

    /// Kontostand nach jeder Runde, immer ein Euro auf Rot. 18 von 37 Feldern gewinnen.
    public static func roulette(runden: Int, zufall: inout some RandomNumberGenerator) -> [Int] {
        var stand = 0
        return (0..<runden).map { _ in
            stand += Int.random(in: 0..<37, using: &zufall) < 18 ? 1 : -1
            return stand
        }
    }

    /// Wie oft Wechseln und Bleiben beim Ziegenproblem gewinnen.
    public static func ziegen(runden: Int, zufall: inout some RandomNumberGenerator) -> (wechseln: Int, bleiben: Int) {
        var w = 0, b = 0
        for _ in 0..<runden {
            let auto = Int.random(in: 0..<3, using: &zufall), wahl = Int.random(in: 0..<3, using: &zufall)
            let offen = (0..<3).filter { $0 != auto && $0 != wahl }.randomElement(using: &zufall)!
            let neu = (0..<3).first { $0 != wahl && $0 != offen }!
            if neu == auto { w += 1 }
            if wahl == auto { b += 1 }
        }
        return (w, b)
    }

    /// Neue Leute je Runde, wenn jeder `wirbt` weitere anwirbt.
    public static func schneeball(wirbt: Int, runden: Int) -> [Int] {
        var n = 1
        return (0..<runden).map { _ in
            n = n.multipliedReportingOverflow(by: wirbt).overflow ? Int.max : n * wirbt
            return n
        }
    }
}

/// Schachpartie zum Nachspielen. Züge in Feldnamen, zum Beispiel e2e4.
public struct Partie: Codable, Hashable, Identifiable, Sendable {
    public struct Zug: Codable, Hashable, Sendable {
        public let von: String
        public let nach: String
        public let name: String
        public let hinweis: String?
    }
    public let id: String
    public let thema: String
    public let titel: String
    public let zuege: [Zug]
}

public struct Brett: Hashable, Sendable {
    /// 64 Felder ab a8, Großbuchstaben sind Weiß, leer ist nil
    public private(set) var felder: [Character?]
    public private(set) var letzter: (von: Int, nach: Int)?

    public init() {
        felder = Array("rnbqkbnrpppppppp").map { $0 } + Array(repeating: nil, count: 32) + Array("PPPPPPPPRNBQKBNR").map { $0 }
    }

    public init(_ p: Partie, bis n: Int) {
        self.init()
        for z in p.zuege.prefix(n) { ziehe(z) }
    }

    public static func feld(_ s: String) -> Int? {
        let c = Array(s.utf8)
        guard c.count == 2, (97...104).contains(c[0]), (49...56).contains(c[1]) else { return nil }
        return Int(c[0] - 97) + (7 - Int(c[1] - 49)) * 8
    }

    /// Geprüfte Züge ausführen, mit Rochade, En passant und Umwandlung in eine Dame.
    public mutating func ziehe(_ z: Partie.Zug) {
        guard let v = Self.feld(z.von), let n = Self.feld(z.nach), let f = felder[v] else { return }
        if f == "P" || f == "p", v % 8 != n % 8, felder[n] == nil { felder[v / 8 * 8 + n % 8] = nil }
        if f == "K" || f == "k", abs(v % 8 - n % 8) == 2 {
            let reihe = v / 8 * 8
            let (turm, ziel) = n % 8 == 6 ? (reihe + 7, reihe + 5) : (reihe, reihe + 3)
            felder[ziel] = felder[turm]
            felder[turm] = nil
        }
        felder[n] = f == "P" && n < 8 ? "Q" : f == "p" && n >= 56 ? "q" : f
        felder[v] = nil
        letzter = (v, n)
    }

    public var fen: String {
        (0..<8).map { r in
            var s = "", leer = 0
            for f in felder[(r * 8)..<(r * 8 + 8)] {
                if let f { if leer > 0 { s += "\(leer)"; leer = 0 }; s.append(f) } else { leer += 1 }
            }
            return leer > 0 ? s + "\(leer)" : s
        }.joined(separator: "/")
    }

    public static func == (a: Self, b: Self) -> Bool { a.felder == b.felder }
    public func hash(into h: inout Hasher) { h.combine(felder) }
}
