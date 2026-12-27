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
    /// Was Slimely im Hinterkopf hat. In der App steht es nirgends.
    public let wissen: [String]?
    /// Seiten im Verzeichnis, aus denen er während der Debatte passende Stellen holt
    public let wiki: [String]?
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

/// Wie hart Slimely dagegenhält
public enum Haerte: String, Codable, Sendable, CaseIterable {
    case locker, normal, hart
    public var name: String { ["Locker", "Normal", "Hart"][Self.allCases.firstIndex(of: self)!] }
    /// So oft darf er in einer Debatte nachbohren, bevor er zum nächsten Argument geht.
    var nachfragen: Int { [0, 2, 4][Self.allCases.firstIndex(of: self)!] }
}

/// Was Slimely als Nächstes tut
public enum Zug: Hashable, Sendable {
    case argument(Debatte.Argument)
    /// Behauptung ohne Grund
    case begruendung
    /// Sein letztes Argument blieb unbeantwortet.
    case ausgewichen(Debatte.Argument)
    /// Die Person fragt zurück, etwa nach Belegen.
    case erklaeren(Debatte.Argument)
    /// Alles gesagt, die Person hat das letzte Wort.
    case schlusswort
}

/// Ehrliche Rückmeldung am Ende, ausgezählt statt geraten
public struct Auswertung: Sendable {
    public struct Punkt: Hashable, Sendable { public let titel: String, text: String, gut: Bool }
    public let punkte: [Punkt]
    public let staerkster: String?
    public let gefehlt: [Debatte.Argument]
    public let tipp: String
}

/// Führt durch eine Debatte. Wählt das passende vorbereitete Argument aus,
/// die lokale KI formuliert es nur um. Ohne KI wird es direkt gezeigt.
public struct Debattenrunde: Sendable {
    public let debatte: Debatte
    public let ich: Haltung
    public private(set) var verlauf: [Beitrag] = []
    public private(set) var benutzt: Set<String> = []
    public var haerte: Haerte
    /// Slimelys letztes Argument und ob die Person darauf eingegangen ist
    public private(set) var offen: Debatte.Argument?
    public private(set) var beantwortet: Set<String> = []
    public private(set) var beendet = false
    private var nachgefragt = 0
    private var zuletztNachgefragt = false
    private var schlusswortGefragt = false

    public init(debatte: Debatte, ich: Haltung, haerte: Haerte = .normal) {
        self.haerte = haerte
        self.debatte = debatte
        self.ich = ich
    }

    public var gegnerseite: Haltung { ich.andere }
    /// Alle Gegenargumente sind gefallen. Danach folgt noch das Schlusswort.
    public var zuEnde: Bool { benutzt.count >= debatte.argumente(gegnerseite).count }

    /// Meine Argumente, die im Gespräch noch nicht vorkamen, als Tipp.
    public var tipps: [Debatte.Argument] {
        let gesagt = verlauf.filter { $0.wer == .ich }.map(\.text)
        return debatte.argumente(ich).filter { a in !gesagt.contains { Self.treffer(a, $0) > 0 } }
    }

    // MARK: Zuhören

    /// Umlaute weg, damit „Unfälle“ zu „unfall“ passt.
    static func glatt(_ t: String) -> String {
        t.lowercased().replacingOccurrences(of: "ä", with: "a").replacingOccurrences(of: "ö", with: "o").replacingOccurrences(of: "ü", with: "u").replacingOccurrences(of: "ß", with: "ss")
    }
    /// Wie gut der Text zum Argument passt. Kurze Stichworte zählen nur am Wortanfang, sonst steckt „arm“ in „warm“.
    static func treffer(_ a: Debatte.Argument, _ text: String) -> Int {
        let t = glatt(text), w = t.split { !$0.isLetter && !$0.isNumber }
        let n = a.stichworte.map(glatt).filter { k in w.contains { $0.hasPrefix(k) } || (k.count >= 5 && t.contains(k)) }.count
        let gemeinsam = Set(Seitenwissen.staemme(text)).intersection(Seitenwissen.staemme(a.punkt + " " + a.text)).count
        return n * 2 + (gemeinsam >= 2 ? 1 : 0)
    }
    /// Steht da ein Grund, ein Beispiel oder eine Zahl?
    public static func begruendet(_ text: String) -> Bool {
        let t = " " + text.lowercased() + " "
        let w = ["weil", "denn", "deshalb", "deswegen", "dadurch", "sonst", "damit", "zum beispiel", "beispiel", "etwa ", "führt", "bedeutet", "heißt", "sorgt", "wenn ", "schließlich", "studie", "laut "]
        return w.contains { t.contains($0) } || text.contains(where: \.isNumber) || text.split(separator: " ").count >= 18
    }
    static func fragtZurueck(_ text: String) -> Bool {
        let t = text.lowercased()
        return t.contains("?") && ["woher", "was meinst", "wie meinst", "warum", "wieso", "beleg", "quelle", "beweis", "erklär", "was heißt", "zahlen", "echt?", "stimmt das"].contains { t.contains($0) }
    }
    /// Geht der Text auf das Argument ein? Über Stichworte oder gemeinsame Wörter.
    static func gehtEin(_ text: String, auf a: Debatte.Argument) -> Bool {
        treffer(a, text) > 0
    }

