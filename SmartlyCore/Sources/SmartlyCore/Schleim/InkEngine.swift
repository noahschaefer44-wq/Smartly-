import Foundation

public struct InkPoint: Hashable, Sendable { public var x: Double, y: Double; public init(_ x: Double, _ y: Double) { self.x = x; self.y = y } }
/// Fertige Fläche: Vieleck und Farbe als 0xRRGGBB.
public struct InkShape: Sendable {
    public var points: [InkPoint]; public var color: UInt32; public var alpha: Double
    /// Strichstärke. 0 heißt gefüllte Fläche.
    public var strich = 0.0
    public var offen = false
    /// Bekommt unten rechts eine dunklere und oben links eine hellere Kante
    public var schattiert = false
    /// Durchsichtiger Schleim mit Licht darin. Wie er gemalt wird, entscheidet die App.
    public var gel = false
    public var rahmen: (x: Double, y: Double, b: Double, h: Double) {
        var (a, b, c, d) = (Double.infinity, -Double.infinity, Double.infinity, -Double.infinity)
        for p in points { a = min(a, p.x); b = max(b, p.x); c = min(c, p.y); d = max(d, p.y) }
        return (a, c, b - a, d - c)
    }
    /// Farben im Gel: Licht unten rechts, satt in der Mitte, tief am Rand
    public var gelfarben: (hell: UInt32, satt: UInt32, tief: UInt32, rand: UInt32) {
        (SlimeArt.mix(color, 0xFFFFFF, 0.62), color, SlimeArt.mix(color, 0x0A1230, 0.27), SlimeArt.mix(color, 0x0A1230, 0.5))
    }
    /// Breite der hellen und dunklen Kante, passend zur Größe der Fläche
    public var kante: Double {
        let r = rahmen
        return min(6, max(0.8, min(r.b, r.h) * 0.1))
    }
    public init(_ points: [InkPoint], _ color: UInt32, alpha: Double = 1) { self.points = points; self.color = color; self.alpha = alpha }
}

/// Tuschestriche mit schwankender Breite. Alle kleinen Bilder und Slimely werden damit gezeichnet.
public enum InkEngine {
    public static let black: UInt32 = 0x1B1206
    /// Fester Zufall: dieselbe Zeichnung sieht immer gleich aus.
    struct Dice { var s: UInt64; init(_ seed: Int) { s = UInt64(bitPattern: Int64(seed)) &* 0x9E3779B97F4A7C15 | 1 }
        mutating func next() -> Double { s ^= s << 13; s ^= s >> 7; s ^= s << 17; return Double(s >> 11) / 9007199254740992 } }

    /// Weiche Kurve durch alle Punkte (Catmull-Rom).
    public static func smooth(_ p: [InkPoint], steps n: Int = 7) -> [InkPoint] {
        guard p.count > 1 else { return p }
        if p.count == 2 { return (0...n).map { let t = Double($0) / Double(n); return InkPoint(p[0].x + (p[1].x - p[0].x) * t, p[0].y + (p[1].y - p[0].y) * t) } }
        let q = [p[0]] + p + [p[p.count - 1]]
        var out: [InkPoint] = []
        func mix(_ a: Double, _ b: Double, _ c: Double, _ d: Double, _ t: Double) -> Double {
            let one: Double = 2 * b + (c - a) * t
            let two: Double = (2 * a - 5 * b + 4 * c - d) * t * t
            let three: Double = (3 * b - a - 3 * c + d) * t * t * t
            return 0.5 * (one + two + three)
        }
        for i in 1..<(q.count - 2) {
            let a = q[i - 1], b = q[i], c = q[i + 1], d = q[i + 2]
            for k in 0..<n { let t = Double(k) / Double(n); out.append(InkPoint(mix(a.x, b.x, c.x, d.x, t), mix(a.y, b.y, c.y, d.y, t))) }
        }
        return out + [p[p.count - 1]]
    }

