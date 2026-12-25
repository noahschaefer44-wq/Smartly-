import Foundation

/// Wiederholen nach der Vergessenskurve: richtig heißt längere Pause, falsch heißt morgen nochmal.
public struct Wiederholung: Codable, Hashable, Identifiable, Sendable {
    public static let abstaende = [1, 3, 7, 16, 35, 90]

    /// id einer Lektion oder eines Themas
    public let lektion: String
    public let schritt: Int
    public private(set) var stufe: Int
    public private(set) var faellig: Date
    public var id: String { "\(lektion)#\(schritt)" }

    public init(lektion: String, schritt: Int, richtig: Bool, am datum: Date, kalender: Calendar = .current) {
        self.lektion = lektion
        self.schritt = schritt
        stufe = richtig ? 1 : 0
        faellig = Self.plus(Self.abstaende[stufe], datum, kalender)
    }

    public mutating func beantwortet(richtig: Bool, am datum: Date, kalender: Calendar = .current) {
        stufe = richtig ? min(stufe + 1, Self.abstaende.count - 1) : 0
        faellig = Self.plus(Self.abstaende[stufe], datum, kalender)
    }

    static func plus(_ tage: Int, _ datum: Date, _ k: Calendar) -> Date {
        k.date(byAdding: .day, value: tage, to: k.startOfDay(for: datum))!
    }
}

public struct Lernstand: Codable, Sendable {
    /// ids von Lektionen und Themen
    public private(set) var fertig: Set<String> = []
    public private(set) var karten: [Wiederholung] = []
    public private(set) var tage: Set<String> = []
    public private(set) var gemerkt: [String] = []
    /// Gesprächsfaden: der Weg, den du gerade über Denksprünge gehst
    public private(set) var faden: [String] = []
    public private(set) var faeden: [[String]] = []
    public private(set) var spruenge = 0
    public private(set) var debattiert: Set<String> = []
    public private(set) var spieleGewonnen = 0
    public private(set) var letztes: String?

    public init() {}

    private enum K: String, CodingKey {
        case fertig, karten, tage, gemerkt, faden, faeden, spruenge, debattiert, spieleGewonnen, letztes
    }

