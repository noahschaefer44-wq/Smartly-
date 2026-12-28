import Foundation

/// Spiel für zwei, bei dem beide alles sehen. +1 fängt an, −1 zieht nach.
public protocol Zugspiel: Codable, Equatable, Sendable {
    associatedtype Zug: Codable, Hashable, Sendable
    var dran: Int { get }
    func zuege() -> [Zug]
    mutating func ziehe(_ z: Zug)
    /// nil: läuft noch. 0: unentschieden. Sonst, wer gewonnen hat.
    var ergebnis: Int? { get }
    /// Wie gut die Stellung für +1 aussieht
    func wert() -> Int
    /// Grobe Güte eines Zugs, damit die Suche früh die guten ansieht
    func rang(_ z: Zug) -> Int
}

/// Slimelys Kopf für alle Brettspiele: Er rechnet Züge voraus, bis die Zeit um ist.
public enum Vordenker {
    /// stufe 1 bis 3. Leicht sieht wenig und verschenkt manchmal einen Zug.
    public static func zug<S: Zugspiel>(_ s: S, stufe: Int, zufall: UInt64 = .random(in: 0 ... .max)) -> S.Zug? {
        var z = Zufall(zufall)
        let alle = s.zuege()
        guard alle.count > 1 else { return alle.first }
        if stufe == 1, Int.random(in: 0..<100, using: &z) < 22 { return alle.randomElement(using: &z) }
        var beste = alle.shuffled(using: &z)
        let schluss = Date.now.addingTimeInterval([0.25, 0.7, 1.6][max(0, min(2, stufe - 1))])
        let tiefe = [2, 5, 24][max(0, min(2, stufe - 1))]
        for t in 1...tiefe {
            var suche = Suche<S>(schluss: schluss)
            guard let l = suche.wurzel(s, beste, t) else { break }
            beste = l.map { $0.zug }
            // Gewinn oder Niederlage ist sicher, weiter rechnen ändert nichts.
            if abs(l[0].wert) > 90_000 { break }
        }
        return beste.first
    }

    /// Alle Züge mit ihrer Bewertung aus Sicht dessen, der dran ist. Für Tipps und Lektionen.
    public static func bewertet<S: Zugspiel>(_ s: S, tiefe: Int) -> [(zug: S.Zug, wert: Int)] {
        var suche = Suche<S>(schluss: .distantFuture)
        return suche.wurzel(s, s.zuege(), tiefe) ?? []
    }

    private struct Suche<S: Zugspiel> {
        let schluss: Date
        var knoten = 0
        var aus = false

        mutating func wurzel(_ s: S, _ zuege: [S.Zug], _ tiefe: Int) -> [(zug: S.Zug, wert: Int)]? {
            var l: [(zug: S.Zug, wert: Int)] = [], a = -1_000_000
            for z in zuege {
                var n = s
                n.ziehe(z)
                // Nur der beste Wert muss genau sein, etwas Luft hält gleich gute Züge auseinander.
                let w = -tiefer(n, tiefe - 1, -1_000_000, -a + 1)
                if aus { return nil }
                a = max(a, w)
                l.append((z, w))
            }
            return l.enumerated().sorted { a, b in a.element.wert != b.element.wert ? a.element.wert > b.element.wert : a.offset < b.offset }.map { $0.element }
        }

        private mutating func tiefer(_ s: S, _ t: Int, _ a: Int, _ b: Int) -> Int {
            knoten += 1
            if knoten & 511 == 0, Date.now > schluss { aus = true }
            if aus { return 0 }
            if let e = s.ergebnis { return e == 0 ? 0 : e == s.dran ? 100_000 + t : -100_000 - t }
            if t <= 0 { return s.wert() * s.dran }
            var a = a, beste = -1_000_000
            for z in s.zuege().map({ ($0, s.rang($0)) }).sorted(by: { $0.1 > $1.1 }) {
                var n = s
                n.ziehe(z.0)
                let w = -tiefer(n, t - 1, -b, -a)
                if aus { return 0 }
                beste = max(beste, w)
                a = max(a, w)
                if a >= b { break }
            }
            return beste
        }
    }
}

// MARK: Vier gewinnt

public struct VierGewinnt: Zugspiel {
    public static let breite = 7, hoehe = 6
    /// Zeile 0 ist unten.
    public private(set) var felder = [Int8](repeating: 0, count: 42)
    public private(set) var dran = 1
    public private(set) var letzter: Int?
    public private(set) var reihe: [Int] = []
    private var steine = 0
    public init() {}

