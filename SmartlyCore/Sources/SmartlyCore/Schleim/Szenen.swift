import Foundation

/// Verschiebung, Drehung und Größe einer Schicht
public struct Lage: Equatable, Sendable {
    public var a = 1.0, b = 0.0, c = 0.0, d = 1.0, x = 0.0, y = 0.0
    public init() {}
    public func dann(_ n: Lage) -> Lage {
        var r = Lage()
        (r.a, r.b, r.c, r.d) = (n.a * a + n.c * b, n.b * a + n.d * b, n.a * c + n.c * d, n.b * c + n.d * d)
        (r.x, r.y) = (n.a * x + n.c * y + n.x, n.b * x + n.d * y + n.y)
        return r
    }
    public static func weg(_ x: Double, _ y: Double) -> Lage { var l = Lage(); (l.x, l.y) = (x, y); return l }
    static func um(_ m: InkPoint, grad: Double = 0, sx: Double = 1, sy: Double = 1) -> Lage {
        var l = Lage()
        let w = grad / 180 * .pi
        (l.a, l.b, l.c, l.d) = (cos(w) * sx, sin(w) * sx, -sin(w) * sy, cos(w) * sy)
        return weg(-m.x, -m.y).dann(l).dann(weg(m.x, m.y))
    }
}

public struct Schicht: Sendable {
    public let formen: [InkShape]
    public let lage: Lage
    public let deckung: Double
    public init(formen: [InkShape], lage: Lage, deckung: Double) { self.formen = formen; self.lage = lage; self.deckung = deckung }
}

/// Slimely bei der Sache: im Cabrio, im Panzerturm, am Rednerpult. Eine Szene je Bereich, viele eigene für einzelne Themen.
public struct SlimeSzene: Sendable {
    enum Ebene: String, Sendable { case h, v, k }
    /// Was ein Teil tut, wenn Slimely ihn benutzt. Dampf, Flackern und Wippen laufen leise weiter.
    enum Bewegung: String, Sendable { case fest, dreh, schwing, hieb, heb, rueck, dampf, flacker, wipp, wackel, funke, flieg }
    struct Teil: Sendable {
        let ebene: Ebene, bewegung: Bewegung, um: InkPoint, menge: Double, code: String, mitte: InkPoint
    }

    public let id: String
    /// Wörter im Titel einer Rubrik oder Seite, bei denen die Szene statt der des Bereichs erscheint
    public let woerter: [String]
    public let hoch: Double
    public let gross: Double
    let innen: String
    let teile: [Teil]

    public static let eigen: UInt32 = 0x1000000
    /// Zeichenfläche mit Platz für alles, was um ihn herum ist
    public static let rahmen = (x: -52.0, y: -62.0, width: 304.0, height: 264.0)
    /// So lange benutzt er seinen Gegenstand
    public static let dauer = 1.7

    public static let alle: [SlimeSzene] = SzenenListe.roh.components(separatedBy: "\n@").compactMap { block in
        let z = block.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard let p = z.first?.trimmingCharacters(in: ["@"]).components(separatedBy: "|"), p.count == 4 else { return nil }
        let m = p[2].split(separator: " ").compactMap { Double($0) }
        let teile = z.dropFirst().compactMap { t -> Teil? in
            let s = t.components(separatedBy: " : ")
            guard s.count == 2 else { return nil }
            let w = s[0].split(separator: " ").map(String.init)
            guard let e = Ebene(rawValue: w[0]) else { return nil }
            let o = w.count > 2 ? w[2].split(separator: ",").compactMap { Double($0) } : []
            let alle = InkEngine.fein(s[1], eigen: 0).flatMap(\.points)
            guard !alle.isEmpty else { return nil }
            let xs = alle.map(\.x), ys = alle.map(\.y)
            return Teil(ebene: e, bewegung: w.count > 1 ? Bewegung(rawValue: w[1]) ?? .fest : .fest, um: o.count == 2 ? InkPoint(o[0], o[1]) : InkPoint(100, 100),
                        menge: w.count > 3 ? Double(w[3]) ?? 0 : 0, code: s[1], mitte: InkPoint((xs.min()! + xs.max()!) / 2, (ys.min()! + ys.max()!) / 2))
        }
        return .init(id: p[0], woerter: p[1].split(separator: ",").map(String.init), hoch: m.first ?? 0, gross: m.count > 1 ? m[1] : 1, innen: SzenenListe.innen[p[3]] ?? "", teile: teile)
    }
    private static let nachId = Dictionary(alle.map { ($0.id, $0) }) { a, _ in a }