    /// Fehlende Felder sind erlaubt, damit ein Update nie den Lernstand löscht.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: K.self)
        fertig = try c.decodeIfPresent(Set<String>.self, forKey: .fertig) ?? []
        karten = try c.decodeIfPresent([Wiederholung].self, forKey: .karten) ?? []
        tage = try c.decodeIfPresent(Set<String>.self, forKey: .tage) ?? []
        gemerkt = try c.decodeIfPresent([String].self, forKey: .gemerkt) ?? []
        faden = try c.decodeIfPresent([String].self, forKey: .faden) ?? []
        faeden = try c.decodeIfPresent([[String]].self, forKey: .faeden) ?? []
        spruenge = try c.decodeIfPresent(Int.self, forKey: .spruenge) ?? 0
        debattiert = try c.decodeIfPresent(Set<String>.self, forKey: .debattiert) ?? []
        spieleGewonnen = try c.decodeIfPresent(Int.self, forKey: .spieleGewonnen) ?? 0
        letztes = try c.decodeIfPresent(String.self, forKey: .letztes)
    }

    // MARK: Lernen

    /// Eine Frage zum Thema zu beantworten schließt das Thema ab, egal ob richtig. Falsches kommt morgen wieder.
    public mutating func thema(_ id: String, schritt: Int = 0, richtig: Bool, am datum: Date = .now, kalender: Calendar = .current) {
        aufgabe(lektion: id, schritt: schritt, richtig: richtig, am: datum, kalender: kalender)
        fertig.insert(id)
    }

    public mutating func aufgabe(lektion: String, schritt: Int, richtig: Bool, am datum: Date = .now, kalender: Calendar = .current) {
        if let i = karten.firstIndex(where: { $0.lektion == lektion && $0.schritt == schritt }) {
            // Dieselbe Karte vor ihrem Termin noch einmal richtig zu haben verlängert die Pause nicht.
            if !richtig || karten[i].faellig <= datum { karten[i].beantwortet(richtig: richtig, am: datum, kalender: kalender) }
        } else {
            karten.append(.init(lektion: lektion, schritt: schritt, richtig: richtig, am: datum, kalender: kalender))
        }
        tage.insert(Self.schluessel(datum, kalender))
    }

    public mutating func beendet(lektion: String, am datum: Date = .now, kalender: Calendar = .current) {
        fertig.insert(lektion)
        tage.insert(Self.schluessel(datum, kalender))
    }

    public mutating func debatteFertig(_ id: String, am datum: Date = .now, kalender: Calendar = .current) {
        debattiert.insert(id)
        tage.insert(Self.schluessel(datum, kalender))
    }

    public mutating func spielGewonnen() { spieleGewonnen += 1 }

    public func faellig(am datum: Date = .now) -> [Wiederholung] {
        karten.filter { $0.faellig <= datum }.sorted { $0.faellig < $1.faellig }
    }

    /// Tage in Folge. Heute noch nichts gemacht zählt nicht als Abbruch.
    public func serie(am datum: Date = .now, kalender: Calendar = .current) -> Int {
        var tag = kalender.startOfDay(for: datum)
        if !tage.contains(Self.schluessel(tag, kalender)) { tag = kalender.date(byAdding: .day, value: -1, to: tag)! }
        var n = 0
        while tage.contains(Self.schluessel(tag, kalender)) {
            n += 1
            tag = kalender.date(byAdding: .day, value: -1, to: tag)!
        }
        return n
    }

    public func geschafft(_ t: [Thema]) -> Int { t.filter { fertig.contains($0.id) }.count }

    /// Slimely wächst mit den fertigen Themen, erst schnell, dann langsamer. 1,0 bis 1,6.
    public var slimelyGroesse: Double { 1 + 0.6 * (1 - exp(-Double(fertig.count) / 40)) }

    // MARK: Merken und Gesprächsfaden

    public mutating func merke(_ id: String) {
        if let i = gemerkt.firstIndex(of: id) { gemerkt.remove(at: i) } else { gemerkt.insert(id, at: 0) }
    }

    /// Lesen zählt als geschafft. Liegt das Thema schon auf dem Faden, geht es dort weiter, sonst beginnt ein neuer.
    public mutating func geoeffnet(_ id: String, am datum: Date = .now, kalender: Calendar = .current) {
        beendet(lektion: id, am: datum, kalender: kalender)
        letztes = id
        if let i = faden.lastIndex(of: id) { faden.removeSubrange((i + 1)...) } else { faden = [id] }
    }

    public mutating func gesprungen(von a: String, zu b: String) {
        if faden.last != a { faden = [a] }
        faden.append(b)
        spruenge += 1
        letztes = b
    }

    public mutating func fadenSpeichern() {
        guard faden.count > 1, !faeden.contains(faden) else { return }
        faeden.insert(faden, at: 0)
    }

    public mutating func fadenLoeschen(_ f: [String]) { faeden.removeAll { $0 == f } }

    static func schluessel(_ d: Date, _ k: Calendar) -> String {
        let c = k.dateComponents([.year, .month, .day], from: d)
        return "\(c.year!)-\(c.month!)-\(c.day!)"
    }
}

public struct Abzeichen: Identifiable, Hashable, Sendable {
    public let id: String
    public let titel: String
    public let ziel: Int
    public let stand: Int
    public let slimely: String
    public var erreicht: Bool { stand >= ziel }

    public static func alle(_ s: Lernstand, _ i: Inhalte, am datum: Date = .now, kalender: Calendar = .current) -> [Abzeichen] {
        [
            .init(id: "erstes", titel: "Erstes Thema", ziel: 1, stand: s.geschafft(i.themen), slimely: "s00"),
            .init(id: "woche", titel: "Sieben Tage in Folge", ziel: 7, stand: s.serie(am: datum, kalender: kalender), slimely: "s01"),
            .init(id: "spruenge", titel: "50 Denksprünge", ziel: 50, stand: s.spruenge, slimely: "weltall"),
            .init(id: "debatten", titel: "Fünf Debatten", ziel: 5, stand: s.debattiert.count, slimely: "reden"),
            .init(id: "spiel", titel: "Zehnmal ans Ziel gesprungen", ziel: 10, stand: s.spieleGewonnen, slimely: "s03"),
        ] + i.bereiche.filter { !$0.kurse.isEmpty }.map { b in
            let t = b.kurse.flatMap(\.themen)
            return .init(id: b.id, titel: b.titel, ziel: t.count, stand: s.geschafft(t), slimely: b.slimely)
        }
    }
}