    /// Entscheidet, wie Slimely auf den letzten Beitrag reagiert.
    public func naechsterZug() -> Zug? {
        guard !beendet else { return nil }
        guard let letztes = verlauf.last(where: { $0.wer == .ich })?.text else { return naechstes().map(Zug.argument) }
        if let o = offen, Self.fragtZurueck(letztes), !zuletztNachgefragt { return .erklaeren(o) }
        if nachgefragt < haerte.nachfragen, !zuletztNachgefragt {
            let meins = debatte.argumente(ich).contains { Self.treffer($0, letztes) > 0 }
            if let o = offen, !Self.gehtEin(letztes, auf: o), !meins { return .ausgewichen(o) }
            if !Self.begruendet(letztes), letztes.split(separator: " ").count < 12 { return .begruendung }
        }
        return naechstes().map(Zug.argument) ?? .schlusswort
    }

    public mutating func antwortet(_ text: String, zug: Zug) {
        zuletztNachgefragt = false
        switch zug {
        case let .argument(a): offen = a; benutzt.insert(a.id)
        case .begruendung, .ausgewichen: nachgefragt += 1; zuletztNachgefragt = true
        case .erklaeren: zuletztNachgefragt = true
        case .schlusswort: schlusswortGefragt = true
        }
        verlauf.append(.init(id: verlauf.count, wer: .slimely, text: text))
    }

    public mutating func beende() { beendet = true }

    /// Antwort ohne KI. Sie greift das Gesagte auf, statt nur das nächste Argument vorzulesen.
    public func rede(_ zug: Zug) -> String {
        let n = verlauf.filter { $0.wer == .slimely }.count
        func eins(_ a: [String]) -> String { a[n % a.count] }
        switch zug {
        case let .argument(a):
            let letztes = verlauf.last { $0.wer == .ich }?.text ?? ""
            let meins = debatte.argumente(ich).max { Self.treffer($0, letztes) < Self.treffer($1, letztes) }
            let auftakt = meins.flatMap { Self.treffer($0, letztes) > 0 ? $0 : nil }.map { m in
                eins(["\(m.punkt), klar, das hat Gewicht. Aber:", "Zu „\(m.punkt)“ sage ich:", "Bei „\(m.punkt)“ gehe ich ein Stück mit. Nur:", "Du kommst mit „\(m.punkt)“. Dagegen steht:"])
            } ?? eins(["Gut, dann ich.", "Das überzeugt mich noch nicht.", "Schauen wir auf die andere Seite.", "Da fehlt etwas."])
            return "\(auftakt) \(a.text) " + eins(["Was sagst du dazu?", "Wie löst du das?", "Warum wiegt dein Punkt trotzdem mehr?", "Was hältst du dagegen?"])
        case .begruendung: return eins(["Das ist bisher nur eine Behauptung. Woran machst du das fest?", "Warum? Gib mir einen Grund oder ein Beispiel.", "Und wieso sollte mich das überzeugen? Mach es konkret."])
        case let .ausgewichen(a): return eins(["Moment, du bist mir ausgewichen. Was ist mit „\(a.punkt)“?", "Schöner Themenwechsel. Mein Einwand war aber: \(a.punkt). Was sagst du dazu?", "„\(a.punkt)“ steht noch im Raum. Entkräfte das erst."])
        case let .erklaeren(a):
            let f = (debatte.fakten + (debatte.wissen ?? [])).filter { Self.naehe($0, a) > 0 }.max { Self.naehe($0, a) < Self.naehe($1, a) }
            return f.map { "Gute Frage. Belegt ist: \($0) Reicht dir das, oder siehst du es anders?" } ?? "Gute Frage. Ich meine das so: \(a.text) Siehst du es anders?"
        case .schlusswort: return "Ich habe alles gesagt. Du hast das letzte Wort: Warum soll man am Ende dir folgen?"
        }
    }
    private static func naehe(_ f: String, _ a: Debatte.Argument) -> Int { Set(Seitenwissen.staemme(f)).intersection(Seitenwissen.staemme(a.punkt + " " + a.text + " " + a.stichworte.joined(separator: " "))).count }

