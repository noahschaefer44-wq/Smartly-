import Foundation

/// „Neuland“: Siedlungen auf einer Insel aus Sechsecken bauen, Rohstoffe tauschen, Punkte sammeln.
public struct Siedler: Codable, Equatable, Sendable {
    public enum Rohstoff: Int, Codable, CaseIterable, Sendable {
        case holz, lehm, wolle, korn, erz
        public var name: String { ["Holz", "Lehm", "Wolle", "Korn", "Erz"][rawValue] }
    }
    public enum Karte: Int, Codable, CaseIterable, Sendable {
        case waechter, punkt, strassen, erfindung, monopol
        public var name: String { ["Wächter", "Siegpunkt", "Zwei Straßen", "Erfindung", "Alles davon"][rawValue] }
        public var text: String {
            ["Versetze den Nebel und nimm jemandem eine Karte.", "Zählt sofort einen Punkt.", "Baue zwei Straßen umsonst.", "Nimm dir zwei Rohstoffe deiner Wahl.", "Alle geben dir ihren ganzen Vorrat einer Sorte."][rawValue]
        }
    }

    // MARK: Brett

    /// Mittelpunkte, ein Sechseck hat die Kantenlänge 1.
    public static let hexe: [(x: Double, y: Double)] = {
        var l: [(x: Double, y: Double)] = []
        for r in -2...2 { for q in max(-2, -2 - r)...min(2, 2 - r) { l.append((x: 3.0.squareRoot() * (Double(q) + Double(r) / 2), y: 1.5 * Double(r))) } }
        return l
    }()
    private static let netz: (ecken: [(x: Double, y: Double)], kanten: [[Int]], hexecken: [[Int]]) = {
        var ecken: [(x: Double, y: Double)] = [], kanten: [[Int]] = [], hexecken: [[Int]] = []
        for h in hexe {
            var l: [Int] = []
            for i in 0..<6 {
                let w = (Double(i) * 60 - 30) * .pi / 180
                let p = (x: h.x + cos(w), y: h.y + sin(w))
                if let j = ecken.firstIndex(where: { hypot($0.x - p.x, $0.y - p.y) < 0.01 }) { l.append(j) } else { l.append(ecken.count); ecken.append(p) }
            }
            hexecken.append(l)
            for i in 0..<6 { let k = [l[i], l[(i + 1) % 6]].sorted(); if !kanten.contains(k) { kanten.append(k) } }
        }
        return (ecken, kanten, hexecken)
    }()
    public static let ecken = netz.ecken
    public static let kanten = netz.kanten
    public static let hexecken = netz.hexecken
    public static let eckhexe: [[Int]] = ecken.indices.map { e in hexe.indices.filter { hexecken[$0].contains(e) } }
    public static let eckkanten: [[Int]] = ecken.indices.map { e in kanten.indices.filter { kanten[$0].contains(e) } }
    public static let eckecken: [[Int]] = ecken.indices.map { e in eckkanten[e].map { kanten[$0][0] == e ? kanten[$0][1] : kanten[$0][0] } }
    public static let nachbarhexe: [[Int]] = hexe.indices.map { a in hexe.indices.filter { $0 != a && hypot(hexe[$0].x - hexe[a].x, hexe[$0].y - hexe[a].y) < 1.8 } }
    /// Neun Häfen rund um die Insel, im Uhrzeigersinn
    public static let hafenkanten: [Int] = {
        let kueste = kanten.indices.filter { k in hexecken.count { Set(kanten[k]).isSubset(of: $0) } == 1 }
        func w(_ k: Int) -> Double { let a = ecken[kanten[k][0]], b = ecken[kanten[k][1]]; return atan2(a.y + b.y, a.x + b.x) }
        let s = kueste.sorted { w($0) < w($1) }
        return [0, 3, 7, 10, 13, 17, 20, 23, 27].map { s[$0] }
    }()