    public static func stroke(_ p: [InkPoint], width: Double, seed: Int = 1) -> [InkPoint] {
        let s = smooth(p); guard s.count > 1 else { return [] }
        var dice = Dice(seed), left: [InkPoint] = [], right: [InkPoint] = []
        let phase = dice.next() * 6
        for i in s.indices {
            let a = s[max(0, i - 1)], b = s[min(s.count - 1, i + 1)], dx = b.x - a.x, dy = b.y - a.y
            let h = max(0.0001, (dx * dx + dy * dy).squareRoot()), t = Double(i) / Double(s.count - 1)
            let swell: Double = 0.72 + 0.3 * sin(phase + t * 5) + 0.16 * dice.next()
            let end: Double = 0.55 + 0.45 * min(1, min(t, 1 - t) * 9 + 0.25)
            let v: Double = width / 2 * swell * end
            let x = s[i].x + (dice.next() - 0.5) * 0.4, y = s[i].y + (dice.next() - 0.5) * 0.4
            left.append(InkPoint(x - dy / h * v, y + dx / h * v)); right.append(InkPoint(x + dy / h * v, y - dx / h * v))
        }
        return left + right.reversed()
    }
    public static func blob(_ p: [InkPoint], _ color: UInt32, width: Double, seed: Int, ink: UInt32 = black) -> [InkShape] {
        guard let first = p.first else { return [] }
        let ring = p + [first]
        return [InkShape(smooth(ring), color)] + (width > 0 ? [InkShape(stroke(ring, width: width, seed: seed), ink)] : [])
    }
    public static func oval(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double) -> [InkPoint] {
        (0..<8).map { let a = Double($0) * .pi / 4; return InkPoint(x + rx * cos(a), y + ry * sin(a)) }
    }
    public static func dot(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double, _ color: UInt32) -> InkShape { let o = oval(x, y, rx, ry); return InkShape(smooth(o + [o[0]]), color) }

    // MARK: Feine Kurzschrift für die Szenen

    /// Geschlossene weiche Kurve ohne Knick am Anfang
    static func ring(_ p: [InkPoint]) -> [InkPoint] {
        guard p.count > 2 else { return p }
        let s = smooth([p[p.count - 1]] + p + [p[0], p[1]])
        return Array(s[7..<(s.count - 8)])
    }

    /// Wie `draw`, nur mit sauberen Kanten: Umriss in dunklerem Ton der Fläche, dazu Schattierung.
    /// b weiche Fläche, p eckige Fläche, r Rechteck x,y b,h, d Oval, o nur der Rand davon, l Linie, z Zahnrad x,y Radius,Zähne,
    /// a Fläche ohne Rand, m Fäustling x,y Größe,Winkel. Minus bei der Größe spiegelt den Daumen.
    public static func fein(_ code: String, eigen: UInt32) -> [InkShape] {
        var out: [InkShape] = []
        for part in code.split(separator: ";") {
            let words = part.split(separator: " ")
            guard let head = words.first, head.count >= 3, let roh = colors[head[head.index(after: head.startIndex)]], let w = Double(head.dropFirst(2)) else { continue }
            let c = roh == SlimeSzene.eigen ? eigen : roh, rand = SlimeArt.mix(c, 0x0A1230, roh == 0xFFFFFF || roh == 0xFFF3DE ? 0.78 : 0.68)
            let p = words.dropFirst().compactMap { s -> InkPoint? in
                let n = s.split(separator: ","); guard n.count == 2, let x = Double(n[0]), let y = Double(n[1]) else { return nil }
                return InkPoint(x, y)
            }
            func flaeche(_ v: [InkPoint], _ f: UInt32 = 0xFFFFFFFF, schatten: Bool = true) {
                var a = InkShape(v, f == 0xFFFFFFFF ? c : f)
                a.schattiert = schatten
                out.append(a)
                if w > 0 { var l = InkShape(v, rand); l.strich = w; out.append(l) }
            }
            func linie(_ v: [InkPoint], _ f: UInt32, _ b: Double, offen: Bool = true) { var l = InkShape(v, f); l.strich = b; l.offen = offen; out.append(l) }
            switch head.first {
            case "b" where p.count > 2: flaeche(ring(p))
            case "a" where p.count > 2: out.append(InkShape(ring(p), c))
            case "p" where p.count > 2: flaeche(p)
            case "r" where p.count == 2:
                let (x, y, b, h) = (p[0].x, p[0].y, p[1].x, p[1].y), e = min(b, h) * 0.24
                var v: [InkPoint] = []
                for (mx, my, s) in [(x + b - e, y + e, -0.5), (x + b - e, y + h - e, 0.0), (x + e, y + h - e, 0.5), (x + e, y + e, 1.0)] {
                    for i in 0...4 { let a = (s + Double(i) / 8) * .pi; v.append(InkPoint(mx + e * cos(a), my + e * sin(a))) }
                }
                flaeche(v)
            case "d" where p.count == 2: flaeche(kreis(p[0], p[1].x, p[1].y))
            case "o" where p.count == 2:
                linie(kreis(p[0], p[1].x, p[1].y), rand, w + 2.4, offen: false); linie(kreis(p[0], p[1].x, p[1].y), c, w, offen: false)
            case "l" where p.count > 1:
                let v = p.count > 2 ? smooth(p) : p
                if w >= 4 { linie(v, rand, w + 3.6) }
                linie(v, c, w)
            case "z" where p.count == 2:
                let n = max(5, Int(p[1].y)), r = p[1].x
                let o = p[0]
                flaeche((0..<(n * 4)).map { i -> InkPoint in
                    let a: Double = Double(i) / Double(n * 4) * 2 * Double.pi, k: Double = i % 4 < 2 ? r : r * 0.76
                    return InkPoint(o.x + k * cos(a), o.y + k * sin(a))
                })
            case "m" where p.count == 2:
                let k = abs(p[1].x) / 16, sp = p[1].x < 0 ? -1.0 : 1, a = p[1].y / 180 * .pi
                let ca = cos(a), sa = sin(a), o = p[0]
                func lege(_ v: [(Double, Double)]) -> [InkPoint] {
                    v.map { q -> InkPoint in
                        let x: Double = q.0 * k * sp, y: Double = q.1 * k
                        return InkPoint(o.x + x * ca - y * sa, o.y + x * sa + y * ca)
                    }
                }
                func hand(_ v: [InkPoint]) { var a = InkShape(v, c); a.gel = roh == SlimeSzene.eigen; a.schattiert = !a.gel; out.append(a); if !a.gel { var l = InkShape(v, rand); l.strich = w; out.append(l) } }
                hand(ring(lege([(-14, -3), (-20, -13), (-16, -21), (-8, -18), (-3, -8), (-7, -1)])))
                hand(ring(lege([(-12, -9), (-2, -14), (9, -12), (14, -2), (13, 9), (4, 15), (-7, 14), (-14, 5)])))
                linie(smooth(lege([(5, -7), (8, 0), (6, 7)])), rand, max(1.4, w * 0.6))
            default: continue
            }
        }
        return out
    }
    static func kreis(_ m: InkPoint, _ rx: Double, _ ry: Double) -> [InkPoint] { (0..<36).map { let a = Double($0) / 18 * .pi; return InkPoint(m.x + rx * cos(a), m.y + ry * sin(a)) } }

