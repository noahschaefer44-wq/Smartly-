import Foundation

/// Ein vollständiges Schachspiel mit Regeln und einem kleinen Gegner. Feld 0 ist a8, Feld 63 ist h1.
/// Figuren: 1 Bauer, 2 Springer, 3 Läufer, 4 Turm, 5 Dame, 6 König. Weiß positiv, Schwarz negativ.
public struct Schachspiel: Hashable, Sendable {
    public struct Zug: Hashable, Sendable {
        public let von: Int
        public let nach: Int
        /// 0 oder die Figur, in die der Bauer sich verwandelt
        public let wird: Int8
        public init(_ von: Int, _ nach: Int, wird: Int8 = 0) { self.von = von; self.nach = nach; self.wird = wird }
    }
    public enum Ende: Hashable, Sendable { case matt(weissGewinnt: Bool), patt, fuenfzigZuege, wiederholung, zuWenig }

    public private(set) var felder: [Int8]
    public private(set) var weissAmZug = true
    /// Rochaderechte: 1 und 2 für Weiß kurz und lang, 4 und 8 für Schwarz
    private var rochade: UInt8 = 15
    private var enPassant = -1
    private var ruhig = 0
    private var gesehen: [Int: Int] = [:]
    public private(set) var letzter: Zug?

    public init() {
        let r: [Int8] = [4, 2, 3, 5, 6, 3, 2, 4]
        felder = r.map { -$0 } + Array(repeating: -1, count: 8) + Array(repeating: 0, count: 32) + Array(repeating: 1, count: 8) + r
        gesehen[schluessel] = 1
    }

    /// Für Tests und Aufgaben: Stellung in FEN-Schreibweise
    public init?(fen: String) {
        let t = fen.split(separator: " ").map(String.init)
        guard t.count >= 4 else { return nil }
        felder = []
        for c in t[0] where c != "/" {
            if let n = c.wholeNumberValue { felder += Array(repeating: 0, count: n); continue }
            guard let i = "pnbrqk".firstIndex(of: Character(c.lowercased())) else { return nil }
            let f = Int8("pnbrqk".distance(from: "pnbrqk".startIndex, to: i) + 1)
            felder.append(c.isUppercase ? f : -f)
        }
        guard felder.count == 64 else { return nil }
        weissAmZug = t[1] == "w"
        rochade = (t[2].contains("K") ? 1 : 0) | (t[2].contains("Q") ? 2 : 0) | (t[2].contains("k") ? 4 : 0) | (t[2].contains("q") ? 8 : 0)
        enPassant = Brett.feld(t[3]) ?? -1
        gesehen[schluessel] = 1
    }

    private var schluessel: Int { var h = Hasher(); h.combine(felder); h.combine(weissAmZug); h.combine(rochade); h.combine(enPassant); return h.finalize() }

    private static let springer = [(1, 2), (2, 1), (2, -1), (1, -2), (-1, -2), (-2, -1), (-2, 1), (-1, 2)]
    private static let gerade = [(1, 0), (-1, 0), (0, 1), (0, -1)]
    private static let schraeg = [(1, 1), (1, -1), (-1, 1), (-1, -1)]

    private func bedroht(_ feld: Int, vonWeiss: Bool) -> Bool {
        let x = feld % 8, y = feld / 8, s: Int8 = vonWeiss ? 1 : -1
        func f(_ a: Int, _ b: Int) -> Int8 { a >= 0 && a < 8 && b >= 0 && b < 8 ? felder[b * 8 + a] * s : 0 }
        let by = vonWeiss ? y + 1 : y - 1
        if f(x - 1, by) == 1 || f(x + 1, by) == 1 { return true }
        for (a, b) in Self.springer where f(x + a, y + b) == 2 { return true }
        for (g, langsam) in [(Self.gerade, Int8(4)), (Self.schraeg, Int8(3))] {
            for (a, b) in g {
                var i = x + a, j = y + b, n = 1
                while i >= 0, i < 8, j >= 0, j < 8 {
                    let k = felder[j * 8 + i] * s
                    if k == langsam || k == 5 || (k == 6 && n == 1) { return true }
                    if k != 0 { break }
                    i += a; j += b; n += 1
                }
            }
        }
        return false
    }

    public func imSchach(weiss: Bool) -> Bool {
        guard let k = felder.firstIndex(of: weiss ? 6 : -6) else { return false }
        return bedroht(k, vonWeiss: !weiss)
    }