    public struct Land: Codable, Equatable, Sendable { public let rohstoff: Rohstoff?, zahl: Int }
    public struct Bau: Codable, Equatable, Sendable { public var wem: Int, stadt = false }
    public struct Spieler: Codable, Equatable, Sendable {
        public var name: String, karten = [0, 0, 0, 0, 0], hand = [0, 0, 0, 0, 0]
        /// In diesem Zug gekaufte Karten darf man noch nicht ausspielen.
        public var frisch = [0, 0, 0, 0, 0], waechter = 0
        public var anzahl: Int { karten.reduce(0, +) }
    }
    public struct Angebot: Codable, Equatable, Sendable {
        public var von: Int, gibt: [Int], will: [Int]
        public init(von: Int, gibt: [Int], will: [Int]) { self.von = von; self.gibt = gibt; self.will = will }
    }
    public enum Phase: Codable, Equatable, Sendable {
        /// Zu Beginn: Siedlung, dann Straße an dieser Ecke
        case setzen, setzeStrasse(Int), wuerfeln, abwerfen([Int]), raeuber(danach: Bool), stehlen([Int], danach: Bool), bauen, handel(Angebot, fragt: [Int]), ende(Int)
    }
    public enum Tat: Codable, Equatable, Sendable {
        case siedlung(Int), strasse(Int), stadt(Int), kaufeKarte, wuerfeln, wirfAb([Int]), raeuber(Int), stiehl(Int)
        case spiele(Karte, [Int]), bank(gibt: Int, will: Int), handel(Angebot), antworte(Bool), weiter
    }
    public static let kosten: [String: [Int]] = ["strasse": [1, 1, 0, 0, 0], "siedlung": [1, 1, 1, 1, 0], "stadt": [0, 0, 0, 2, 3], "karte": [0, 0, 1, 1, 1]]
    private static let kStrasse = [1, 1, 0, 0, 0], kSiedlung = [1, 1, 1, 1, 0], kStadt = [0, 0, 0, 2, 3], kKarte = [0, 0, 1, 1, 1]
    /// Punkte unter der Zahl: auf wie vielen von 36 Würfen sie kommt
    public static func chance(_ zahl: Int) -> Int { zahl == 0 ? 0 : 6 - abs(7 - zahl) }

    public private(set) var land: [Land]
    /// nil: 3 zu 1 für alles, sonst 2 zu 1 für diese Sorte
    public private(set) var haefen: [Rohstoff?]
    public private(set) var spieler: [Spieler]
    public private(set) var bauten = [Bau?](repeating: nil, count: 54)
    public private(set) var strassen = [Int?](repeating: nil, count: 72)
    public private(set) var bank = [19, 19, 19, 19, 19]
    public private(set) var nebel: Int
    public private(set) var dran = 0
    public private(set) var phase = Phase.setzen
    public private(set) var wurf: [Int] = []
    public private(set) var runde = 1
    public private(set) var laengste: Int?
    public private(set) var groessteWache: Int?
    public private(set) var meldungen: [String] = []
    public let ziel: Int
    private var stapel: [Karte]
    private var gelegt = 0, gespielt = false, freieStrassen = 0
    private var gefragt = 0
    private var saat: UInt64
    private var still = false

    public init(namen: [String], ziel: Int, saat: UInt64 = .random(in: 0 ... .max)) {
        var z = Zufall(saat)
        spieler = namen.map { Spieler(name: $0) }
        self.ziel = ziel
        var sorten: [Rohstoff?] = [nil]
        for (r, n) in [(Rohstoff.holz, 4), (.wolle, 4), (.korn, 4), (.lehm, 3), (.erz, 3)] { for _ in 0..<n { sorten.append(r) } }
        let zahlen = [2, 3, 3, 4, 4, 5, 5, 6, 6, 8, 8, 9, 9, 10, 10, 11, 11, 12]
        // So lange mischen, bis keine 6 und 8 nebeneinander liegen.
        var l: [Land]
        repeat {
            var n = zahlen.shuffled(using: &z)
            l = sorten.shuffled(using: &z).map { Land(rohstoff: $0, zahl: $0 == nil ? 0 : n.removeLast()) }
        } while l.indices.contains(where: { i in [6, 8].contains(l[i].zahl) && Self.nachbarhexe[i].contains { [6, 8].contains(l[$0].zahl) } })
        land = l
        nebel = l.firstIndex { $0.rohstoff == nil }!
        let h: [Rohstoff?] = [nil, nil, nil, nil, .holz, .lehm, .wolle, .korn, .erz]
        haefen = h.shuffled(using: &z)
        var k: [Karte] = [.strassen, .strassen, .erfindung, .erfindung, .monopol, .monopol]
        for _ in 0..<14 { k.append(.waechter) }
        for _ in 0..<5 { k.append(.punkt) }
        stapel = k.shuffled(using: &z)
        self.saat = z.next()
    }

    public var amZug: Int {
        switch phase {
        case let .abwerfen(l): l[0]
        case let .handel(_, f): f[0]
        default: dran
        }
    }
    public var ende: Int? { if case let .ende(w) = phase { w } else { nil } }
    public var kartenUebrig: Int { stapel.count }
    public var freieWege: Int { freieStrassen }

