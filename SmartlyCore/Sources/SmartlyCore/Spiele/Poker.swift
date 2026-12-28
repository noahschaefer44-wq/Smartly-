import Foundation

/// Karte 0 bis 51: Wert mal vier plus Farbe. Wert 0 ist die Zwei, 12 das Ass.
public struct Spielkarte: Codable, Hashable, Sendable {
    public let nr: Int
    public init(_ nr: Int) { self.nr = nr }
    public var wert: Int { nr / 4 }
    public var farbe: Int { nr % 4 }
    public var zeichen: String { ["2", "3", "4", "5", "6", "7", "8", "9", "10", "B", "D", "K", "A"][wert] }
    public static let farben = ["Kreuz", "Karo", "Herz", "Pik"]
    public var name: String { Self.farben[farbe] + " " + (wert < 9 ? zeichen : ["Bube", "Dame", "König", "Ass"][wert - 9]) }
    /// Für Lektionen: „Ah“ ist das Herz-Ass, Farben c d h s
    public init?(_ t: String) {
        guard let f = t.last.flatMap({ "cdhs".firstIndex(of: $0) }), let w = ["2", "3", "4", "5", "6", "7", "8", "9", "T", "J", "Q", "K", "A"].firstIndex(of: String(t.dropLast())) else { return nil }
        nr = w * 4 + "cdhs".distance(from: "cdhs".startIndex, to: f)
    }
}

/// Beste fünf aus bis zu sieben Karten als eine Zahl, größer ist besser.
public enum Pokerblatt {
    public static let namen = ["Hohe Karte", "Ein Paar", "Zwei Paare", "Drilling", "Straße", "Flush", "Full House", "Vierling", "Straight Flush"]

    public static func wert(_ k: [Spielkarte]) -> Int {
        var zahl = [Int](repeating: 0, count: 13), farbe = [0, 0, 0, 0], masken = [0, 0, 0, 0], alle = 0
        for c in k { zahl[c.wert] += 1; farbe[c.farbe] += 1; masken[c.farbe] |= 1 << c.wert; alle |= 1 << c.wert }
        func strasse(_ m: Int) -> Int? {
            for h in stride(from: 12, through: 4, by: -1) where (m >> (h - 4)) & 31 == 31 { return h }
            // Ass unten: A 2 3 4 5
            return m & 0b1_0000_0000_1111 == 0b1_0000_0000_1111 ? 3 : nil
        }
        func fertig(_ art: Int, _ w: [Int]) -> Int {
            var n = art
            for i in 0..<5 { n = n * 13 + (i < w.count ? w[i] : 0) }
            return n
        }
        func hoechste(_ m: Int, _ n: Int, ohne: [Int] = []) -> [Int] { Array((0..<13).reversed().filter { m >> $0 & 1 == 1 && !ohne.contains($0) }.prefix(n)) }
        let f = farbe.firstIndex { $0 >= 5 }
        if let f, let h = strasse(masken[f]) { return fertig(8, [h]) }
        let vier = zahl.lastIndex(of: 4)
        if let vier { return fertig(7, [vier] + hoechste(alle, 1, ohne: [vier])) }
        let drei = (0..<13).reversed().filter { zahl[$0] == 3 }, zwei = (0..<13).reversed().filter { zahl[$0] == 2 }
        if let d = drei.first, let p = (Array(drei.dropFirst()) + zwei).max() { return fertig(6, [d, p]) }
        if let f { return fertig(5, hoechste(masken[f], 5)) }
        if let h = strasse(alle) { return fertig(4, [h]) }
        if let d = drei.first { return fertig(3, [d] + hoechste(alle, 2, ohne: [d])) }
        if zwei.count > 1 { return fertig(2, [zwei[0], zwei[1]] + hoechste(alle, 1, ohne: [zwei[0], zwei[1]])) }
        if let p = zwei.first { return fertig(1, [p] + hoechste(alle, 3, ohne: [p])) }
        return fertig(0, hoechste(alle, 5))
    }
    public static func art(_ wert: Int) -> Int { wert / 371_293 }
    public static func name(_ k: [Spielkarte]) -> String { namen[art(wert(k))] }

