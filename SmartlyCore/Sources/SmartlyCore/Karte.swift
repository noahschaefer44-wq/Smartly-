import Foundation

/// Offline-Europakarte. Flächen sind schon projiziert (0…breite, 0…hoehe, y nach unten).
public struct Europakarte: Codable, Sendable {
    public struct Land: Codable, Identifiable, Sendable {
        public let id: String
        public let name: String
        public let eu: Int?
        public let euro: Int?
        public let schengen: Bool
        public let kandidat: Bool
        public let flaechen: [[[Double]]]

        public func gehoert(zu f: Faerbung) -> Bool {
            switch f {
            case .keine: false
            case .eu: eu != nil
            case .euro: euro != nil
            case .schengen: schengen
            case .kandidat: kandidat
            }
        }

        public func enthaelt(x: Double, y: Double) -> Bool {
            var drin = false
            for ring in flaechen {
                var j = ring.count - 1
                for i in ring.indices {
                    let (xi, yi, xj, yj) = (ring[i][0], ring[i][1], ring[j][0], ring[j][1])
                    if (yi > y) != (yj > y), x < (xj - xi) * (y - yi) / (yj - yi) + xi { drin.toggle() }
                    j = i
                }
            }
            return drin
        }

        func abstand(x: Double, y: Double) -> Double {
            flaechen.joined().map { hypot($0[0] - x, $0[1] - y) }.min() ?? .infinity
        }
    }

    public let breite: Double
    public let hoehe: Double
    public let stand: String
    public let laender: [Land]

    public func land(_ id: String) -> Land? { laender.first { $0.id == id } }

    /// Getroffenes Land. Liegt der Finger knapp daneben (Malta, Luxemburg, Küste), zählt das nächste.
    public func land(x: Double, y: Double, toleranz: Double = 18) -> Land? {
        if let treffer = laender.first(where: { $0.enthaelt(x: x, y: y) }) { return treffer }
        let naechstes = laender.map { ($0, $0.abstand(x: x, y: y)) }.min { $0.1 < $1.1 }
        return naechstes.flatMap { $0.1 <= toleranz ? $0.0 : nil }
    }

    /// Bei Aufgaben großzügiger: kleine Zielländer gelten auch bei einem Tipp dicht daneben.
    public func trifft(_ id: String, x: Double, y: Double, toleranz: Double = 24) -> Bool {
        guard let ziel = land(id) else { return false }
        return ziel.enthaelt(x: x, y: y) || ziel.abstand(x: x, y: y) <= toleranz
    }
}