    public func punkte(_ p: Int, offen: Bool = false) -> Int {
        var n = 0
        for b in bauten { if let b, b.wem == p { n += b.stadt ? 2 : 1 } }
        if laengste == p { n += 2 }
        if groessteWache == p { n += 2 }
        return n + (offen ? 0 : spieler[p].hand[Karte.punkt.rawValue])
    }

    // MARK: Was geht

    private static func reicht(_ k: [Int], _ v: [Int]) -> Bool { for i in 0..<5 where v[i] < k[i] { return false }; return true }
    private func abstand(_ e: Int) -> Bool { bauten[e] == nil && !Self.eckecken[e].contains { bauten[$0] != nil } }
    private func angebunden(_ e: Int, _ p: Int) -> Bool { Self.eckkanten[e].contains { strassen[$0] == p } }

    public func strassenplatz(_ k: Int, _ p: Int) -> Bool {
        guard strassen[k] == nil else { return false }
        return Self.kanten[k].contains { e in bauten[e]?.wem == p || (bauten[e] == nil && Self.eckkanten[e].contains { strassen[$0] == p }) }
    }
    public func tauschkurs(_ p: Int, _ r: Int) -> Int {
        var k = 4
        for (i, h) in Self.hafenkanten.enumerated() where Self.kanten[h].contains(where: { bauten[$0]?.wem == p }) {
            if haefen[i] == nil { k = min(k, 3) } else if haefen[i]!.rawValue == r { k = 2 }
        }
        return k
    }

    public func darf(_ t: Tat) -> Bool {
        let ich = spieler[dran]
        func zahl(stadt: Bool) -> Int { bauten.count { $0?.wem == dran && $0!.stadt == stadt } }
        switch t {
        case let .siedlung(e):
            if phase == .setzen { return abstand(e) }
            return phase == .bauen && Self.reicht(Self.kSiedlung, ich.karten) && abstand(e) && angebunden(e, dran) && zahl(stadt: false) < 5
        case let .strasse(k):
            if case let .setzeStrasse(e) = phase { return strassen[k] == nil && Self.kanten[k].contains(e) }
            return phase == .bauen && (freieStrassen > 0 || Self.reicht(Self.kStrasse, ich.karten)) && strassenplatz(k, dran) && strassen.count { $0 == dran } < 15
        case let .stadt(e): return phase == .bauen && Self.reicht(Self.kStadt, ich.karten) && bauten[e]?.wem == dran && !bauten[e]!.stadt && zahl(stadt: true) < 4
        case .kaufeKarte: return phase == .bauen && !stapel.isEmpty && Self.reicht(Self.kKarte, ich.karten)
        case .wuerfeln: return phase == .wuerfeln
        case let .wirfAb(l):
            guard case let .abwerfen(w) = phase, l.count == 5 else { return false }
            return l.reduce(0, +) == spieler[w[0]].anzahl / 2 && Self.reicht(l, spieler[w[0]].karten) && l.allSatisfy { $0 >= 0 }
        case let .raeuber(h): if case .raeuber = phase { return h != nebel && land.indices.contains(h) } else { return false }
        case let .stiehl(p): if case let .stehlen(l, _) = phase { return l.contains(p) } else { return false }
        case let .spiele(k, w):
            guard phase == .bauen || phase == .wuerfeln, !gespielt, k != .punkt, ich.hand[k.rawValue] > ich.frisch[k.rawValue] else { return false }
            switch k {
            case .erfindung: return phase == .bauen && w.count == 2 && w.allSatisfy { (0..<5).contains($0) } && bank[w[0]] > 0 && bank[w[1]] > (w[0] == w[1] ? 1 : 0)
            case .monopol: return phase == .bauen && w.count == 1 && (0..<5).contains(w[0])
            case .strassen: return phase == .bauen && Self.kanten.indices.contains { strassenplatz($0, dran) } && strassen.count { $0 == dran } < 15
            default: return true
            }
        case let .bank(g, w): return phase == .bauen && g != w && ich.karten[g] >= tauschkurs(dran, g) && bank[w] > 0
        case let .handel(a):
            return phase == .bauen && a.von == dran && a.gibt.reduce(0, +) > 0 && a.will.reduce(0, +) > 0 && Self.reicht(a.gibt, ich.karten)
                && !(0..<5).contains { a.gibt[$0] > 0 && a.will[$0] > 0 } && spieler.indices.contains { $0 != dran && Self.reicht(a.will, spieler[$0].karten) }
        case let .antworte(ja):
            guard case let .handel(a, f) = phase else { return false }
            return !ja || Self.reicht(a.will, spieler[f[0]].karten)
        case .weiter: return phase == .bauen
        }
    }