    /// Anteil am Topf, den diese Karten gegen zufällige Gegner im Schnitt holen
    public static func chance(_ meine: [Spielkarte], tisch: [Spielkarte], gegner: Int, proben: Int, zufall z: inout some RandomNumberGenerator) -> Double {
        let weg = Set((meine + tisch).map(\.nr))
        var rest = (0..<52).filter { !weg.contains($0) }.map { Spielkarte($0) }
        let braucht = 5 - tisch.count + 2 * gegner
        var summe = 0.0
        for _ in 0..<proben {
            for i in 0..<braucht { rest.swapAt(i, Int.random(in: i..<rest.count, using: &z)) }
            let brett = tisch + rest[0..<(5 - tisch.count)]
            let ich = wert(meine + brett)
            var gleich = 1, verloren = false
            for g in 0..<gegner {
                let o = 5 - tisch.count + 2 * g
                let w = wert([rest[o], rest[o + 1]] + brett)
                if w > ich { verloren = true; break }
                if w == ich { gleich += 1 }
            }
            if !verloren { summe += 1 / Double(gleich) }
        }
        return summe / Double(max(1, proben))
    }
}

/// Texas Hold’em um Spielchips. Es geht nie um Geld.
public struct Poker: Codable, Equatable, Sendable {
    public struct Spieler: Codable, Equatable, Sendable {
        public var name: String, chips: Int, karten: [Spielkarte] = []
        /// In dieser Setzrunde und in der ganzen Hand gesetzt
        public var einsatz = 0, gesamt = 0
        public var raus = false, zuletzt = ""
        public var allin: Bool { chips == 0 && gesamt > 0 && !raus }
    }
    public struct Gewinn: Codable, Equatable, Sendable { public let wer: Int, chips: Int, blatt: String }
    public enum Phase: Codable, Equatable, Sendable { case bieten, aufgedeckt([Gewinn], offen: Bool), ende(Int) }
    public enum Tat: Codable, Equatable, Sendable { case passen, mitgehen, erhoehe(Int), weiter }

    public private(set) var spieler: [Spieler]
    public private(set) var tisch: [Spielkarte] = []
    public private(set) var phase = Phase.bieten
    public private(set) var geber = 0
    public private(set) var dran = 0
    public private(set) var hand = 0
    public private(set) var blind = 10
    /// nil: bis einer alles hat
    public let haende: Int?
    private var stapel: [Spielkarte] = []
    private var sprung = 20
    private var offen: [Int] = []
    private var saat: UInt64

    public init(namen: [String], chips: Int = 1000, haende: Int?, saat: UInt64 = .random(in: 0 ... .max)) {
        spieler = namen.map { Spieler(name: $0, chips: chips) }
        self.haende = haende
        self.saat = saat
        geber = namen.count - 1
        gib()
    }

    public var topf: Int { spieler.reduce(0) { $0 + $1.gesamt } }
    public var hoechster: Int { spieler.map(\.einsatz).max() ?? 0 }
    public var zuZahlen: Int { min(spieler[dran].chips, hoechster - spieler[dran].einsatz) }
    /// Kleinste und größte erlaubte Erhöhung, nil wenn man nur mitgehen kann
    public var spanne: ClosedRange<Int>? {
        let s = spieler[dran], alles = s.einsatz + s.chips
        guard phase == .bieten, alles > hoechster, spieler.indices.contains(where: { $0 != dran && imSpiel($0) && spieler[$0].chips > 0 }) else { return nil }
        return min(alles, hoechster + sprung)...alles
    }
    public var ende: Int? { if case let .ende(w) = phase { w } else { nil } }
    public func imSpiel(_ p: Int) -> Bool { !spieler[p].raus && !spieler[p].karten.isEmpty }
    public var aktive: [Int] { spieler.indices.filter { imSpiel($0) } }

    private mutating func zufall() -> Zufall { var z = Zufall(saat); saat = z.next(); return z }