    /// Erst nach Titeln suchen, dann den Bereich nehmen.
    public static func fuer(bereich: String?, titel: [String] = []) -> SlimeSzene? {
        for t in titel {
            let w = Set(Inhalte.falte(t).split { !$0.isLetter && !$0.isNumber }.map(String.init))
            if let s = alle.first(where: { !$0.woerter.isEmpty && !w.isDisjoint(with: $0.woerter) }) { return s }
        }
        return bereich.flatMap { nachId[$0] }
    }
    public static subscript(_ id: String) -> SlimeSzene? { nachId[id] }

    /// Zu welchem Bereich eine Themenszene farblich gehört
    public static let heimat = ["weltall": "technik", "panzer": "bundeswehr", "gewehr": "waffen", "flugzeug": "technik", "hubschrauber": "bundeswehr", "schiff": "katastrophen", "musik": "kunst", "rap": "kunst", "film": "kunst",
                                "fussball": "koerper", "mafia": "krimi", "boxen": "koerper", "dino": "natur", "medizin": "koerper", "tiere": "natur", "hunde": "natur", "essen": "genuss", "getraenke": "genuss", "uhren": "genuss",
                                "schule": "technik", "polizei": "krimi", "taucher": "natur", "aegypten": "geschichte", "wikinger": "geschichte", "bauen": "technik", "ki": "technik", "zug": "katastrophen", "motorrad": "autos",
                                "rennwagen": "autos", "handy": "netz", "schach": "spiele"]

    /// Trägt er in der Szene nichts Eigenes, passen Hut und Schal aus dem Schrank dazu.
    public var koerperfrei: Bool { !teile.contains { $0.ebene == .k } }

    // MARK: Bühne

    public struct Moment: Sendable {
        public var farbe: UInt32, alt: UInt32
        /// Sekunden seit dem Wechsel in diesen Bereich. Ab 2,4 ist alles an seinem Platz.
        public var seit = 99.0
        /// Laufende Uhr. Leer heißt: Er steht still.
        public var zeit: Double?
        /// Sekunden, seit er seinen Gegenstand benutzt
        public var aktion: Double?
        public var stimmung = SlimeMood.calm
        public var traurig = false
        /// Mütze oder Brille aus dem Schrank, nur wenn er keine Szene mit eigenem Hut spielt
        public var sache = SlimeGear.none
        /// Zeichnungen aus `Kleidung`, die er anhat
        public var tragt: [String] = []
        public init(farbe: UInt32, alt: UInt32? = nil) { self.farbe = farbe; self.alt = alt ?? farbe }
    }

    /// Zerfließen, Farbe wechseln, neu aufsteigen
    static func ablauf(_ v: Double) -> (schmelze: Double, farbe: Double) {
        func weich(_ x: Double) -> Double { let t = min(1, max(0, x)); return t * t * (3 - 2 * t) }
        if v < 0.55 { return (weich(v / 0.5), 0) }
        let auf = min(1, max(0, (v - 0.85) / 0.75))
        // Kommt mit einem kleinen Schwapp hoch.
        let hoch: Double = 1 - exp(-6 * auf) * cos(7 * auf), ganz: Double = 1 - exp(-6.0) * cos(7.0)
        let rest: Double = 1 - hoch / ganz
        return (rest, weich((v - 0.5) / 0.4))
    }
    static func feder(_ t: Double) -> Double {
        if t <= 0 { return 0 }
        if t >= 1.4 { return 1 }
        return 1 - exp(-6 * t) * cos(9 * t)
    }