    // MARK: Handeln

    private mutating func melde(_ s: String) { if !still { meldungen.append(s) } }
    private mutating func zahl(_ r: Range<Int>) -> Int {
        var z = Zufall(saat)
        saat = z.next()
        return Int.random(in: r, using: &z)
    }
    private mutating func zahle(_ k: [Int]) { for r in 0..<5 { spieler[dran].karten[r] -= k[r]; bank[r] += k[r] } }
    private static func text(_ k: [Int]) -> String { Rohstoff.allCases.filter { k[$0.rawValue] > 0 }.map { "\(k[$0.rawValue]) \($0.name)" }.joined(separator: " und ") }

    @discardableResult public mutating func tu(_ t: Tat) -> Bool {
        guard darf(t) else { return false }
        let ich = dran, name = spieler[dran].name
        switch t {
        case let .siedlung(e):
            if phase == .setzen {
                bauten[e] = Bau(wem: ich)
                // Die zweite Siedlung bringt gleich die ersten Rohstoffe.
                if gelegt >= spieler.count { for h in Self.eckhexe[e] { if let r = land[h].rohstoff { gib(ich, r.rawValue, 1) } } }
                melde("\(name) gründet eine Siedlung.")
                phase = .setzeStrasse(e)
                return true
            }
            zahle(Self.kSiedlung)
            bauten[e] = Bau(wem: ich)
            melde("\(name) baut eine Siedlung.")
            zaehleStrassen()
        case let .strasse(k):
            strassen[k] = ich
            if case .setzeStrasse = phase { naechsterStart(); return true }
            if freieStrassen > 0 { freieStrassen -= 1; if !Self.kanten.indices.contains(where: { strassenplatz($0, ich) }) { freieStrassen = 0 } } else { zahle(Self.kStrasse) }
            melde("\(name) baut eine Straße.")
            zaehleStrassen()
        case let .stadt(e):
            zahle(Self.kStadt)
            bauten[e]!.stadt = true
            melde("\(name) baut eine Stadt.")
        case .kaufeKarte:
            zahle(Self.kKarte)
            let k = stapel.removeLast().rawValue
            spieler[ich].hand[k] += 1
            spieler[ich].frisch[k] += 1
            melde("\(name) kauft eine Entwicklungskarte.")
        case .wuerfeln:
            wurf = [zahl(1..<7), zahl(1..<7)]
            let n = wurf[0] + wurf[1]
            melde("\(name) würfelt \(n).")
            if n == 7 {
                let viele = spieler.indices.filter { spieler[$0].anzahl > 7 }
                phase = viele.isEmpty ? .raeuber(danach: true) : .abwerfen(viele)
            } else { ernte(n); phase = .bauen }
        case let .wirfAb(l):
            guard case var .abwerfen(w) = phase else { return false }
            for r in 0..<5 { spieler[w[0]].karten[r] -= l[r]; bank[r] += l[r] }
            melde("\(spieler[w[0]].name) wirft \(l.reduce(0, +)) Karten ab.")
            w.removeFirst()
            phase = w.isEmpty ? .raeuber(danach: true) : .abwerfen(w)
        case let .raeuber(h):
            guard case let .raeuber(danach) = phase else { return false }
            nebel = h
            melde("\(name) schickt den Nebel auf \(land[h].rohstoff.map { "\($0.name) \(land[h].zahl)" } ?? "die Wüste").")
            let wer = Set(Self.hexecken[h].compactMap { bauten[$0]?.wem }).filter { $0 != ich && spieler[$0].anzahl > 0 }.sorted()
            if wer.count > 1 { phase = .stehlen(wer, danach: danach) } else {
                if let w = wer.first { stiehl(w) }
                phase = danach ? .bauen : .wuerfeln
            }
        case let .stiehl(p):
            guard case let .stehlen(_, danach) = phase else { return false }
            stiehl(p)
            phase = danach ? .bauen : .wuerfeln
        case let .spiele(k, w):
            spieler[ich].hand[k.rawValue] -= 1
            gespielt = true
            melde("\(name) spielt „\(k.name)“.")
            switch k {
            case .waechter:
                spieler[ich].waechter += 1
                if spieler[ich].waechter >= 3, groessteWache.map({ spieler[$0].waechter < spieler[ich].waechter }) ?? true, groessteWache != ich {
                    groessteWache = ich
                    melde("\(name) hat jetzt die größte Wache.")
                }
                phase = .raeuber(danach: phase == .bauen)
            case .strassen: freieStrassen = min(2, 15 - strassen.count { $0 == ich })
            case .erfindung: for r in w { gib(ich, r, 1) }
            case .monopol:
                for p in spieler.indices where p != ich { let n = spieler[p].karten[w[0]]; spieler[p].karten[w[0]] = 0; spieler[ich].karten[w[0]] += n }
                melde("Alle geben \(name) ihren Vorrat an \(Rohstoff(rawValue: w[0])!.name).")
            case .punkt: break
            }
        case let .bank(g, w):
            let n = tauschkurs(ich, g)
            spieler[ich].karten[g] -= n
            bank[g] += n
            gib(ich, w, 1)
            melde("\(name) tauscht \(n) \(Rohstoff(rawValue: g)!.name) gegen 1 \(Rohstoff(rawValue: w)!.name).")
        case let .handel(a):
            gefragt += 1
            melde("\(name) bietet \(Self.text(a.gibt)) für \(Self.text(a.will)).")
            phase = .handel(a, fragt: (1..<spieler.count).map { (ich + $0) % spieler.count }.filter { Self.reicht(a.will, spieler[$0].karten) })
        case let .antworte(ja):
            guard case .handel(let a, var f) = phase else { return false }
            if ja {
                for r in 0..<5 {
                    spieler[ich].karten[r] += a.will[r] - a.gibt[r]
                    spieler[f[0]].karten[r] += a.gibt[r] - a.will[r]
                }
                melde("\(spieler[f[0]].name) nimmt an.")
                phase = .bauen
            } else {
                melde("\(spieler[f[0]].name) will nicht.")
                f.removeFirst()
                phase = f.isEmpty ? .bauen : .handel(a, fragt: f)
            }
        case .weiter:
            freieStrassen = 0
            gespielt = false
            gefragt = 0
            spieler[ich].frisch = [0, 0, 0, 0, 0]
            dran = (dran + 1) % spieler.count
            if dran == 0 { runde += 1 }
            phase = .wuerfeln
        }
        if punkte(dran) >= ziel, gelegt >= spieler.count * 2 { phase = .ende(dran); melde("\(spieler[dran].name) hat \(punkte(dran)) Punkte und gewinnt.") }
        if meldungen.count > 60 { meldungen.removeFirst(meldungen.count - 60) }
        return true
    }

