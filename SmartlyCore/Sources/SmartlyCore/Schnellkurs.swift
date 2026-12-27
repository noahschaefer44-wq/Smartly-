import Foundation

/// Ein Thema in wenigen Minuten so weit, dass man mitreden kann.
public struct Schnellkurs: Codable, Identifiable, Hashable, Sendable {
    public struct Satz: Codable, Hashable, Sendable {
        /// Kann man so sagen
        public let satz: String
        /// Was dahintersteckt, damit man nicht nur nachplappert
        public let dahinter: String
    }
    public struct Wort: Codable, Hashable, Sendable {
        public let wort: String
        /// Lautschrift für Deutsche, etwa „schah-TOH“
        public let laut: String
        /// Sprache für die Aussprache, etwa „fr-FR“
        public let sprache: String
        public let heisst: String
    }
    public struct Frage: Codable, Hashable, Sendable { public let frage: String, antwort: String }

    public let id: String
    public let titel: String
    public let gruppe: String
    public let slimely: String
    public let worum: String
    /// Szene, die besser passt als die des Bereichs
    public var szene: String? {
        ["whisky": "Whisky", "champagner": "Champagner", "wein": "Wein", "uhren": "Uhren", "formel1": "Rennwagen", "yachten": "Schiffe", "kunstmarkt": "Gemälde", "oper": "Musik", "geldanlage": "Aktien", "architektur": "Architektur", "sternekueche": "Kochen", "kaviar": "Speisen", "espresso": "Etikette"][id]
    }
    /// Farbe und Szene für Slimely
    public var bereich: String {
        switch gruppe {
        case "Auto und Reise": id == "golf" ? "rekorde" : "autos"
        case "Geld": "geld"
        case "Kultur": "kunst"
        case "Stil": "kultur"
        default: "genuss"
        }
    }
    public let saetze: [Satz]
    public let woerter: [Wort]
    public let fragen: [Frage]
    /// Woran man merkt, dass jemand keine Ahnung hat
    public let patzer: [Frage]
    /// Titel im Verzeichnis zum Weiterlesen
    public let mehr: [String]

    public enum Dauer: Int, CaseIterable, Sendable {
        case kurz = 2, mittel = 5, lang = 15
        public var name: String { "\(rawValue) Minuten" }
    }

    public enum Karte: Hashable, Sendable { case satz(Satz), wort(Wort), frage(Frage), patzer(Frage), test(Schritt) }

    /// Kurz: das Nötigste. Lang: alles, dazwischen immer wieder eine Testfrage.
    public func karten(_ d: Dauer, zufall z: inout some RandomNumberGenerator) -> [Karte] {
        let (s, w, f, p, t) = switch d { case .kurz: (3, 3, 1, 1, 2); case .mittel: (4, 5, 3, 2, 4); case .lang: (99, 99, 99, 99, 8) }
        let woerter = woerter.prefix(w)
        var aus: [Karte] = saetze.prefix(3).map(Karte.satz) + woerter.map(Karte.wort)
        let tests = woerter.shuffled(using: &z).prefix(t).compactMap { test($0, zufall: &z) }
        aus += tests.prefix(t / 2).map(Karte.test)
        aus += saetze.prefix(s).dropFirst(3).map(Karte.satz) + fragen.prefix(f).map(Karte.frage) + patzer.prefix(p).map(Karte.patzer)
        return aus + tests.dropFirst(t / 2).map(Karte.test)
    }

    private func test(_ w: Wort, zufall z: inout some RandomNumberGenerator) -> Schritt? {
        let andere = woerter.filter { $0.wort != w.wort }.shuffled(using: &z).prefix(3)
        guard andere.count == 3 else { return nil }
        return .init(inhalt: .auswahl(frage: "Was bedeutet „\(w.wort)“?", antworten: [w.heisst] + andere.map(\.heisst), richtig: 0, erklaerung: "\(w.wort), gesprochen \(w.laut): \(w.heisst)"))
    }
}

public struct Jahrestag: Codable, Hashable, Sendable {
    public let titel: String
    public let jahr: Int
    public let satz: String
    /// „geboren“, „gestorben“ oder leer
    public let art: String?

    public func vor(_ heute: Int) -> String {
        let n = heute - jahr
        return switch art { case "geboren": "Vor \(n) Jahren geboren"; case "gestorben": "Vor \(n) Jahren gestorben"; default: "Vor \(n) Jahren" }
    }
}