    static let reihen: [[Int]] = {
        var l: [[Int]] = []
        for y in 0..<6 { for x in 0..<7 { for (dx, dy) in [(1, 0), (0, 1), (1, 1), (1, -1)] where (0..<7).contains(x + 3 * dx) && (0..<6).contains(y + 3 * dy) {
            l.append((0..<4).map { (y + $0 * dy) * 7 + x + $0 * dx })
        } } }
        return l
    }()
    static let durch: [[Int]] = (0..<42).map { f in reihen.indices.filter { reihen[$0].contains(f) } }

    public func zuege() -> [Int] { ergebnis != nil ? [] : (0..<7).filter { felder[35 + $0] == 0 } }
    public func landet(_ spalte: Int) -> Int? { (0..<6).map { $0 * 7 + spalte }.first { felder[$0] == 0 } }
    public mutating func ziehe(_ z: Int) {
        guard let f = landet(z) else { return }
        felder[f] = Int8(dran)
        letzter = f
        steine += 1
        reihe = Self.durch[f].map { Self.reihen[$0] }.first { $0.allSatisfy { felder[$0] == Int8(dran) } } ?? []
        dran = -dran
    }
    public var ergebnis: Int? { reihe.isEmpty ? (steine == 42 ? 0 : nil) : -dran }
    public func rang(_ z: Int) -> Int { 3 - abs(3 - z) }
    public func wert() -> Int {
        var w = 0
        for r in Self.reihen {
            var a = 0, b = 0
            for f in r { if felder[f] > 0 { a += 1 } else if felder[f] < 0 { b += 1 } }
            if b == 0, a > 0 { w += [0, 1, 6, 30][min(3, a)] } else if a == 0, b > 0 { w -= [0, 1, 6, 30][min(3, b)] }
        }
        for y in 0..<6 { w += Int(felder[y * 7 + 3]) * 4 }
        return w
    }
    /// Stellung für Lektionen, von oben nach unten: x für +1, o für −1
    public init(_ bild: [String], dran: Int) {
        for (i, z) in bild.enumerated() { for (x, c) in z.enumerated() where x < 7 && c != "." { felder[(5 - i) * 7 + x] = c == "x" ? 1 : -1; steine += 1 } }
        self.dran = dran
    }
}

// MARK: Mühle

public struct Muehle: Zugspiel {
    public struct Zug: Codable, Hashable, Sendable {
        public let von: Int?, nach: Int, nimmt: Int?
        public init(von: Int?, nach: Int, nimmt: Int?) { self.von = von; self.nach = nach; self.nimmt = nimmt }
    }
    /// Lage der 24 Punkte auf einem Raster von 0 bis 6, von außen nach innen, je Ring im Uhrzeigersinn ab oben links
    public static let punkte: [(x: Int, y: Int)] = {
        var l: [(x: Int, y: Int)] = []
        for r in 0..<3 {
            let e = 6 - r
            l += [(x: r, y: r), (x: 3, y: r), (x: e, y: r), (x: e, y: 3), (x: e, y: e), (x: 3, y: e), (x: r, y: e), (x: r, y: 3)]
        }
        return l
    }()
    public static let muehlen: [[Int]] = {
        var l: [[Int]] = []
        for r in [0, 8, 16] { l += [[r, r + 1, r + 2], [r + 2, r + 3, r + 4], [r + 4, r + 5, r + 6], [r + 6, r + 7, r]] }
        for k in [1, 3, 5, 7] { l.append([k, k + 8, k + 16]) }
        return l
    }()
    public static let nachbarn: [[Int]] = (0..<24).map { p in
        let r = p / 8, k = p % 8
        var l: [Int] = [r * 8 + (k + 1) % 8, r * 8 + (k + 7) % 8]
        if k % 2 == 1 { if r > 0 { l.append(p - 8) }; if r < 2 { l.append(p + 8) } }
        return l
    }
    static let durch: [[[Int]]] = (0..<24).map { p in muehlen.filter { $0.contains(p) } }

    public private(set) var felder = [Int8](repeating: 0, count: 24)
    public private(set) var dran = 1
    /// Noch nicht gesetzte Steine
    public private(set) var hand = [9, 9]
    public private(set) var letzter: Zug?
    private var ohneSchlag = 0
    public init() {}
    public init(felder: [Int8], dran: Int, hand: [Int] = [0, 0]) { self.felder = felder; self.dran = dran; self.hand = hand }