    public static func buehne(_ s: SlimeSzene?, _ m: Moment) -> [Schicht] {
        let (schmelze, misch) = ablauf(m.seit), farbe = misch >= 1 ? m.farbe : SlimeArt.mix(m.alt, m.farbe, misch)
        let a = m.aktion.flatMap { $0 >= 0 && $0 < dauer ? $0 : nil }, huelle = a.map { sin(.pi * $0 / dauer) } ?? 0
        let da = feder((m.seit - 1.25) / 0.5), atem = m.zeit.map { 0.016 * sin($0 * 1.9) } ?? 0
        let druck = huelle * 0.05 * sin((a ?? 0) * 11)
        // Beim Zerfließen ist er so groß wie allein, erst danach steigt er in Auto oder Turm.
        let g = 1 + ((s?.gross ?? 1) - 1) * min(1, da), hoch = (s?.hoch ?? 0) * da
        let koerper = Lage.um(InkPoint(100, 174), sx: g * (1 - atem + druck), sy: g * (1 + atem - druck)).dann(.weg(0, -hoch))
        var aus: [Schicht] = []

        func lege(_ e: Ebene) {
            guard let s else { return }
            for (n, t) in s.teile.enumerated() where t.ebene == e {
                let auf = feder((m.seit - 1.25 - 0.3 * Double(n) / Double(s.teile.count)) / 0.5)
                guard auf > 0.01, let (l, deckung) = lage(t, m.zeit, a, huelle) else { continue }
                let ploppt = auf == 1 ? l : l.dann(.um(t.mitte, sx: auf, sy: auf))
                aus.append(.init(formen: Lager.fein(t.code, m.farbe), lage: e == .k ? ploppt.dann(koerper) : ploppt, deckung: deckung))
            }
        }
        lege(.h)
        let blinzelt = m.zeit.map { $0.truncatingRemainder(dividingBy: 4.3) < 0.15 } ?? false
        let f = Lager.koerper(m.stimmung, farbe, blinzelt: blinzelt, lacht: huelle > 0.15 && m.stimmung == .calm, traurig: m.traurig, sache: m.sache, schmelze: abs(schmelze) < 0.02 ? 0 : schmelze)
        aus.append(.init(formen: [f[0]], lage: koerper, deckung: 1))
        if let s, !s.innen.isEmpty, m.stimmung == .calm, m.seit > 1.5 {
            let sicht = min(1, (m.seit - 1.5) / 0.6), z = m.zeit ?? 1.3
            let plaetze: [(x: Double, y: Double, k: Double)] = [(100, 73, 0.25), (47, 141, 0.2), (151, 143, 0.23)]
            for (i, p) in plaetze.enumerated() {
                let d = Double(i) * 2.1
                let grad: Double = 14 * sin(z * 0.6 + d) + huelle * 70
                let x: Double = p.x - 50 + 4 * sin(z * 0.5 + d), y: Double = p.y - 50 + 3 * cos(z * 0.7 + d)
                let l = Lage.um(InkPoint(50, 50), grad: grad, sx: p.k, sy: p.k).dann(.weg(x, y))
                aus.append(.init(formen: Lager.fein(s.innen, m.farbe), lage: l.dann(koerper), deckung: 0.68 * sicht))
            }
        }
        if f.count > 1 { aus.append(.init(formen: Array(f[1...]), lage: koerper, deckung: 1)) }
        if schmelze < 0.02 { for t in m.tragt { aus.append(.init(formen: Lager.fein(t, m.farbe), lage: koerper, deckung: 1)) } }
        lege(.k)
        lege(.v)
        return aus
    }

    private static func lage(_ t: Teil, _ zeit: Double?, _ a: Double?, _ huelle: Double) -> (Lage, Double)? {
        let z = zeit ?? 0, m = t.menge, lebt = zeit != nil
        switch t.bewegung {
        case .fest: return (Lage(), 1)
        case .dreh:
            let p = (a ?? 0) / dauer
            return (.um(t.um, grad: m * p * p * (3 - 2 * p)), 1)
        case .schwing:
            let tat: Double = m * sin((a ?? 0) * 10) * huelle, leise: Double = lebt ? m * 0.1 * sin(z * 1.3) : 0
            return (.um(t.um, grad: tat + leise), 1)
        case .hieb:
            guard let a else { return (.um(t.um, grad: lebt ? 1.5 * sin(z * 1.3) : 0), 1) }
            func weich(_ x: Double) -> Double { let t = min(1, max(0, x)); return t * t * (3 - 2 * t) }
            let aus: Double = -0.3 * weich(a / 0.35), schlag: Double = 1.3 * weich((a - 0.4) / 0.18), heim: Double = weich((a - 0.95) / 0.6)
            return (.um(t.um, grad: m * (aus + schlag - heim)), 1)
        case .heb:
            guard let a else { return (.weg(0, lebt ? 1.5 * sin(z * 1.7) : 0), 1) }
            let s: Double = sin(a / dauer * 2 * Double.pi)
            return (.weg(0, -m * s * s), 1)
        case .rueck: return (.weg(a.map { $0 > 0.3 ? m * exp(-($0 - 0.3) * 5) : 0 } ?? 0, 0), 1)
        case .dampf:
            let lauf: Double = z * 0.42 + abs(t.um.x) * 0.137
            let p: Double = lebt ? lauf.truncatingRemainder(dividingBy: 1) : 0.4
            let deckung: Double = min(1, p * 5) * (1 - p) * 1.1
            return (.weg(5 * sin(p * 5 + t.um.x), -m * p), deckung)
        case .flacker:
            guard lebt else { return (Lage(), 1) }
            let hoehe: Double = 1 + 0.05 * sin(z * 9) + 0.18 * huelle
            return (.um(t.um, grad: 2 * sin(z * 7), sx: 1, sy: hoehe), 1)
        case .wipp: return (.weg(0, lebt ? m * sin(z * 1.6 + t.um.x / 40) : 0), 1)
        case .wackel: return (.weg(0, m * sin((a ?? 0) * 40) * huelle), 1)
        case .funke:
            guard huelle > 0.03 else { return nil }
            return (.um(t.um, sx: 0.55 + 0.5 * huelle, sy: 0.55 + 0.5 * huelle), min(1, huelle * 1.6))
        case .flieg:
            guard let a, a > 0.3 else { return nil }
            let p = min(1, (a - 0.3) / 1.0)
            return (.weg(m * p, -34 * sin(p * .pi)), p < 0.75 ? 1 : (1 - p) * 4)
        }
    }

