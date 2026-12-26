import Foundation

/// Slimelys Stimme und die Pausen im Gespräch. Reine Rechnung, ohne iPhone prüfbar.
public enum Schleimstimme {
    public enum Hoehe: String, CaseIterable, Sendable {
        case tief, mittel, hoch
        public var faktor: Double { switch self { case .tief: 1.0; case .mittel: 1.12; case .hoch: 1.24 } }
        public var name: String { switch self { case .tief: "Tief"; case .mittel: "Mittel"; case .hoch: "Hoch" } }
    }
    public static let tempo: ClosedRange<Double> = 0.7...2.0
    public static func rund(_ x: Double) -> Double { min(tempo.upperBound, max(tempo.lowerBound, (x * 10).rounded() / 10)) }

    /// Liest den Ton etwas höher ab. Dazwischen kommt nichts dazu, keine Blasen und kein Wabbeln.
    public static func hebe(_ x: [Float], _ faktor: Double) -> [Float] {
        guard x.count > 64, faktor > 1.001 else { return x }
        return (0..<Int(Double(x.count - 3) / faktor)).map { (n: Int) -> Float in
            let ort = Double(n) * faktor + 1, i = min(Int(ort), x.count - 3), f = Float(ort - Double(i))
            let a = x[i - 1], b = x[i], c = x[i + 1], d = x[i + 2]
            let k3: Float = 3 * (b - c) + d - a
            let k2: Float = 2 * a - 5 * b + 4 * c - d
            let k1: Float = c - a
            let innen: Float = k1 + f * (k2 + f * k3)
            return b + 0.5 * f * innen
        }
    }

    static func blase(_ rate: Double, _ tief: Double, _ dauer: Double) -> [Float] {
        let n = Int(rate * dauer)
        var phase = 0.0
        return (0..<n).map { (i: Int) -> Float in
            let p = Double(i) / Double(n)
            phase += 2 * .pi * tief * (1 + 2.6 * p * p) / rate
            let welle: Double = sin(phase) + 0.25 * sin(2 * phase)
            let huelle: Double = min(1, p * 14) * pow(1 - p, 1.5)
            return Float(welle * huelle * 0.44)
        }
    }
    /// Zwei Blasen, nur ganz am Anfang und ganz am Ende
    public static func blasen(rate: Double, anfang: Bool) -> [Float] {
        var x = blase(rate, anfang ? 190 : 330, 0.08)
        x += [Float](repeating: 0, count: Int(rate * 0.025))
        x += blase(rate, anfang ? 320 : 180, 0.07)
        x += [Float](repeating: 0, count: Int(rate * 0.05))
        return x
    }
}

public enum Gespraechspause {
    /// So viele Sekunden Stille heißen „fertig geredet“. Mitten im Gedanken wartet Slimely länger, nach einer Frage kaum.
    public static func geduld(_ gehoert: String) -> Double {
        let t = gehoert.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if t.hasSuffix("?") { return 0.9 }
        let letztes = t.split { !$0.isLetter }.last.map(String.init) ?? ""
        if t.hasSuffix(",") || ["und", "oder", "aber", "weil", "dass", "wenn", "also", "äh", "ähm", "hm", "denn", "sondern", "obwohl", "damit", "der", "die", "das", "ein", "eine", "ist", "zum", "zur", "mit", "für", "so"].contains(letztes) { return 2.6 }
        return t.count < 25 ? 1.2 : 1.6
    }
}