    // MARK: Kurzschrift des Katalogs

    public static let colors: [Character: UInt32] = ["A": 0xFFC777, "O": 0xF2A23F, "C": 0xFFF3DE, "W": 0xFFFFFF, "K": 0x1B1206, "B": 0x5B8DEF, "R": 0xE2503F, "G": 0x8CC152, "N": 0xB98A52, "D": 0x8A5A30, "S": 0xD9D6CE,
                                                     "M": 0xD98AC0, "L": 0xCFE0FF, "Y": 0xFFE38A, "Z": 0x5C5C62, "T": 0x4FB3A5, "P": 0xF0C6B4, "F": 0x66753F, "I": 0x8E7CC3, "H": 0xE0B040, "U": 0x2F4B7C, "E": 0x3E7048,
                                                     // Platzhalter für Slimelys eigene Farbe, für seine Ärmchen
                                                     "X": SlimeSzene.eigen]
    /// Eine Zeichnung auf 100 × 100. b Fläche mit Rand, a Fläche, i Strich, d Oval. Unlesbares wird ausgelassen.
    public static func draw(_ code: String) -> [InkShape] {
        var out: [InkShape] = []
        for (i, part) in code.split(separator: ";").prefix(60).enumerated() {
            let words = part.split(separator: " ")
            guard let head = words.first, head.count >= 3, let color = colors[head[head.index(after: head.startIndex)]], let w = Double(head.dropFirst(2)), (0...30).contains(w) else { continue }
            let p = words.dropFirst().prefix(60).compactMap { s -> InkPoint? in
                let n = s.split(separator: ","); guard n.count == 2, let x = Double(n[0]), let y = Double(n[1]), abs(x) < 300, abs(y) < 300 else { return nil }
                return InkPoint(x, y)
            }
            switch head.first {
            case "b" where p.count > 2: out += blob(p, color, width: w, seed: i + 1)
            case "a" where p.count > 2: out.append(InkShape(smooth(p), color))
            case "i" where p.count > 1:
                if color != black, w >= 5 { out.append(InkShape(stroke(p, width: w + 3, seed: i + 1), black)) }
                out.append(InkShape(stroke(p, width: w, seed: i + 1), color))
            case "d" where p.count == 2: out += blob(oval(p[0].x, p[0].y, p[1].x, p[1].y), color, width: w, seed: i + 1)
            default: continue
            }
        }
        return out
    }
}