    private mutating func naechsterStart() {
        gelegt += 1
        let n = spieler.count
        if gelegt == 2 * n { dran = 0; phase = .wuerfeln; return }
        // Hin und wieder zurück: Wer zuletzt setzt, setzt gleich zweimal.
        dran = gelegt < n ? gelegt : 2 * n - 1 - gelegt
        phase = .setzen
    }
    private mutating func gib(_ p: Int, _ r: Int, _ n: Int) {
        let x = min(n, bank[r])
        bank[r] -= x
        spieler[p].karten[r] += x
    }
    private mutating func ernte(_ n: Int) {
        for h in land.indices where land[h].zahl == n && h != nebel {
            guard let r = land[h].rohstoff else { continue }
            for e in Self.hexecken[h] { if let b = bauten[e] { gib(b.wem, r.rawValue, b.stadt ? 2 : 1) } }
        }
    }
    private mutating func stiehl(_ p: Int) {
        let k = spieler[p].karten.enumerated().flatMap { Array(repeating: $0.offset, count: $0.element) }
        guard !k.isEmpty else { return }
        let r = k[zahl(0..<k.count)]
        spieler[p].karten[r] -= 1
        spieler[dran].karten[r] += 1
        melde("\(spieler[dran].name) nimmt \(spieler[p].name) eine Karte weg.")
    }