    /// Heller, kräftiger Ton zur Bereichsfarbe, damit er auf der Farbe und auf Weiß gut aussieht
    public static func ton(_ c: UInt32) -> UInt32 {
        let v: [Double] = [16, 8, 0].map { (n: UInt32) -> Double in Double((c >> n) & 255) / 255 }
        let a = v.max()!, b = v.min()!, d = max(a - b, 0.001), l = (a + b) / 2
        let roh: Double = d / (1 - abs(2 * l - 1)) * 1.05, s: Double = min(1, max(0.42, roh))
        let h: Double
        if a == v[0] { h = (v[1] - v[2]) / d } else if a == v[1] { h = 2 + (v[2] - v[0]) / d } else { h = 4 + (v[0] - v[1]) / d }
        let z: Double = 0.68, q: Double = (1 - abs(2 * z - 1)) * min(s, 0.78), m: Double = z - q / 2
        let k: Double = (h + 6).truncatingRemainder(dividingBy: 6)
        let x: Double = q * (1 - abs(k.truncatingRemainder(dividingBy: 2) - 1))
        let f = [(q, x, 0), (x, q, 0), (0, q, x), (0, x, q), (x, 0, q), (q, 0, x)][min(5, Int(k))]
        func byte(_ w: Double) -> UInt32 { UInt32(((w + m) * 255).rounded()) }
        return byte(f.0) << 16 | byte(f.1) << 8 | byte(f.2)
    }
}

extension SlimeSzene: Hashable {
    public static func == (a: Self, b: Self) -> Bool { a.id == b.id }
    public func hash(into h: inout Hasher) { h.combine(id) }
}

/// Fertig geglättete Flächen, damit nicht jedes Bild neu gerechnet wird
private enum Lager {
    private static let schloss = NSLock()
    nonisolated(unsafe) private static var fertig: [String: [InkShape]] = [:]
    static func fein(_ code: String, _ f: UInt32) -> [InkShape] { hole("\(f)" + code) { InkEngine.fein(code, eigen: f) } }
    static func koerper(_ m: SlimeMood, _ f: UInt32, blinzelt: Bool, lacht: Bool, traurig: Bool, sache: SlimeGear, schmelze: Double) -> [InkShape] {
        let baue = { SlimeArt.shapes(m, color: f, gear: schmelze == 0 ? sache : .none, blink: blinzelt, schmelze: schmelze, lacht: lacht, traurig: traurig, gel: true) }
        return schmelze == 0 ? hole("\(m.rawValue)\(f)\(blinzelt)\(lacht)\(traurig)\(sache.rawValue)", baue) : baue()
    }
    private static func hole(_ k: String, _ baue: () -> [InkShape]) -> [InkShape] {
        if let x = schloss.withLock({ fertig[k] }) { return x }
        let x = baue()
        schloss.withLock { if fertig.count > 900 { fertig = [:] }; fertig[k] = x }
        return x
    }
}