    private func platz(_ s: Int) -> Int { s > 0 ? 0 : 1 }
    public func anzahl(_ s: Int) -> Int { felder.count { $0 == Int8(s) } }
    public func setzt(_ s: Int) -> Bool { hand[platz(s)] > 0 }
    public func springt(_ s: Int) -> Bool { !setzt(s) && anzahl(s) == 3 }
    public func istMuehle(_ p: Int) -> Bool { felder[p] != 0 && Self.durch[p].contains { $0.allSatisfy { felder[$0] == felder[p] } } }

    /// Steine, die man wegnehmen darf. In Mühlen nur, wenn es keine anderen gibt.
    public func nehmbar(von s: Int) -> [Int] {
        let alle = (0..<24).filter { felder[$0] == Int8(-s) }, frei = alle.filter { !istMuehle($0) }
        return frei.isEmpty ? alle : frei
    }

    public func wege() -> [(von: Int?, nach: Int)] {
        let leer = (0..<24).filter { felder[$0] == 0 }
        if setzt(dran) { return leer.map { (nil, $0) } }
        let meine = (0..<24).filter { felder[$0] == Int8(dran) }
        if meine.count == 3 { return meine.flatMap { v in leer.map { (v, $0) } } }
        return meine.flatMap { v in Self.nachbarn[v].filter { felder[$0] == 0 }.map { (v, $0) } }
    }
    public func schliesst(_ von: Int?, _ nach: Int) -> Bool { Self.durch[nach].contains { $0.allSatisfy { $0 == nach || ($0 != von && felder[$0] == Int8(dran)) } } }

    public func zuege() -> [Zug] {
        guard !verloren, ohneSchlag < 100 else { return [] }
        let beute = nehmbar(von: dran)
        return wege().flatMap { w -> [Zug] in schliesst(w.von, w.nach) && !beute.isEmpty ? beute.map { Zug(von: w.von, nach: w.nach, nimmt: $0) } : [Zug(von: w.von, nach: w.nach, nimmt: nil)] }
    }
    public mutating func ziehe(_ z: Zug) {
        if let v = z.von { felder[v] = 0 } else { hand[platz(dran)] -= 1 }
        felder[z.nach] = Int8(dran)
        if let n = z.nimmt { felder[n] = 0 }
        ohneSchlag = z.nimmt != nil || z.von == nil ? 0 : ohneSchlag + 1
        letzter = z
        dran = -dran
    }
    private var verloren: Bool { !setzt(dran) && (anzahl(dran) < 3 || wege().isEmpty) }
    public var ergebnis: Int? { verloren ? -dran : ohneSchlag >= 100 ? 0 : nil }
    public func rang(_ z: Zug) -> Int { (z.nimmt == nil ? 0 : 20) + Self.nachbarn[z.nach].count }
    public func wert() -> Int {
        var w = (anzahl(1) + hand[0] - anzahl(-1) - hand[1]) * 60
        for m in Self.muehlen {
            var a = 0, b = 0
            for f in m { if felder[f] > 0 { a += 1 } else if felder[f] < 0 { b += 1 } }
            if b == 0 { w += [0, 1, 9, 16][a] } else if a == 0 { w -= [0, 1, 9, 16][b] }
        }
        for p in 0..<24 where felder[p] != 0 { w += Int(felder[p]) * Self.nachbarn[p].count { felder[$0] == 0 } * 2 }
        return w
    }
}

// MARK: Dame

/// Deutsche Regeln: Schlagzwang, Steine schlagen nur vorwärts, die Dame fliegt über freie Felder.
public struct Dame: Zugspiel {
    public struct Zug: Codable, Hashable, Sendable {
        /// Alle Felder des Wegs, bei Mehrfachschlag mehrere
        public let weg: [Int], schlaegt: [Int]
        public init(weg: [Int], schlaegt: [Int]) { self.weg = weg; self.schlaegt = schlaegt }
        public var von: Int { weg[0] }
        public var nach: Int { weg[weg.count - 1] }
    }
    /// 1 Stein, 2 Dame, minus für den Zweiten. Feld 0 ist oben links, +1 spielt von unten nach oben.
    public private(set) var felder = [Int8](repeating: 0, count: 64)
    public private(set) var dran = 1
    public private(set) var letzter: Zug?
    private var ruhig = 0