    /// Längster Weg ohne eine Straße doppelt zu nehmen. Fremde Bauten unterbrechen ihn.
    public func weglaenge(_ p: Int) -> Int {
        let meine = strassen.indices.filter { strassen[$0] == p }
        guard meine.count > 1 else { return meine.count }
        var benutzt = Set<Int>(), beste = 0
        func geh(_ e: Int, _ n: Int) {
            beste = max(beste, n)
            if n > 0, let b = bauten[e], b.wem != p { return }
            for k in Self.eckkanten[e] where strassen[k] == p && !benutzt.contains(k) {
                benutzt.insert(k)
                geh(Self.kanten[k][0] == e ? Self.kanten[k][1] : Self.kanten[k][0], n + 1)
                benutzt.remove(k)
            }
        }
        for e in Set(meine.flatMap { Self.kanten[$0] }) { geh(e, 0) }
        return beste
    }
    private mutating func zaehleStrassen() {
        // Erst ab fünf eigenen Straßen kann sich etwas ändern.
        let l = spieler.indices.map { p in strassen.count { $0 == p } < 5 ? 0 : weglaenge(p) }
        let m = l.max()!
        let vorher = laengste
        if m < 5 { laengste = nil } else if let a = laengste, l[a] == m {} else {
            let w = l.indices.filter { l[$0] == m }
            laengste = w.count == 1 ? w[0] : nil
        }
        if let n = laengste, n != vorher { melde("\(spieler[n].name) hat jetzt die längste Straße.") }
    }

    // MARK: Slimely entscheidet

    /// Wie gut eine Ecke ist: Würfelpunkte, neue Sorten, Hafen
    public func eckwert(_ e: Int, _ p: Int) -> Double {
        var hat = [Double](repeating: 0, count: 5)
        for (i, b) in bauten.enumerated() { if let b, b.wem == p { for h in Self.eckhexe[i] { if let r = land[h].rohstoff { hat[r.rawValue] += Double(Self.chance(land[h].zahl)) } } } }
        var w = 0.0
        for h in Self.eckhexe[e] {
            guard let r = land[h].rohstoff else { continue }
            let c = Double(Self.chance(land[h].zahl))
            w += c * (hat[r.rawValue] == 0 ? 1.45 : hat[r.rawValue] < 4 ? 1.1 : 0.9)
            hat[r.rawValue] += c
        }
        for (i, k) in Self.hafenkanten.enumerated() where Self.kanten[k].contains(e) { w += haefen[i].map { hat[$0.rawValue] >= 5 ? 3 : 0.7 } ?? 1.5 }
        return w
    }

    /// Beste freie Ecke und die erste Straße dorthin
    private func ziel(_ p: Int) -> (ecke: Int, strasse: Int, weit: Int)? {
        var weit = [Int](repeating: 99, count: 54), erste = [Int](repeating: -1, count: 54), offen: [Int] = []
        for e in 0..<54 where bauten[e]?.wem == p || (bauten[e] == nil && angebunden(e, p)) { weit[e] = 0; offen.append(e) }
        var i = 0
        while i < offen.count {
            let e = offen[i]
            i += 1
            if weit[e] >= 3 || (weit[e] > 0 && bauten[e] != nil) { continue }
            for k in Self.eckkanten[e] where strassen[k] == nil {
                let n = Self.kanten[k][0] == e ? Self.kanten[k][1] : Self.kanten[k][0]
                if weit[n] > weit[e] + 1 { weit[n] = weit[e] + 1; erste[n] = weit[e] == 0 ? k : erste[e]; offen.append(n) }
            }
        }
        let w = (0..<54).filter { weit[$0] > 0 && weit[$0] < 99 && abstand($0) }.map { ($0, eckwert($0, p) - Double(weit[$0]) * 2) }.max { $0.1 < $1.1 }
        return w.map { ($0.0, erste[$0.0], weit[$0.0]) }
    }

    /// Worauf er spart, das Dringendste zuerst
    private func plan(_ p: Int) -> [[Int]] {
        let siedlungen = bauten.count { $0?.wem == p && !$0!.stadt }, staedte = bauten.count { $0?.wem == p && $0!.stadt }
        let platz = (0..<54).contains { abstand($0) && angebunden($0, p) }
        var l: [[Int]] = []
        if platz, siedlungen < 5 { l.append(Self.kSiedlung) }
        if siedlungen > 0, staedte < 4 { l.append(Self.kStadt) }
        if !platz, siedlungen < 5, ziel(p) != nil { l.append(Self.kStrasse) }
        if !stapel.isEmpty { l.append(Self.kKarte) }
        return l
    }
    private func fehlt(_ k: [Int], _ v: [Int]) -> [Int] { (0..<5).map { max(0, k[$0] - v[$0]) } }

