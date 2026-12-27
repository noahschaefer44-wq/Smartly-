import Foundation

/// Slimely in der Ecke: kennt die offene Seite, beantwortet Fragen dazu oder nimmt die Gegenseite ein.
public enum Eckmodus: String, CaseIterable, Sendable {
    case frage, gegenseite
    public var name: String { self == .frage ? "Fragen" : "Gegenseite" }
}

/// Was auf der offenen Seite steht, in Häppchen zerlegt. Daraus sucht die Ecke die passenden Stellen heraus.
public struct Seitenwissen: Sendable {
    public let titel: String
    public let absaetze: [String]
    public let kritik: [String]
    public let dafuer: [String]

    public init(titel: String, absaetze: [String], kritik: [String] = [], dafuer: [String] = []) {
        self.titel = titel
        self.absaetze = absaetze.filter { $0.count > 20 }
        self.kritik = kritik
        self.dafuer = dafuer
    }

    static let stopp: Set<String> = ["erzahl", "mir", "mich", "dir", "uber", "mehr", "sag", "sage", "erzahle", "etwas", "erklar", "erklare", "bitte", "weisst", "kennst", "magst", "lass", "reden", "sprechen", "thema", "der", "die", "das", "und", "oder", "aber", "nicht", "eine", "einen", "einem", "einer", "ist", "sind", "war", "wie", "was", "wer", "warum", "wieso", "wann", "wo", "auch", "noch", "man", "kann", "hat", "haben", "wird", "werden", "sich", "dass", "mit", "von", "für", "denn", "eigentlich", "doch", "mal", "mir", "dir", "ich", "du", "es", "sie", "er", "zu", "auf", "im", "in", "an", "den", "dem", "des", "gibt", "viel", "mehr", "sehr"]

    /// Wortstämme grob über die ersten sechs Buchstaben. Reicht, um „gefährlich“ und „Gefährlichkeit“ zu verbinden.
    static func staemme(_ t: String) -> [String] {
        Inhalte.falte(t).split { !$0.isLetter && !$0.isNumber }.map(String.init).filter { $0.count > 2 && !stopp.contains($0) }.map { String($0.prefix(6)) }
    }

    /// Stellen der Seite, die zur Frage passen. Ohne Treffer der Anfang der Seite.
    public func passend(_ frage: String, zeichen: Int = 2_600) -> [String] {
        let f = treffer(frage, zeichen: zeichen)
        return f.isEmpty ? absaetze.prefix(2).map { Artikel.kuerze($0, auf: 500) } : f
    }

    /// Nur echte Treffer. `mindestens`: so viele verschiedene Wörter müssen übereinstimmen.
    public func treffer(_ frage: String, zeichen: Int = 2_600, mindestens: Int = 1) -> [String] {
        let w = Set(Self.staemme(frage)).subtracting(Self.staemme(titel))
        var haeufig: [String: Int] = [:]
        let zerlegt = absaetze.map { Set(Self.staemme($0)) }
        for z in zerlegt { for x in z where w.contains(x) { haeufig[x, default: 0] += 1 } }
        // Seltene Wörter sagen mehr aus als häufige.
        var bewertet: [(Int, Double)] = []
        for (i, z) in zerlegt.enumerated() {
            var p = 0.0
            for x in z.intersection(w) { p += 0.3 + 1 / Double(haeufig[x] ?? 1) }
            if p > 0, z.intersection(w).count >= mindestens { bewertet.append((i, p)) }
        }
        bewertet.sort { $0.1 == $1.1 ? $0.0 < $1.0 : $0.1 > $1.1 }
        var rest = zeichen, funde: [String] = []
        for (i, _) in bewertet.prefix(6) {
            let t = Artikel.kuerze(absaetze[i], auf: 700)
            if t.count > rest { break }
            funde.append(t)
            rest -= t.count
        }
        return funde
    }
}

public struct Eckgespraech: Sendable {
    public struct Satz: Identifiable, Hashable, Sendable {
        public let id: Int
        public let vonMir: Bool
        public let text: String
    }

    public let wissen: Seitenwissen
    public var modus: Eckmodus
    public private(set) var verlauf: [Satz] = []
    private var gebracht: Set<String> = []

    public init(wissen: Seitenwissen, modus: Eckmodus = .frage) {
        self.wissen = wissen
        self.modus = modus
    }

    public mutating func sage(_ t: String) { verlauf.append(.init(id: verlauf.count, vonMir: true, text: t)) }
    public mutating func antwortet(_ t: String) {
        // Was die KI schon verarbeitet hat, soll beim nächsten Mal nicht wieder vorn stehen.
        if modus == .gegenseite, let e = einwaende.first, Set(Seitenwissen.staemme(e)).intersection(Seitenwissen.staemme(t)).count >= 4 { gebracht.insert(e) }
        verlauf.append(.init(id: verlauf.count, vonMir: false, text: t))
    }