    public init() {
        for f in 0..<64 where Self.dunkel(f) { if f < 24 { felder[f] = -1 } else if f >= 40 { felder[f] = 1 } }
    }
    /// Lektionen: w/W Stein und Dame für +1, s/S für −1
    public init(_ bild: [String], dran: Int) {
        for (y, z) in bild.enumerated() { for (x, c) in z.enumerated() { felder[y * 8 + x] = ["w": 1, "W": 2, "s": -1, "S": -2][c] ?? 0 } }
        self.dran = dran
    }
    public static func dunkel(_ f: Int) -> Bool { (f / 8 + f % 8) % 2 == 1 }
    private static func schritt(_ f: Int, _ dx: Int, _ dy: Int) -> Int? {
        let x = f % 8 + dx, y = f / 8 + dy
        return (0..<8).contains(x) && (0..<8).contains(y) ? y * 8 + x : nil
    }

    private func schlaege(_ b: [Int8], _ f: Int, _ stein: Int8, _ weg: [Int], _ weg2: [Int]) -> [Zug] {
        var aus: [Zug] = []
        let vor = stein > 0 ? -1 : 1
        for (dx, dy) in [(-1, -1), (1, -1), (-1, 1), (1, 1)] where abs(stein) == 2 || dy == vor {
            var p = Self.schritt(f, dx, dy)
            if abs(stein) == 2 { while let q = p, b[q] == 0 { p = Self.schritt(q, dx, dy) } }
            guard let opfer = p, b[opfer] * stein < 0, !weg2.contains(opfer) else { continue }
            var ziel = Self.schritt(opfer, dx, dy)
            while let z = ziel, b[z] == 0 {
                var n = b
                n[opfer] = 0
                let mehr = schlaege(n, z, stein, weg + [z], weg2 + [opfer])
                aus += mehr.isEmpty ? [Zug(weg: weg + [z], schlaegt: weg2 + [opfer])] : mehr
                if abs(stein) == 1 { break }
                ziel = Self.schritt(z, dx, dy)
            }
        }
        return aus
    }

    public func zuege() -> [Zug] {
        guard ruhig < 60 else { return [] }
        let meine = (0..<64).filter { Int(felder[$0]) * dran > 0 }
        let s = meine.flatMap { f -> [Zug] in var b = felder; b[f] = 0; return schlaege(b, f, felder[f], [f], []) }
        if !s.isEmpty { return s }
        return meine.flatMap { f -> [Zug] in
            let stein = felder[f], vor = stein > 0 ? -1 : 1
            return [(-1, -1), (1, -1), (-1, 1), (1, 1)].filter { abs(stein) == 2 || $0.1 == vor }.flatMap { d -> [Zug] in
                var l: [Zug] = [], p = Self.schritt(f, d.0, d.1)
                while let q = p, felder[q] == 0 { l.append(.init(weg: [f, q], schlaegt: [])); if abs(stein) == 1 { break }; p = Self.schritt(q, d.0, d.1) }
                return l
            }
        }
    }
    public mutating func ziehe(_ z: Zug) {
        var stein = felder[z.von]
        ruhig = abs(stein) == 2 && z.schlaegt.isEmpty ? ruhig + 1 : 0
        felder[z.von] = 0
        for f in z.schlaegt { felder[f] = 0 }
        if stein == 1, z.nach < 8 { stein = 2 } else if stein == -1, z.nach >= 56 { stein = -2 }
        felder[z.nach] = stein
        letzter = z
        dran = -dran
    }
    public var ergebnis: Int? { ruhig >= 60 ? 0 : zuege().isEmpty ? -dran : nil }
    public func rang(_ z: Zug) -> Int { z.schlaegt.count * 10 }
    public func wert() -> Int {
        var w = 0
        for f in 0..<64 where felder[f] != 0 {
            let y = f / 8, x = f % 8, s = felder[f] > 0 ? 1 : -1
            if abs(felder[f]) == 2 { w += s * 330 } else {
                w += s * (100 + (s > 0 ? 7 - y : y) * 3 + ((2...5).contains(x) ? 3 : 0) + ((s > 0 && y == 7) || (s < 0 && y == 0) ? 12 : 0))
            }
        }
        return w
    }
}