    private mutating func gib() {
        hand += 1
        // Alle acht Hände steigen die Blinds, sonst zieht es sich.
        blind = [10, 20, 30, 50, 80, 120, 200, 300, 500][min(8, (hand - 1) / 8)]
        var z = zufall()
        stapel = (0..<52).map { Spielkarte($0) }.shuffled(using: &z)
        tisch = []
        for p in spieler.indices {
            spieler[p].karten = spieler[p].chips > 0 ? [stapel.removeLast(), stapel.removeLast()] : []
            (spieler[p].einsatz, spieler[p].gesamt, spieler[p].raus, spieler[p].zuletzt) = (0, 0, false, "")
        }
        geber = danach(geber) { !spieler[$0].karten.isEmpty }
        let zuzweit = aktive.count == 2
        let klein = zuzweit ? geber : danach(geber) { imSpiel($0) }, gross = danach(klein) { imSpiel($0) }
        setze(klein, blind / 2)
        setze(gross, blind)
        spieler[klein].zuletzt = "Kleiner Blind"
        spieler[gross].zuletzt = "Großer Blind"
        sprung = blind
        phase = .bieten
        offen = reihe(ab: gross)
        weiterBieten()
    }

    private func danach(_ p: Int, _ passt: (Int) -> Bool) -> Int {
        var i = p
        for _ in spieler { i = (i + 1) % spieler.count; if passt(i) { return i } }
        return p
    }
    /// Alle, die noch setzen können, in Sitzfolge nach p. p selbst kommt zuletzt.
    private func reihe(ab p: Int) -> [Int] { (1...spieler.count).map { (p + $0) % spieler.count }.filter { imSpiel($0) && spieler[$0].chips > 0 } }

    private mutating func setze(_ p: Int, _ n: Int) {
        let x = min(n, spieler[p].chips)
        spieler[p].chips -= x
        spieler[p].einsatz += x
        spieler[p].gesamt += x
    }

    public func darf(_ t: Tat) -> Bool {
        switch t {
        case .passen, .mitgehen: phase == .bieten
        case let .erhoehe(n): spanne?.contains(n) ?? false
        case .weiter: if case .aufgedeckt = phase { true } else { false }
        }
    }

    @discardableResult public mutating func tu(_ t: Tat) -> Bool {
        guard darf(t) else { return false }
        let p = dran
        switch t {
        case .passen:
            spieler[p].raus = true
            spieler[p].zuletzt = "Passt"
            offen.removeFirst()
        case .mitgehen:
            let n = zuZahlen
            setze(p, n)
            spieler[p].zuletzt = n == 0 ? "Schiebt" : spieler[p].chips == 0 ? "All-in" : "Geht mit"
            offen.removeFirst()
        case let .erhoehe(n):
            sprung = max(sprung, n - hoechster)
            let erste = hoechster == 0
            setze(p, n - spieler[p].einsatz)
            spieler[p].zuletzt = spieler[p].chips == 0 ? "All-in mit \(n)" : erste ? "Setzt \(n)" : "Erhöht auf \(n)"
            offen = reihe(ab: p).filter { $0 != p }
        case .weiter:
            let uebrig = spieler.indices.filter { spieler[$0].chips > 0 }
            if uebrig.count == 1 || haende.map({ hand >= $0 }) ?? false { phase = .ende(uebrig.max { spieler[$0].chips < spieler[$1].chips }!) } else { gib() }
            return true
        }
        weiterBieten()
        return true
    }

    private mutating func weiterBieten() {
        if aktive.count == 1 { zahleAus(offen: false); return }
        // Wer schon alles Nötige gesetzt hat und allein übrig ist, muss nicht mehr gefragt werden.
        if offen.count == 1, spieler[offen[0]].einsatz == hoechster, reihe(ab: 0).count == 1 { offen = [] }
        if let n = offen.first { dran = n; return }
        while tisch.count < 5 {
            for _ in 0..<(tisch.isEmpty ? 3 : 1) { tisch.append(stapel.removeLast()) }
            for p in spieler.indices { spieler[p].einsatz = 0; if !spieler[p].raus, spieler[p].chips > 0 { spieler[p].zuletzt = "" } }
            sprung = blind
            let r = reihe(ab: geber)
            if r.count > 1 { offen = r; dran = r[0]; return }
        }
        zahleAus(offen: true)
    }