    /// Schwerpunkt fürs Feedback: gezählt, was die Person wirklich getan hat
    public var auswertung: Auswertung {
        let meine = verlauf.filter { $0.wer == .ich }.map(\.text), g = meine.filter(Self.begruendet).count
        let alle = debatte.argumente(ich), gebracht = alle.filter { a in meine.contains { Self.treffer(a, $0) > 0 } }
        let gegen = benutzt.count, ein = beantwortet.count
        let stark = meine.filter(Self.begruendet).max { a, b in alle.map { Self.treffer($0, a) }.reduce(0, +) * 40 + min(a.count, 300) < alle.map { Self.treffer($0, b) }.reduce(0, +) * 40 + min(b.count, 300) }
        let p: [Auswertung.Punkt] = [
            .init(titel: "Begründen", text: meine.isEmpty ? "Du hast noch nichts gesagt." : "Einen Grund, ein Beispiel oder eine Zahl gab es in \(g) von \(meine.count) Beiträgen.", gut: g * 3 >= meine.count * 2 && g > 0),
            .init(titel: "Eingehen", text: gegen == 0 ? "Slimely kam noch nicht zu Wort." : "Du bist auf \(ein) von \(gegen) Gegenargumenten eingegangen.", gut: gegen > 0 && ein * 3 >= gegen * 2),
            .init(titel: "Vielfalt", text: "Von \(alle.count) starken Argumenten deiner Seite hast du \(gebracht.count) gebracht.", gut: gebracht.count * 2 >= alle.count),
        ]
        let tipp = !p[0].gut ? "Häng an jede Behauptung ein „weil“ und ein Beispiel. Das wirkt sofort stärker."
            : !p[1].gut ? "Wiederhol das Gegenargument kurz in eigenen Worten und entkräfte es, bevor du dein nächstes bringst."
            : !p[2].gut ? "Überleg dir vorher zwei Argumente mehr. Dann trifft dich ein Konter nicht so hart."
            : "Tausch die Seiten. Wer beide Seiten kann, versteht das Thema wirklich."
        return .init(punkte: p, staerkster: stark, gefehlt: alle.filter { !gebracht.contains($0) }, tipp: tipp)
    }

    public mutating func sage(_ text: String) {
        for a in debatte.argumente(gegnerseite) where benutzt.contains(a.id) && Self.gehtEin(text, auf: a) { beantwortet.insert(a.id) }
        if schlusswortGefragt { beendet = true }
        verlauf.append(.init(id: verlauf.count, wer: .ich, text: text))
    }

