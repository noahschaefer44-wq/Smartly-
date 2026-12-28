import Foundation

/// Eine Schachtel im Spieleregal. Manche kann man auch spielen, alle haben Lektionen.
public struct Spielkasten: Identifiable, Hashable, Sendable {
    public enum Spiel: String, Codable, CaseIterable, Sendable { case schleimhausen, neuland, poker, schach, dame, muehle, vier }
    public let id: String, titel: String, unten: String, spiel: Spiel?, farbe: UInt32
    /// Slimelys Szene auf dem Deckel
    public let szene: String

    public static let alle: [Spielkasten] = [
        .init(id: "monopoly", titel: "Schleimhausen", unten: "Straßen kaufen wie bei Monopoly", spiel: .schleimhausen, farbe: 0x2E7D4F, szene: "bauen"),
        .init(id: "catan", titel: "Neuland", unten: "Siedeln wie bei Catan", spiel: .neuland, farbe: 0xB4532A, szene: "schiff"),
        .init(id: "poker", titel: "Poker", unten: "Texas Hold’em um Spielchips", spiel: .poker, farbe: 0x7B1E3A, szene: "spiele"),
        .init(id: "schach", titel: "Schach", unten: "Gabel, Spieß, Zwischenzug", spiel: .schach, farbe: 0x3A4252, szene: "schach"),
        .init(id: "dame", titel: "Dame", unten: "Schlagen ist Pflicht", spiel: .dame, farbe: 0x8A5A2B, szene: "kultur"),
        .init(id: "muehle", titel: "Mühle", unten: "Drei in einer Linie", spiel: .muehle, farbe: 0x5D6B1E, szene: "natur"),
        .init(id: "vier", titel: "Vier gewinnt", unten: "Die Mitte entscheidet", spiel: .vier, farbe: 0x2F5FC4, szene: "videospiele"),
        .init(id: "klassiker", titel: "Mehr Brettspiele", unten: "Risiko, Carcassonne, Schere Stein Papier", spiel: nil, farbe: 0x97580A, szene: "europa"),
        .init(id: "militaer", titel: "Schlachten", unten: "Neun Ideen auf der Karte", spiel: nil, farbe: 0x55692F, szene: "bundeswehr"),
        .init(id: "denken", titel: "Klar denken", unten: "Zehn Werkzeuge für den Kopf", spiel: nil, farbe: 0x7A3FA0, szene: "psychologie"),
        .init(id: "debattieren", titel: "Debattieren", unten: "Sieben Züge fürs Gespräch", spiel: nil, farbe: 0x23699A, szene: "politik"),
    ]
}