    /// Haupttopf und Nebentöpfe: Jeder kann von jedem höchstens so viel gewinnen, wie er selbst gesetzt hat.
    private mutating func zahleAus(offen zeigen: Bool) {
        var holt = [Int](repeating: 0, count: spieler.count), bis = 0
        let werte = Dictionary(uniqueKeysWithValues: aktive.map { ($0, zeigen ? Pokerblatt.wert(spieler[$0].karten + tisch) : 0) })
        for stufe in Set(aktive.map { spieler[$0].gesamt }).sorted() {
            let topf = spieler.reduce(0) { $0 + max(0, min($1.gesamt, stufe) - bis) }
            let dabei = aktive.filter { spieler[$0].gesamt >= stufe }, best = dabei.map { werte[$0]! }.max()!
            let sieger = dabei.filter { werte[$0] == best }
            for (i, s) in sieger.enumerated() { holt[s] += topf / sieger.count + (i < topf % sieger.count ? 1 : 0) }
            bis = stufe
        }
        // Was Ausgestiegene über dem höchsten Einsatz liegen haben, geht an den Ersten.
        let rest = topf - holt.reduce(0, +)
        if rest > 0, let s = holt.indices.max(by: { holt[$0] < holt[$1] }) { holt[s] += rest }
        for p in spieler.indices { spieler[p].chips += holt[p] }
        phase = .aufgedeckt(holt.indices.filter { holt[$0] > 0 }.map { Gewinn(wer: $0, chips: holt[$0], blatt: zeigen ? Pokerblatt.namen[Pokerblatt.art(werte[$0]!)] : "") }, offen: zeigen)
    }

    // MARK: Slimely entscheidet

    /// Gewinnchance dessen, der dran ist, und was er dafür mindestens bräuchte
    public func lage(von p: Int, proben: Int) -> (chance: Double, noetig: Double) {
        var z = Zufall(saat ^ 0xABCD)
        let c = Pokerblatt.chance(spieler[p].karten, tisch: tisch, gegner: max(1, aktive.count - 1), proben: proben, zufall: &z)
        let n = min(spieler[p].chips, hoechster - spieler[p].einsatz)
        return (c, n == 0 ? 0 : Double(n) / Double(topf + n))
    }

    public func entscheidung(stufe: Int) -> Tat {
        guard phase == .bieten else { return .weiter }
        var z = Zufall(saat &+ UInt64(dran * 31 + tisch.count * 7 + topf))
        let w = Double.random(in: 0..<1, using: &z), (c, n) = lage(von: dran, proben: [60, 200, 500][stufe - 1])
        // Gegen eine Erhöhung ist die Hand des anderen besser als zufällig.
        let druck = hoechster > blind ? min(0.12, Double(zuZahlen) / Double(max(1, topf)) * 0.16) : 0
        let e = c - (stufe == 1 ? 0 : druck), fair = 1 / Double(max(2, aktive.count))
        func auf(_ anteil: Double) -> Tat {
            guard let s = spanne else { return .mitgehen }
            let ziel = hoechster + max(sprung, Int(Double(topf + zuZahlen) * anteil) / 5 * 5)
            // Fast alles gesetzt ist so gut wie alles.
            return .erhoehe(ziel * 10 >= s.upperBound * 8 ? s.upperBound : max(s.lowerBound, ziel))
        }
        switch stufe {
        case 1:
            // Geht viel zu oft mit und erhöht nur mit sehr guten Karten.
            if e > 0.8, w < 0.6 { return auf(0.5) }
            return zuZahlen == 0 || e > n * 0.8 || w < 0.2 && zuZahlen < spieler[dran].chips / 4 ? .mitgehen : .passen
        case 2:
            if e > fair + 0.27, w < 0.75 { return auf(0.6) }
            if zuZahlen == 0 { return e > fair + 0.12 && w < 0.4 ? auf(0.5) : .mitgehen }
            return e > n + 0.03 ? .mitgehen : .passen
        default:
            if e > fair + 0.3 { return w < 0.85 ? auf(w < 0.3 ? 1 : 0.7) : .mitgehen }
            if e > fair + 0.15, hoechster <= blind || tisch.count == 3 && zuZahlen == 0 { return w < 0.7 ? auf(0.6) : .mitgehen }
            // Bluff: selten, gegen wenige und nur solange es billig ist
            if zuZahlen == 0, aktive.count <= 3, tisch.count >= 3, e < fair - 0.1, w < 0.22 { return auf(0.65) }
            if zuZahlen == 0 { return .mitgehen }
            return e > n + (tisch.count == 5 ? 0.04 : 0) ? .mitgehen : .passen
        }
    }
}