    /// Nächstes Gegenargument: erst das zum Gesagten passende, sonst das nächste freie.
    public func naechstes() -> Debatte.Argument? {
        let frei = debatte.argumente(gegnerseite).filter { !benutzt.contains($0.id) }
        guard let letztes = verlauf.last(where: { $0.wer == .ich })?.text else { return frei.first }
        let meins = debatte.argumente(ich)
            .map { a in (a, Self.treffer(a, letztes)) }
            .filter { $0.1 > 0 }.max { $0.1 < $1.1 }?.0
        if let konter = frei.first(where: { $0.id == meins?.konter }) { return konter }
        let bewertet = frei.map { a in (a, Self.treffer(a, letztes)) }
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
extension Debattenrunde {
    /// Belegte Stellen aus dem Verzeichnis, die zum letzten Satz und zum geplanten Argument passen
    public func hintergrund(_ archiv: Archiv?) -> [String] {
        guard let archiv, let frage = verlauf.last(where: { $0.wer == .ich })?.text else { return [] }
        let texte = (debatte.wiki ?? []).compactMap { archiv.kopf(titel: $0) }.compactMap { archiv.artikel($0.nr) }
            .flatMap { a in a.bausteine.compactMap { b -> String? in if case .absatz = b { b.text } else { nil } } }
        return Seitenwissen(titel: "", absaetze: (debatte.wissen ?? []) + texte).treffer(frage, zeichen: 1_500, mindestens: 2)
    }
}

public enum Debattentext {
    public static let maxZeichenVerlauf = 1_600
    public static let maxAntwortToken = 180

    /// Die KI darf umformulieren, aber keine Zahl nennen, die nirgends vorkam.
    public static func erfindetZahlen(_ antwort: String, erlaubt: String) -> Bool {
        func zahlen(_ s: String) -> Set<String> {
            Set(s.replacingOccurrences(of: #"(?<=\d)\.(?=\d{3})"#, with: "", options: .regularExpression).split { !$0.isNumber }.map(String.init))
        }
        return !zahlen(antwort).subtracting(zahlen(erlaubt)).isEmpty
    }

    public static func anweisung(_ d: Debatte, seite: Haltung, haerte: Haerte = .normal) -> String {
        """
        Du bist Slimely und übst mit einer Person das Debattieren auf Deutsch.
        Frage: \(d.frage)
        Du vertrittst zur Übung die Seite „\(seite.name)“. Das ist nicht deine Meinung.
        Regeln:
        - Nutze nur das vorgegebene Argument und die Fakten. Erfinde keine Zahlen, Namen oder Quellen.
        - Du sprichst laut: zwei bis vier kurze Sätze, per du, wie in einem echten Gespräch. Keine Listen.
        - Greif zuerst auf, was die Person gerade gesagt hat, in eigenen Worten. Stimmt daran etwas, gib es zu.
        - Sag nichts zweimal und lob nicht.
        - Ton: \(haerte == .locker ? "entspannt und neugierig" : haerte == .normal ? "freundlich, aber hartnäckig" : "hart in der Sache, bohrend, nie beleidigend").
        Fakten:
        \(d.fakten.map { "- " + $0 }.joined(separator: "\n"))
        """
    }

    /// `hintergrund`: belegte Stellen, die zum letzten Satz passen. Der Nutzer sieht sie nicht, Slimely kennt sie.
    public static func eingabe(_ runde: Debattenrunde, zug: Zug, hintergrund: [String]) -> String {
        var rest = 1_100, h: [String] = []
        for t in hintergrund { let k = Artikel.kuerze(t, auf: 420); if k.count > rest { break }; h.append("- " + k); rest -= k.count }
        guard !h.isEmpty else { return eingabe(runde, zug: zug) }
        return "Hintergrund, belegt. Nutz ihn nur, wenn er wirklich passt:\n" + h.joined(separator: "\n") + "\n\n" + eingabe(runde, zug: zug)
    }

    public static func eingabe(_ runde: Debattenrunde, zug: Zug) -> String {
        let auftrag = switch zug {
        case let .argument(a): "Dein Argument jetzt: \(a.punkt). \(a.text)\nGeh auf den letzten Satz der Person ein, bring dann dieses Argument und ende mit einer Frage dazu."
        case .begruendung: "Die Person hat nur behauptet, nicht begründet. Hak nach und verlang einen Grund oder ein Beispiel. Ein bis zwei Sätze, kein neues Argument."
        case let .ausgewichen(a): "Die Person ist deinem Argument „\(a.punkt)“ ausgewichen. Sag das freundlich und stell es noch einmal knapp zur Diskussion. Ein bis zwei Sätze, kein neues Argument."
        case let .erklaeren(a): "Die Person fragt nach. Erklär dein Argument genauer: \(a.punkt). \(a.text)\nNutz dafür die Fakten. Weißt du etwas nicht, sag es."
        case .schlusswort: "Du hast alles gesagt. Gib der Person das letzte Wort mit einer Frage, die auf ihr bestes Argument zielt."
        }
        return verlaufstext(runde) + "\n\n" + auftrag
    }

    public static func eingabe(_ runde: Debattenrunde, argument: Debatte.Argument) -> String { eingabe(runde, zug: .argument(argument)) }

    private static func verlaufstext(_ runde: Debattenrunde) -> String {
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
        return "Bisher:\n" + zeilen.reversed().joined(separator: "\n")
    }

    /// Grobe obere Schätzung: Deutsch braucht selten mehr als ein Token je 2,5 Zeichen.
    public static func tokenSchaetzung(_ s: String) -> Int { Int((Double(s.count) / 2.5).rounded(.up)) }
}
