import Foundation

/// Bewegung des Viertakters, passend zu Assets/Modelle/Viertakt.usdz.
/// Winkel in Grad Kurbelwelle, eine Runde sind 720. Kurbelradius 1, Pleuel 3,2.
public struct Motorstellung: Equatable, Sendable {
    public enum Takt: Int, CaseIterable, Sendable {
        case ansaugen, verdichten, arbeiten, ausstossen
        public var name: String { ["Ansaugen", "Verdichten", "Arbeiten", "Ausstoßen"][rawValue] }
    }

    public static let radius = 1.0
    public static let pleuel = 3.2
    static let ventilHub = 0.34
    static let federLaenge = 0.78

    public let winkel: Double
    public let takt: Takt
    public let kolbenY: Double
    public let hubzapfen: (x: Double, y: Double)
    public let kurbelDrehung: Double
    public let pleuelDrehung: Double
    public let einlassHub: Double
    public let auslassHub: Double
    public let einlassNocken: Double
    public let auslassNocken: Double
    public let zuendet: Bool

    public init(winkel roh: Double) {
        var w = roh.truncatingRemainder(dividingBy: 720)
        if w < 0 { w += 720 }
        winkel = w
        takt = Takt(rawValue: min(3, Int(w / 180)))!
        let t = w * .pi / 180
        let x = Self.radius * sin(t), y = Self.radius * cos(t)
        hubzapfen = (x, y)
        kolbenY = y + (Self.pleuel * Self.pleuel - x * x).squareRoot()
        kurbelDrehung = -t
        pleuelDrehung = atan2(x, kolbenY - y)
        einlassHub = Self.hub(w, spitze: 90)
        auslassHub = Self.hub(w, spitze: 630)
        // Modell-Nase zeigt in Ruhe nach +x, nach unten sind es -90 Grad. Halbe Drehzahl.
        einlassNocken = -.pi / 2 - (w - 90) / 2 * .pi / 180
        auslassNocken = -.pi / 2 - (w - 630) / 2 * .pi / 180
        zuendet = w >= 352 && w < 385
    }

    public func federStauchung(hub: Double) -> Double { (Self.federLaenge - hub) / Self.federLaenge }

    static func hub(_ w: Double, spitze: Double) -> Double {
        let d = (w - spitze + 1080).truncatingRemainder(dividingBy: 720) - 360
        guard abs(d) < 90 else { return 0 }
        return ventilHub * pow(cos(d / 90 * .pi / 2), 2)
    }

    public static func == (a: Self, b: Self) -> Bool { a.winkel == b.winkel }
}