    public static let maxAntwortToken = 260

    /// 4.096 Token reichen für alles zusammen, deshalb sind die Längen fest begrenzt.
    public var anweisung: String {
        let gemeinsam = """
        Du bist Slimely, ein kluger, direkter Gesprächspartner. Du sprichst Deutsch, per du, höchstens vier kurze Sätze, wie in einem echten Gespräch und ohne Listen.
        Thema ist die Seite „\(wissen.titel)“. Benutze nur, was in den Auszügen steht. Steht etwas nicht drin, sag das offen. Erfinde keine Zahlen, Namen oder Quellen.
        Auch schwierige und umstrittene Themen besprichst du offen, sachlich und ohne Belehrung.
        """
        return switch modus {
        case .frage: gemeinsam + "\nBeantworte die Frage. Wo sich Fachleute uneinig sind, nenn beide Seiten."
        case .gegenseite: gemeinsam + "\nNimm die Gegenseite zu dem ein, was die Person sagt, und bring das stärkste Argument aus den Auszügen. Ist etwas eindeutig belegt, sag zuerst, dass es belegt ist, und nenn dann den besten ernsthaften Einwand. Greif zuerst auf, was die Person gesagt hat. Wiederhol keinen Einwand aus dem bisherigen Gespräch. Ende mit einer Rückfrage."
        }
    }

    /// Einwände, die noch nicht kamen, die passendsten zum letzten Satz zuerst
    private var einwaende: [String] {
        let w = Set(Seitenwissen.staemme(verlauf.last(where: \.vonMir)?.text ?? "")).subtracting(Seitenwissen.staemme(wissen.titel))
        return (wissen.kritik + wissen.dafuer).filter { !gebracht.contains($0) }.enumerated()
            .map { (n: $0, t: $1, p: w.intersection(Seitenwissen.staemme($1)).count) }.sorted { ($1.p, $0.n) < ($0.p, $1.n) }.map(\.t)
    }

    public var eingabe: String {
        let letztes = verlauf.last(where: \.vonMir)?.text ?? ""
        var stellen = wissen.passend(letztes, zeichen: modus == .frage ? 2_600 : 1_600)
        if modus == .gegenseite { stellen = einwaende.prefix(4).map { Artikel.kuerze($0, auf: 350) } + stellen.prefix(2) }
        let bisher = verlauf.dropLast().suffix(4).map { ($0.vonMir ? "Person: " : "Du: ") + Artikel.kuerze($0.text, auf: 280) }.joined(separator: "\n")
        return "Auszüge:\n" + stellen.map { "- " + $0 }.joined(separator: "\n") + (bisher.isEmpty ? "" : "\n\nBisher:\n" + bisher) + "\n\nPerson: " + Artikel.kuerze(letztes, auf: 500)
    }

    /// Ohne lokale KI kommen die passenden Stellen im Wortlaut. Das ist weniger gesprächig, aber nie erfunden.
    public mutating func ohneKI() -> String {
        let letztes = verlauf.last(where: \.vonMir)?.text ?? ""
        if modus == .gegenseite {
            guard !wissen.kritik.isEmpty else { return "Auf dieser Seite steht keine Gegenposition. Frag mich lieber etwas dazu." }
            guard let e = einwaende.first(where: { wissen.kritik.contains($0) }) else { return "Mehr Einwände nennt die Seite nicht. Was überzeugt dich davon am wenigsten?" }
            gebracht.insert(e)
            return e
        }
        return wissen.passend(letztes).prefix(2).map { Artikel.kuerze($0, auf: 420) }.joined(separator: "\n\n")
    }
}

/// Aussage zum Wischen: Mythos oder wahr?
public struct Mythos: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let aussage: String
    public let wahr: Bool
    public let erklaerung: String
    public let bereich: String
}

public struct Mythenrunde: Sendable {
    public let karten: [Mythos]
    public private(set) var antworten: [Bool] = []
    public init(_ alle: [Mythos], anzahl: Int = 12, zufall: inout some RandomNumberGenerator) { karten = Array(alle.shuffled(using: &zufall).prefix(anzahl)) }
    public var aktuelle: Mythos? { antworten.count < karten.count ? karten[antworten.count] : nil }
    public var richtig: Int { zip(karten, antworten).filter { $0.wahr == $1 }.count }
    /// Gibt zurück, ob die Antwort stimmt.
    @discardableResult public mutating func antworte(_ wahr: Bool) -> Bool {
        guard let k = aktuelle else { return false }
        antworten.append(wahr)
        return k.wahr == wahr
    }
}
