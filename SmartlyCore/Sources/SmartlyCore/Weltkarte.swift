import Foundation

/// Weltkarte in flächentreuer Projektion (Equal Earth). Afrika ist darauf so groß, wie es wirklich ist.
/// Umrisse: Natural Earth, gemeinfrei.
public struct Weltkarte: Codable, Sendable {
    public struct Land: Codable, Identifiable, Sendable, Hashable {
        public let id: String
        public let name: String
        public let ew: Int
        public let kontinent: String
        /// Wo die Beschriftung sitzt
        public let mitte: [Int]
        /// Jeder Ring als x, y, x, y …
        public let ringe: [[Int]]

        public static func == (a: Self, b: Self) -> Bool { a.id == b.id }
        public func hash(into h: inout Hasher) { h.combine(id) }

        public func enthaelt(x: Double, y: Double) -> Bool {
            var drin = false
            for r in ringe {
                var j = r.count - 2
                for i in stride(from: 0, to: r.count, by: 2) {
                    let xi = Double(r[i]), yi = Double(r[i + 1]), xj = Double(r[j]), yj = Double(r[j + 1])
                    if (yi > y) != (yj > y), x < (xj - xi) * (y - yi) / (yj - yi) + xi { drin.toggle() }
                    j = i
                }
            }
            return drin
        }
    }

    public let breite: Double
    public let hoehe: Double
    public let laender: [Land]

    public static let leer = Weltkarte(breite: 1, hoehe: 1, laender: [])

    /// `toleranz` hilft bei kleinen Staaten, wenn der Finger knapp daneben liegt.
    public func land(x: Double, y: Double, toleranz: Double = 60) -> Land? {
        if let t = laender.first(where: { $0.enthaelt(x: x, y: y) }) { return t }
        let nah = laender.map { ($0, hypot(Double($0.mitte[0]) - x, Double($0.mitte[1]) - y)) }.min { $0.1 < $1.1 }
        return nah.flatMap { $0.1 <= toleranz ? $0.0 : nil }
    }

    public func punkt(breitengrad: Double, laengengrad: Double) -> (x: Double, y: Double) {
        let (x, y) = Self.projiziere(breitengrad, laengengrad)
        let (rand, _) = Self.projiziere(0, 180), (_, pol) = Self.projiziere(90, 0)
        return ((x / rand + 1) / 2 * breite, (1 - y / pol) / 2 * hoehe)
    }

    private static func projiziere(_ lat: Double, _ lon: Double) -> (Double, Double) {
        let a1 = 1.340264, a2 = -0.081106, a3 = 0.000893, a4 = 0.003796, m = 3.0.squareRoot() / 2
        let t = asin(m * sin(lat * .pi / 180)), t2 = t * t, t6 = t2 * t2 * t2
        let nenner: Double = m * (a1 + 3 * a2 * t2 + t6 * (7 * a3 + 9 * a4 * t2))
        return (lon * .pi / 180 * cos(t) / nenner, t * (a1 + a2 * t2 + t6 * (a3 + a4 * t2)))
    }
}

/// Bundesländer und, wo es sie gibt, Regierungsbezirke. `kontinent` ist hier der Titel der passenden Seite.
public struct Deutschlandkarte: Codable, Sendable {
    public let laender: Weltkarte
    public let bezirke: Weltkarte
    /// Dieselben Ländergrenzen im Maß der Weltkarte, zwanzigfach vergrößert
    public let umriss: [[Int]]
    public static let leer = Deutschlandkarte(laender: .leer, bezirke: .leer, umriss: [])
}

/// Weg mit Stationen, etwa der Raub der Mona Lisa
public struct Route: Codable, Identifiable, Hashable, Sendable {
    public struct Ort: Codable, Hashable, Sendable {
        public let breite: Double
        public let laenge: Double
        public let name: String
        public let text: String
    }
    public let id: String
    public let bereich: String
    public let titel: String
    /// Titel der Seite im Verzeichnis
    public let artikel: String
    public let orte: [Ort]
}