    private func moegliche(nurSchlagen: Bool = false) -> [Zug] {
        var z: [Zug] = []
        z.reserveCapacity(48)
        let s: Int8 = weissAmZug ? 1 : -1
        for v in 0..<64 where felder[v] * s > 0 {
            let x = v % 8, y = v / 8
            func lauf(_ g: [(Int, Int)], weit: Bool) {
                for (a, b) in g {
                    var i = x + a, j = y + b
                    while i >= 0, i < 8, j >= 0, j < 8 {
                        let n = j * 8 + i, k = felder[n] * s
                        if k > 0 { break }
                        if k < 0 || !nurSchlagen { z.append(Zug(v, n)) }
                        if k < 0 || !weit { break }
                        i += a; j += b
                    }
                }
            }
            switch felder[v] * s {
            case 1:
                let r = weissAmZug ? -1 : 1, letzte = weissAmZug ? 0 : 7
                func bauer(_ n: Int) { if n / 8 == letzte { for w in [Int8(5), 4, 3, 2] { z.append(Zug(v, n, wird: w)) } } else { z.append(Zug(v, n)) } }
                let vor = v + 8 * r
                if felder[vor] == 0, !nurSchlagen || vor / 8 == letzte {
                    bauer(vor)
                    if y == (weissAmZug ? 6 : 1), felder[vor + 8 * r] == 0, !nurSchlagen { z.append(Zug(v, vor + 8 * r)) }
                }
                for a in [-1, 1] where x + a >= 0 && x + a < 8 {
                    let n = vor + a
                    if felder[n] * s < 0 || n == enPassant { bauer(n) }
                }
            case 2: lauf(Self.springer, weit: false)
            case 3: lauf(Self.schraeg, weit: true)
            case 4: lauf(Self.gerade, weit: true)
            case 5: lauf(Self.gerade + Self.schraeg, weit: true)
            default:
                lauf(Self.gerade + Self.schraeg, weit: false)
                if nurSchlagen { break }
                let heim = weissAmZug ? 60 : 4, kurz: UInt8 = weissAmZug ? 1 : 4, lang: UInt8 = weissAmZug ? 2 : 8
                guard v == heim, rochade & (kurz | lang) != 0, !bedroht(heim, vonWeiss: !weissAmZug) else { break }
                if rochade & kurz != 0, felder[heim + 1] == 0, felder[heim + 2] == 0, !bedroht(heim + 1, vonWeiss: !weissAmZug) { z.append(Zug(v, heim + 2)) }
                if rochade & lang != 0, felder[heim - 1] == 0, felder[heim - 2] == 0, felder[heim - 3] == 0, !bedroht(heim - 1, vonWeiss: !weissAmZug) { z.append(Zug(v, heim - 2)) }
            }
        }
        return z
    }

    /// Führt aus, ohne die Regeln zu prüfen
    private mutating func setze(_ z: Zug) {
        let f = felder[z.von], schlaegt = felder[z.nach] != 0, betrag = abs(f)
        if betrag == 1, z.nach == enPassant { felder[z.nach + (f > 0 ? 8 : -8)] = 0 }
        if betrag == 6, abs(z.von - z.nach) == 2 {
            let kurz = z.nach > z.von, t = kurz ? z.von + 3 : z.von - 4
            felder[kurz ? z.von + 1 : z.von - 1] = felder[t]
            felder[t] = 0
        }
        enPassant = betrag == 1 && abs(z.von - z.nach) == 16 ? (z.von + z.nach) / 2 : -1
        felder[z.nach] = z.wird != 0 ? (f > 0 ? z.wird : -z.wird) : f
        felder[z.von] = 0
        for x in [z.von, z.nach] {
            switch x {
            case 60: rochade &= ~3
            case 4: rochade &= ~12
            case 63: rochade &= ~1
            case 56: rochade &= ~2
            case 7: rochade &= ~4
            case 0: rochade &= ~8
            default: break
            }
        }
        ruhig = betrag == 1 || schlaegt ? 0 : ruhig + 1
        weissAmZug.toggle()
    }

    private func nach(_ z: Zug) -> Schachspiel? {
        var s = self
        s.setze(z)
        return s.imSchach(weiss: weissAmZug) ? nil : s
    }

    /// Alle erlaubten Züge
    public var zuege: [Zug] { moegliche().filter { nach($0) != nil } }
    public func zuege(von feld: Int) -> [Zug] { zuege.filter { $0.von == feld } }

    @discardableResult
    public mutating func ziehe(_ z: Zug) -> Bool {
        guard ende == nil, zuege.contains(z) else { return false }
        setze(z)
        letzter = z
        if ruhig == 0 { gesehen = [:] }
        gesehen[schluessel, default: 0] += 1
        return true
    }

    public var ende: Ende? {
        if zuege.isEmpty { return imSchach(weiss: weissAmZug) ? .matt(weissGewinnt: !weissAmZug) : .patt }
        if ruhig >= 100 { return .fuenfzigZuege }
        if gesehen[schluessel, default: 0] >= 3 { return .wiederholung }
        let r = felder.filter { $0 != 0 && abs($0) != 6 }
        return r.isEmpty || (r.count == 1 && [2, 3].contains(abs(r[0]))) ? .zuWenig : nil
    }

    /// Anzahl der Stellungen nach n Halbzügen, zum Prüfen der Regeln gegen bekannte Werte
    public func zaehle(_ n: Int) -> Int {
        n == 0 ? 1 : moegliche().reduce(0) { $0 + (nach($1)?.zaehle(n - 1) ?? 0) }
    }

    // MARK: Gegner

    private static let wert: [Int] = [0, 100, 320, 330, 500, 900, 0]