    public func entscheidung(stufe: Int, proben: Int = 14) -> Tat {
        let zuerst = einfach(stufe: min(2, stufe)), p = amZug
        guard stufe > 2 else { return zuerst }
        var wahl = [zuerst]
        func auch(_ t: Tat) { if darf(t), !wahl.contains(t) { wahl.append(t) } }
        switch phase {
        case .setzen: for e in (0..<54).filter({ abstand($0) }).sorted(by: { eckwert($0, p) > eckwert($1, p) }).prefix(4) { auch(.siedlung(e)) }
        case .bauen:
            auch(.weiter); auch(.kaufeKarte)
            for e in (0..<54).filter({ darf(.siedlung($0)) }).sorted(by: { eckwert($0, p) > eckwert($1, p) }).prefix(2) { auch(.siedlung(e)) }
            for e in 0..<54 where bauten[e]?.wem == p { auch(.stadt(e)) }
            if let z = ziel(p) { auch(.strasse(z.strasse)) }
        case .handel: auch(.antworte(true)); auch(.antworte(false))
        default: return zuerst
        }
        guard wahl.count > 1 else { return zuerst }
        var beste = zuerst, wert = -Double.infinity
        for t in wahl {
            var w = 0.0
            for n in 0..<proben {
                var g = self
                // Andere Würfel und neu gemischte Karten, sonst wüsste er, was kommt.
                g.saat = UInt64(n) &* 0x9E37_79B9 &+ UInt64(runde * 7 + p)
                var z = Zufall(g.saat)
                g.stapel.shuffle(using: &z)
                g.still = true
                g.tu(t)
                let bis = g.runde + 9
                while g.ende == nil, g.runde < bis { g.tu(g.einfach(stufe: 2, handeln: false)) }
                if let e = g.ende { w += e == p ? 1.5 : -0.5 } else { w += Double(g.punkte(p)) / Double(ziel) - 0.5 * Double(g.spieler.indices.filter { $0 != p }.map { g.punkte($0) }.max()!) / Double(ziel) }
            }
            if w > wert + 0.000_1 { wert = w; beste = t }
        }
        return beste
    }

    private func einfach(stufe: Int, handeln: Bool = true) -> Tat {
        let p = amZug, v = spieler[p].karten
        switch phase {
        case .setzen:
            let l = (0..<54).filter { abstand($0) }.map { ($0, eckwert($0, p)) }.sorted { $0.1 > $1.1 }
            // Auf „Leicht“ nimmt er einen brauchbaren Platz, nicht den besten.
            return .siedlung(l[stufe == 1 ? min(l.count - 1, 5 + (gelegt * 3 + nebel) % 6) : 0].0)
        case let .setzeStrasse(e):
            let k = Self.eckkanten[e].filter { strassen[$0] == nil }.max { a, b in
                func w(_ k: Int) -> Double {
                    let n = Self.kanten[k][0] == e ? Self.kanten[k][1] : Self.kanten[k][0]
                    return Self.eckecken[n].filter { $0 != e && abstand($0) }.map { eckwert($0, p) }.max() ?? 0
                }
                return w(a) < w(b)
            }
            return .strasse(k!)
        case .wuerfeln:
            let gesperrt = Self.hexecken[nebel].contains { bauten[$0]?.wem == p }
            if stufe > 1, gesperrt, darf(.spiele(.waechter, [])) { return .spiele(.waechter, []) }
            return .wuerfeln
        case .abwerfen:
            var rest = v, weg = [0, 0, 0, 0, 0]
            let brauche = plan(p).first ?? Self.kKarte
            for _ in 0..<(spieler[p].anzahl / 2) {
                let r = (0..<5).filter { rest[$0] > 0 }.max { rest[$0] - 2 * brauche[$0] < rest[$1] - 2 * brauche[$1] }!
                rest[r] -= 1
                weg[r] += 1
            }
            return .wirfAb(weg)
        case .raeuber:
            let fuehrt = spieler.indices.filter { $0 != p }.max { punkte($0, offen: true) < punkte($1, offen: true) }!
            let h = land.indices.filter { $0 != nebel }.max { a, b in
                func w(_ h: Int) -> Int {
                    var n = 0
                    for e in Self.hexecken[h] { if let b = bauten[e] { n += Self.chance(land[h].zahl) * (b.stadt ? 2 : 1) * (b.wem == p ? -3 : b.wem == fuehrt && stufe > 1 ? 3 : 1) } }
                    return n
                }
                return w(a) < w(b)
            }
            return .raeuber(h!)
        case let .stehlen(l, _): return .stiehl(l.max { (punkte($0, offen: true), spieler[$0].anzahl) < (punkte($1, offen: true), spieler[$1].anzahl) }!)
        case let .handel(a, _):
            guard Self.reicht(a.will, v) else { return .antworte(false) }
            if stufe > 1, punkte(a.von, offen: true) >= ziel - 2 { return .antworte(false) }
            let nachher = (0..<5).map { v[$0] + a.gibt[$0] - a.will[$0] }
            func lage(_ k: [Int]) -> Double {
                // Wie nah er am besten Plan ist, überzählige Karten zählen wenig.
                (plan(p).prefix(2).map { q in 4 - Double(fehlt(q, k).reduce(0, +)) }.max() ?? 0) + 0.15 * Double(k.reduce(0, +))
            }
            return .antworte(lage(nachher) > lage(v) + (stufe == 1 ? -0.2 : 0.1))
        case .bauen: return bauplan(p, v, stufe, handeln)
        case .ende: return .weiter
        }
    }

