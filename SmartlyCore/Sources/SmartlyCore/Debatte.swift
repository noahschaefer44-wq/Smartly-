import Foundation

public struct Debatte: Codable, Hashable, Identifiable, Sendable {
    public struct Argument: Codable, Hashable, Identifiable, Sendable {
        public let id: String
        public let punkt: String
        public let text: String
        public let stichworte: [String]
        /// id des stärksten Gegenarguments auf der anderen Seite
        public let konter: String
    }
    public let id: String
    /// id des Themas, zu dem die Debatte gehört
    public let thema: String
    public let frage: String
    public let stand: String
    public let worum: String
    public let pro: [Argument]
    public let contra: [Argument]
    public let fakten: [String]
    public let quellen: [Quelle]

    public func argumente(_ s: Haltung) -> [Argument] { s == .pro ? pro : contra }
}

public enum Haltung: String, Codable, Sendable, CaseIterable {
    case pro, contra
    public var andere: Haltung { self == .pro ? .contra : .pro }
    public var name: String { self == .pro ? "Dafür" : "Dagegen" }
}

public struct Beitrag: Codable, Hashable, Identifiable, Sendable {
    public enum Wer: String, Codable, Sendable { case ich, slimely }
    public let id: Int
    public let wer: Wer
    public let text: String
}

/// Führt durch eine Debatte. Wählt das passende vorbereitete Argument aus,
/// die lokale KI formuliert es nur um. Ohne KI wird es direkt gezeigt.
public struct Debattenrunde: Sendable {
    public let debatte: Debatte
    public let ich: Haltung
    public private(set) var verlauf: [Beitrag] = []
    public private(set) var benutzt: Set<String> = []

    public init(debatte: Debatte, ich: Haltung) {
        self.debatte = debatte
        self.ich = ich
    }

    public var gegnerseite: Haltung { ich.andere }
    public var zuEnde: Bool { benutzt.count >= debatte.argumente(gegnerseite).count }

    /// Meine Argumente, die im Gespräch noch nicht vorkamen, als Tipp.
    public var tipps: [Debatte.Argument] {
        let gesagt = verlauf.filter { $0.wer == .ich }.map { $0.text.lowercased() }.joined(separator: " ")
        return debatte.argumente(ich).filter { a in !a.stichworte.contains { gesagt.contains($0) } }
    }

    public mutating func sage(_ text: String) {
        verlauf.append(.init(id: verlauf.count, wer: .ich, text: text))
    }

    /// Nächstes Gegenargument: erst das zum Gesagten passende, sonst das nächste freie.
    public func naechstes() -> Debatte.Argument? {
        let frei = debatte.argumente(gegnerseite).filter { !benutzt.contains($0.id) }
        guard let letztes = verlauf.last(where: { $0.wer == .ich })?.text.lowercased() else { return frei.first }
        let meins = debatte.argumente(ich)
            .map { a in (a, a.stichworte.filter { letztes.contains($0) }.count) }
            .filter { $0.1 > 0 }.max { $0.1 < $1.1 }?.0
        if let konter = frei.first(where: { $0.id == meins?.konter }) { return konter }
        let bewertet = frei.map { a in (a, a.stichworte.filter { letztes.contains($0) }.count) }
        if let best = bewertet.max(by: { $0.1 < $1.1 }), best.1 > 0 { return best.0 }
        return frei.first
    }

    public mutating func antwortet(_ text: String, mit argument: Debatte.Argument) {
        benutzt.insert(argument.id)
        verlauf.append(.init(id: verlauf.count, wer: .slimely, text: text))
    }

    public func ohneKI(_ a: Debatte.Argument) -> String { "\(a.punkt): \(a.text)" }
}

/// Baut kompakte Anweisungen für Apples lokales Modell. iOS 26.0 bis 26.3 schafft 4.096 Token
/// für Anweisung, Verlauf und Antwort zusammen, deshalb das feste Budget.
public enum Debattentext {
    public static let maxZeichenVerlauf = 1_600
    public static let maxAntwortToken = 160

    public static func anweisung(_ d: Debatte, seite: Haltung) -> String {
        """
        Du bist Slimely und übst mit einer Person das Debattieren auf Deutsch.
        Frage: \(d.frage)
        Du vertrittst zur Übung die Seite „\(seite.name)“. Das ist nicht deine Meinung.
        Regeln:
        - Nutze nur das vorgegebene Argument und die Fakten. Erfinde keine Zahlen, Namen oder Quellen.
        - Höchstens drei kurze Sätze. Freundlich, aber hartnäckig, per du.
        - Geh kurz auf das Gesagte ein und ende mit einer Rückfrage.
        Fakten:
        \(d.fakten.map { "- " + $0 }.joined(separator: "\n"))
        """
    }

    public static func eingabe(_ runde: Debattenrunde, argument: Debatte.Argument) -> String {
        var rest = maxZeichenVerlauf
        var zeilen: [String] = []
        for b in runde.verlauf.reversed() {
            let z = (b.wer == .ich ? "Person: " : "Du: ") + b.text
            if z.count > rest {
                if zeilen.isEmpty { zeilen.append(String(z.prefix(rest))) }
                break
            }
            zeilen.append(z)
            rest -= z.count
        }
        return """
        Bisher:
        \(zeilen.reversed().joined(separator: "\n"))

        Dein Argument jetzt: \(argument.punkt). \(argument.text)
        Antworte der Person.
        """
    }

    /// Grobe obere Schätzung: Deutsch braucht selten mehr als ein Token je 2,5 Zeichen.
    public static func tokenSchaetzung(_ s: String) -> Int { Int((Double(s.count) / 2.5).rounded(.up)) }
}