    /// Material und Stellung aus Sicht der Seite am Zug
    private var bewertung: Int {
        var w = 0, schwer = 0
        for f in felder where abs(f) >= 2 && abs(f) <= 5 { schwer += Self.wert[Int(abs(f))] }
        for i in 0..<64 where felder[i] != 0 {
            let f = Int(abs(felder[i])), weiss = felder[i] > 0, x = i % 8, y = weiss ? 7 - i / 8 : i / 8
            let mitte = 6 - (abs(2 * x - 7) + abs(2 * y - 7)) / 2
            var p = Self.wert[f]
            switch f {
            case 1: p += y * y * 2 + (x == 3 || x == 4 ? 6 * min(y, 4) : 0)
            case 2: p += mitte * 7
            case 3: p += mitte * 4 + (y == 0 ? -10 : 0)
            case 4: p += y == 6 ? 25 : 0
            case 5: p += mitte
            // Der König bleibt hinten, bis kaum noch Figuren da sind.
            default: p += schwer > 2600 ? -y * 25 + (x == 6 || x == 2 ? 35 : x == 3 || x == 4 ? -10 : 0) : mitte * 8
            }
            w += weiss ? p : -p
        }
        return weissAmZug ? w : -w
    }

    private func sortiert(_ z: [Zug]) -> [Zug] {
        z.map { ($0, felder[$0.nach] != 0 ? Self.wert[Int(abs(felder[$0.nach]))] * 10 - Int(abs(felder[$0.von])) : Int($0.wird)) }.sorted { $0.1 > $1.1 }.map(\.0)
    }

    private func suche(_ tiefe: Int, _ unten: Int, _ oben: Int, _ rest: inout Int, _ stopp: () -> Bool) -> Int {
        rest -= 1
        if rest < 0 || (rest & 255 == 0 && stopp()) { rest = min(rest, 0); return bewertung }
        var a = unten
        if tiefe <= 0 {
            let b = bewertung
            if b >= oben { return b }
            a = max(a, b)
            for z in sortiert(moegliche(nurSchlagen: true)) {
                guard tiefe > -6, let s = nach(z) else { continue }
                a = max(a, -s.suche(tiefe - 1, -oben, -a, &rest, stopp))
                if a >= oben { break }
            }
            return a
        }
        var einer = false
        for z in sortiert(moegliche()) {
            guard let s = nach(z) else { continue }
            einer = true
            a = max(a, -s.suche(tiefe - 1, -oben, -a, &rest, stopp))
            if a >= oben { break }
        }
        return einer ? a : imSchach(weiss: weissAmZug) ? -100_000 - tiefe : 0
    }

    /// Bester Zug für die Seite am Zug. Stufe 1 übersieht einiges, Stufe 3 rechnet drei Halbzüge plus Schlagfolgen.
    public func antwort(stufe: Int, zufall: inout some RandomNumberGenerator, stopp: () -> Bool = { false }) -> Zug? {
        var rest = stufe >= 3 ? 400_000 : 60_000, w: [(Zug, Int)] = []
        // Fast gleich gute Züge wechseln sich ab, sonst spielt der Gegner immer dieselbe Partie.
        let streuung = [0, 140, 35, 8][min(max(stufe, 1), 3)]
        for z in sortiert(zuege) {
            guard let s = nach(z) else { continue }
            if s.imSchach(weiss: s.weissAmZug), s.zuege.isEmpty { return z }
            var p = -s.suche(max(0, stufe - 1), -1_000_000, 1_000_000, &rest, stopp)
            if gesehen[s.schluessel, default: 0] > 0 { p -= 30 }
            w.append((z, p + Int.random(in: 0...streuung, using: &zufall)))
        }
        return w.max { $0.1 < $1.1 }?.0
    }

    /// Kurzschreibweise wie Sf3 oder exd5, für die Zugliste und VoiceOver
    public func name(_ z: Zug) -> String {
        let f = Int(abs(felder[z.von])), schlaegt = felder[z.nach] != 0 || (f == 1 && z.nach == enPassant)
        if f == 6, abs(z.von - z.nach) == 2 { return z.nach > z.von ? "0-0" : "0-0-0" }
        func feld(_ i: Int) -> String { String(UnicodeScalar(UInt8(97 + i % 8))) + "\(8 - i / 8)" }
        let figur = ["", "", "S", "L", "T", "D", "K"][f]
        var s = f == 1 ? (schlaegt ? String(feld(z.von).prefix(1)) : "") : figur
        let andere = f == 1 ? [] : zuege.filter { $0.nach == z.nach && $0.von != z.von && felder[$0.von] == felder[z.von] }
        if !andere.isEmpty { s += andere.contains { $0.von % 8 == z.von % 8 } ? String(feld(z.von).suffix(1)) : String(feld(z.von).prefix(1)) }
        s += (schlaegt ? "x" : "") + feld(z.nach) + (z.wird != 0 ? ["", "", "S", "L", "T", "D"][Int(z.wird)] : "")
        if let d = nach(z), d.imSchach(weiss: d.weissAmZug) { s += d.zuege.isEmpty ? "#" : "+" }
        return s
    }
}