    private func bauplan(_ p: Int, _ v: [Int], _ stufe: Int, _ handeln: Bool) -> Tat {
        if freieStrassen > 0 {
            if let z = ziel(p), darf(.strasse(z.strasse)) { return .strasse(z.strasse) }
            if let k = Self.kanten.indices.first(where: { darf(.strasse($0)) }) { return .strasse(k) }
        }
        if Self.reicht(Self.kStadt, v), let e = (0..<54).filter({ darf(.stadt($0)) }).max(by: { ertrag($0) < ertrag($1) }) { return .stadt(e) }
        if Self.reicht(Self.kSiedlung, v), let e = (0..<54).filter({ darf(.siedlung($0)) }).max(by: { eckwert($0, p) < eckwert($1, p) }) { return .siedlung(e) }
        if stufe > 1 || runde % 2 == 0 {
            if darf(.spiele(.waechter, [])), spieler[p].waechter < 6 { return .spiele(.waechter, []) }
            if darf(.spiele(.strassen, [])), ziel(p) != nil { return .spiele(.strassen, []) }
        }
        let l = plan(p)
        if let k = l.first {
            let f = fehlt(k, v), n = f.reduce(0, +)
            if n == 2 || n == 1 {
                let w = (0..<5).flatMap { Array(repeating: $0, count: f[$0]) }
                if darf(.spiele(.erfindung, n == 2 ? w : [w[0], w[0]])) { return .spiele(.erfindung, n == 2 ? w : [w[0], w[0]]) }
                if darf(.spiele(.monopol, [w[0]])), spieler.indices.contains(where: { $0 != p && spieler[$0].karten[w[0]] > 1 }) { return .spiele(.monopol, [w[0]]) }
            }
        }
        for k in l {
            let f = fehlt(k, v)
            let n = f.reduce(0, +)
            guard n > 0, n <= 2, let will = (0..<5).max(by: { f[$0] < f[$1] }) else { continue }
            let ueber = (0..<5).filter { v[$0] > k[$0] }.max { v[$0] - k[$0] < v[$1] - k[$1] }
            if handeln, n == 1, gefragt < (stufe == 1 ? 1 : 2), let g = ueber {
                var gibt = [0, 0, 0, 0, 0], w = [0, 0, 0, 0, 0]
                gibt[g] = gefragt == 1 && v[g] - k[g] > 1 ? 2 : 1
                w[will] = 1
                let a = Angebot(von: p, gibt: gibt, will: w)
                if darf(.handel(a)) { return .handel(a) }
            }
            if let g = (0..<5).first(where: { $0 != will && v[$0] - k[$0] >= tauschkurs(p, $0) && darf(.bank(gibt: $0, will: will)) }) { return .bank(gibt: g, will: will) }
        }
        let platz = (0..<54).contains { abstand($0) && angebunden($0, p) }
        if Self.reicht(Self.kStrasse, v), !platz || spieler[p].anzahl > 7, let z = ziel(p), darf(.strasse(z.strasse)) { return .strasse(z.strasse) }
        // Karten kaufen, wenn die Rohstoffe gerade nicht für etwas Größeres reichen.
        if darf(.kaufeKarte), l.first == Self.kKarte || spieler[p].anzahl > 6 || (stufe > 1 && fehlt(l.first ?? Self.kKarte, v).reduce(0, +) > 2) { return .kaufeKarte }
        if spieler[p].anzahl > 7, let g = (0..<5).first(where: { v[$0] >= tauschkurs(p, $0) + 1 }), let w = (0..<5).filter({ $0 != g }).min(by: { v[$0] < v[$1] }), darf(.bank(gibt: g, will: w)) { return .bank(gibt: g, will: w) }
        return .weiter
    }
    private func ertrag(_ e: Int) -> Int { Self.eckhexe[e].reduce(0) { $0 + Self.chance(land[$1].zahl) } }
}
