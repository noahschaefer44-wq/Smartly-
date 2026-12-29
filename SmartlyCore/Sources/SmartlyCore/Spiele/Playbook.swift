import Foundation

/// Sammelkarten zu Psychologie, Denken, Reden und Strategie. Quelle: Content/playbook.txt, die Fälle dazu stehen bei den Lektionen.
/// Jede Karte hat drei Sterne: selbst erlebt, wiedererkannt, draußen ausprobiert.
public struct Playbook: Sendable {
    public struct Karte: Identifiable, Hashable, Sendable {
        public let id: String
        public internal(set) var bild = "", szenen: [String] = [], mission = ""
    }
    public struct Deck: Identifiable, Hashable, Sendable {
        public let id: String, titel: String, unten: String, szene: String, farbe: UInt32
        public internal(set) var karten: [Karte] = []
    }
    public enum Stern: Int, CaseIterable, Sendable { case play, spot, real
        public func kennung(_ karte: String) -> String { switch self { case .play: karte; case .spot: "spot:" + karte; case .real: "real:" + karte } }
    }
    public private(set) var decks: [Deck] = []

    public init() {}
    public init(_ text: String) throws {
        for (n, roh) in text.components(separatedBy: "\n").enumerated() {
            let z = roh.trimmingCharacters(in: .whitespaces)
            if z.isEmpty || z.hasPrefix("#") { continue }
            func f(_ t: String) -> Lehrstunde.Fehler { .init(description: "Playbook, Zeile \(n + 1): \(t)") }
            if z.hasPrefix("*") {
                let t = z.dropFirst().split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) }
                guard t.count == 5, let c = UInt32(t[4], radix: 16) else { throw f("Deck braucht Kennung, Name, Unterzeile, Szene und Farbe") }
                decks.append(.init(id: t[0], titel: t[1], unten: t[2], szene: t[3], farbe: c))
                continue
            }
            guard var d = decks.last else { throw f("Zeile vor dem ersten Deck") }
            if z.hasPrefix("@") { d.karten.append(.init(id: z.dropFirst().trimmingCharacters(in: .whitespaces))) } else {
                guard var k = d.karten.last, let i = z.firstIndex(of: " ") else { throw f("Zeile vor der ersten Karte") }
                let rest = z[i...].trimmingCharacters(in: .whitespaces)
                switch z[..<i] {
                case "bild": k.bild = rest
                case "szene": k.szenen.append(rest)
                case "mission": k.mission = rest
                default: throw f("„\(z[..<i])“ kenne ich nicht")
                }
                d.karten[d.karten.count - 1] = k
            }
            decks[decks.count - 1] = d
        }
    }

    public func deck(_ id: String) -> Deck? { decks.first { $0.id == id } }
    public func deck(karte id: String) -> Deck? { decks.first { $0.karten.contains { $0.id == id } } }
    public func karte(_ id: String) -> Karte? { deck(karte: id)?.karten.first { $0.id == id } }
    public var alleKarten: [Karte] { decks.flatMap(\.karten) }

    // MARK: Sterne und Rang

    public static func sterne(_ karte: String, _ fertig: Set<String>) -> Int { Stern.allCases.count { fertig.contains($0.kennung(karte)) } }
    public static func naechster(_ karte: String, _ fertig: Set<String>) -> Stern? { Stern.allCases.first { !fertig.contains($0.kennung(karte)) } }
    public func sterne(_ d: Deck, _ fertig: Set<String>) -> Int { d.karten.reduce(0) { $0 + Self.sterne($1.id, fertig) } }
    public func sterne(_ fertig: Set<String>) -> Int { decks.reduce(0) { $0 + sterne($1, fertig) } }

    public static let raenge: [(ab: Int, name: String)] = [(0, "Rookie"), (8, "Player"), (25, "Strategist"), (55, "Mind Reader"), (95, "Mastermind"), (150, "Grandmaster")]
    public static func rang(_ sterne: Int) -> (name: String, ab: Int, bis: Int?) {
        let i = raenge.lastIndex { $0.ab <= sterne } ?? 0
        return (raenge[i].name, raenge[i].ab, i + 1 < raenge.count ? raenge[i + 1].ab : nil)
    }

    // MARK: Szenen erkennen

    public struct Frage: Hashable, Sendable { public let szene: String, richtig: String, auswahl: [String] }

    private func frage(_ szene: String, _ k: String, aus d: Deck, _ z: inout some RandomNumberGenerator) -> Frage {
        let andere = d.karten.map(\.id).filter { $0 != k }.shuffled(using: &z).prefix(3)
        return .init(szene: szene, richtig: k, auswahl: (andere + [k]).shuffled(using: &z))
    }
    /// Beide Szenen der Karte und zwei aus demselben Deck
    public func spot(_ karte: String, zufall z: inout some RandomNumberGenerator) -> [Frage] {
        guard let d = deck(karte: karte), let k = self.karte(karte) else { return [] }
        var l = k.szenen.map { frage($0, karte, aus: d, &z) }
        for a in d.karten.filter({ $0.id != karte }).shuffled(using: &z).prefix(2) { if let s = a.szenen.randomElement(using: &z) { l.append(frage(s, a.id, aus: d, &z)) } }
        return l.shuffled(using: &z)
    }
    /// Für den Boss: jede Karte des Decks, dann von vorn mit der anderen Szene
    public func boss(_ deck: String, zufall z: inout some RandomNumberGenerator) -> [Frage] {
        guard let d = self.deck(deck) else { return [] }
        let gemischt = d.karten.map { ($0.id, $0.szenen.shuffled(using: &z)) }.shuffled(using: &z)
        return (0..<2).flatMap { n in gemischt.compactMap { k, s in s.indices.contains(n) ? frage(s[n], k, aus: d, &z) : nil } }
    }
    public static let treffer = 6, herzen = 3

    /// Jeden Tag eine Szene, für alle dieselbe Reihenfolge
    public func heute(_ tag: Int) -> Frage? {
        let l = decks.flatMap { d in d.karten.flatMap { k in k.szenen.map { (d, k.id, $0) } } }
        guard !l.isEmpty else { return nil }
        var fest = Zufall(77)
        let x = l.shuffled(using: &fest)[((tag % l.count) + l.count) % l.count]
        var z = Zufall(UInt64(bitPattern: Int64(tag)))
        return frage(x.2, x.1, aus: x.0, &z)
    }
}
