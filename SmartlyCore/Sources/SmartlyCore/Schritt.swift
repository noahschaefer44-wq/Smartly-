import Foundation

/// Lektionen zum Vertiefen eines Themas. Eine JSON-Datei je Thema in Content/vertiefung.
public struct Vertiefung: Codable, Identifiable, Hashable, Sendable {
    /// id des Themas
    public let id: String
    public let stand: String
    public let lektionen: [Lektion]
    public let quellen: [Quelle]

    public func quellen(_ ids: [String]) -> [Quelle] {
        ids.compactMap { id in quellen.first { $0.id == id } }
    }
}

public struct Lektion: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let titel: String
    public let schritte: [Schritt]
}

public struct Quelle: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let titel: String
    public let url: String
}

public struct Ereignis: Codable, Hashable, Sendable {
    public let jahr: String
    public let text: String
}

public enum Faerbung: String, Codable, Sendable {
    case keine, eu, euro, schengen, kandidat
}

public struct Schritt: Codable, Hashable, Sendable {
    public enum Inhalt: Hashable, Sendable {
        case text(titel: String, text: String)
        case modell(titel: String, text: String, winkel: Double, teil: String)
        case karte(titel: String, text: String, faerbung: Faerbung, hervorheben: [String])
        case zeitstrahl(titel: String, ereignisse: [Ereignis])
        case bild(titel: String, text: String, bild: String)
        case auswahl(frage: String, antworten: [String], richtig: Int, erklaerung: String)
        case tippen(frage: String, land: String, erklaerung: String)
        case reihenfolge(frage: String, richtig: [String], erklaerung: String)
    }

    public let inhalt: Inhalt
    public let quellen: [String]

    public init(inhalt: Inhalt, quellen: [String] = []) {
        self.inhalt = inhalt
        self.quellen = quellen
    }

    public var istAufgabe: Bool {
        switch inhalt {
        case .auswahl, .tippen, .reihenfolge: true
        default: false
        }
    }

    private enum K: String, CodingKey {
        case art, titel, text, winkel, teil, faerbung, hervorheben, ereignisse, bild
        case frage, antworten, richtig, erklaerung, land, quellen
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: K.self)
        func s(_ k: K) throws -> String { try c.decode(String.self, forKey: k) }
        quellen = try c.decodeIfPresent([String].self, forKey: .quellen) ?? []
        switch try s(.art) {
        case "text": inhalt = .text(titel: try s(.titel), text: try s(.text))
        case "modell":
            inhalt = .modell(titel: try s(.titel), text: try s(.text),
                             winkel: try c.decode(Double.self, forKey: .winkel), teil: try s(.teil))
        case "karte":
            inhalt = .karte(titel: try s(.titel), text: try s(.text),
                            faerbung: try c.decode(Faerbung.self, forKey: .faerbung),
                            hervorheben: try c.decode([String].self, forKey: .hervorheben))
        case "zeitstrahl":
            inhalt = .zeitstrahl(titel: try s(.titel), ereignisse: try c.decode([Ereignis].self, forKey: .ereignisse))
        case "bild": inhalt = .bild(titel: try s(.titel), text: try s(.text), bild: try s(.bild))
        case "auswahl":
            inhalt = .auswahl(frage: try s(.frage), antworten: try c.decode([String].self, forKey: .antworten),
                              richtig: try c.decode(Int.self, forKey: .richtig), erklaerung: try s(.erklaerung))
        case "tippen": inhalt = .tippen(frage: try s(.frage), land: try s(.land), erklaerung: try s(.erklaerung))
        case "reihenfolge":
            inhalt = .reihenfolge(frage: try s(.frage), richtig: try c.decode([String].self, forKey: .richtig),
                                  erklaerung: try s(.erklaerung))
        case let art:
            throw DecodingError.dataCorruptedError(forKey: .art, in: c, debugDescription: "Unbekannte Art: \(art)")
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: K.self)
        if !quellen.isEmpty { try c.encode(quellen, forKey: .quellen) }
        switch inhalt {
        case let .text(titel, text):
            try c.encode("text", forKey: .art); try c.encode(titel, forKey: .titel); try c.encode(text, forKey: .text)
        case let .modell(titel, text, winkel, teil):
            try c.encode("modell", forKey: .art); try c.encode(titel, forKey: .titel); try c.encode(text, forKey: .text)
            try c.encode(winkel, forKey: .winkel); try c.encode(teil, forKey: .teil)
        case let .karte(titel, text, faerbung, hervorheben):
            try c.encode("karte", forKey: .art); try c.encode(titel, forKey: .titel); try c.encode(text, forKey: .text)
            try c.encode(faerbung, forKey: .faerbung); try c.encode(hervorheben, forKey: .hervorheben)
        case let .zeitstrahl(titel, ereignisse):
            try c.encode("zeitstrahl", forKey: .art); try c.encode(titel, forKey: .titel)
            try c.encode(ereignisse, forKey: .ereignisse)
        case let .bild(titel, text, bild):
            try c.encode("bild", forKey: .art); try c.encode(titel, forKey: .titel); try c.encode(text, forKey: .text)
            try c.encode(bild, forKey: .bild)
        case let .auswahl(frage, antworten, richtig, erklaerung):
            try c.encode("auswahl", forKey: .art); try c.encode(frage, forKey: .frage)
            try c.encode(antworten, forKey: .antworten); try c.encode(richtig, forKey: .richtig)
            try c.encode(erklaerung, forKey: .erklaerung)
        case let .tippen(frage, land, erklaerung):
            try c.encode("tippen", forKey: .art); try c.encode(frage, forKey: .frage)
            try c.encode(land, forKey: .land); try c.encode(erklaerung, forKey: .erklaerung)
        case let .reihenfolge(frage, richtig, erklaerung):
            try c.encode("reihenfolge", forKey: .art); try c.encode(frage, forKey: .frage)
            try c.encode(richtig, forKey: .richtig); try c.encode(erklaerung, forKey: .erklaerung)
        }
    }
}

