import Foundation

public struct Bereich: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let titel: String
    public let slimely: String
    public let kurse: [Kurs]
}

/// Ein Kurs ist eine geordnete Reihe von Themen, zum Beispiel Mercedes.
public struct Kurs: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let titel: String
    public let themen: [Thema]
}

public enum Typ: String, Codable, CaseIterable, Sendable {
    case auto, waffe, marke, person, buch, musik, kunstwerk, film, bauwerk, ort, land, epoche, ereignis, krieg, krimi
    case theorie, raetsel, debatte, genuss, spiel, sport, technik, erfindung, konzept, recht, staat
    case religion, mythos, brauch, benehmen, sprache

    /// Welche Bildart oben auf die Seite gehört, solange nichts anderes angegeben ist.
    public var medium: Medium {
        switch self {
        case .auto, .waffe: .modell
        case .marke: .logo
        case .musik: .ton
        case .land, .ort, .krieg, .krimi, .epoche: .karte
        case .spiel: .brett
        case .technik, .erfindung: .schnittbild
        case .person: .portraet
        case .kunstwerk: .gemaelde
        default: .bild
        }
    }

    /// Überschriften der Abschnitte. Der Aufbau ist überall gleich, nur die Namen passen sich an.
    public func titel(_ a: Abschnitt) -> String {
        switch (a, self) {
        case (.zeitstrahl, .person): "Lebenslauf"
        case (.zeitstrahl, .krimi): "Von der Tat bis zum Urteil"
        case (.zeitstrahl, .theorie), (.zeitstrahl, .buch), (.zeitstrahl, .musik): "Entstehung"
        case (.zeitstrahl, .auto): "Generationen und Facelifts"
        case (.zeitstrahl, _): "Zeitstrahl"
        case (.aufbau, .person): "Was sie oder er geleistet hat"
        case (.aufbau, .land): "Staat, Wirtschaft, Regionen"
        case (.aufbau, .krieg): "Ursachen und Beteiligte"
        case (.aufbau, .krimi): "Tatort und Route"
        case (.aufbau, .theorie): "Die Behauptung"
        case (.aufbau, .buch), (.aufbau, .film): "Handlung"
        case (.aufbau, .genuss): "Herstellung und Inhaltsstoffe"
        case (.aufbau, .spiel), (.aufbau, .sport): "Regeln"
        case (.aufbau, .auto), (.aufbau, .waffe), (.aufbau, .technik), (.aufbau, .marke): "Technik"
        case (.aufbau, _): "Aufbau"
        case (.varianten, .person): "Werke und Ämter"
        case (.varianten, .land): "Regionen und Städte"
        case (.varianten, .krieg): "Phasen und Schlachten"
        case (.varianten, .krimi): "Verdächtige und Theorien"
        case (.varianten, .buch), (.varianten, .musik): "Fassungen und Verfilmungen"
        case (.varianten, .genuss): "Sorten und Formate"
        case (.varianten, .spiel): "Eröffnungen und Spielarten"
        case (.varianten, .auto): "Modelle und Tuning"
        case (.varianten, .waffe): "Ausführungen"
        case (.wertung, .waffe): "Einsatz und Folgen"
        case (.varianten, _): "Varianten"
        case (.wertung, .person), (.wertung, .buch), (.wertung, .musik), (.wertung, .film): "Lob und Kritik"
        case (.wertung, .krieg): "Sichtweisen und Folgen"
        case (.wertung, .krimi): "Belegt und offen"
        case (.wertung, .theorie): "Angeführte Belege und Widerlegung"
        case (.wertung, .genuss): "Geschmack und Gesundheitsrisiken"
        case (.wertung, .land): "Stärken und Probleme"
        case (.wertung, _): "Vorteile und Nachteile"
        case (.steckbrief, _): "Steckbrief"
        case (.unbekannt, _): "Kaum bekannt"
        case (.geschichte, _): "Die Geschichte dazu"
        case (.verwandt, _): "Verwandtschaft"
        }
    }
}

public enum Medium: String, Codable, CaseIterable, Sendable {
    case modell, logo, ton, karte, brett, schnittbild, portraet, gemaelde, bild
    public var name: String {
        switch self {
        case .modell: "3D-Modell"
        case .logo: "Logo"
        case .ton: "Hörprobe"
        case .karte: "Karte"
        case .brett: "Spielbild"
        case .schnittbild: "Schnittbild oder 3D"
        case .portraet: "Porträt"
        case .gemaelde: "Gemälde"
        case .bild: "Bild"
        }
    }
}

public enum Abschnitt: String, CaseIterable, Sendable {
    case steckbrief, zeitstrahl, aufbau, varianten, wertung, unbekannt, geschichte, verwandt
}

/// Kleine Rechner und Simulationen, die ohne Bilder auskommen.
public enum Werkzeug: String, Codable, CaseIterable, Sendable {
    case zinseszins, rendite, roulette, ziegen, schneeball, schach, motor, europakarte
}

public struct Thema: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let titel: String
    public let typ: Typ
    public let kurz: String
    public let unbekannt: String?
    public let frage: String
    /// Die erste Antwort ist richtig, die App mischt beim Anzeigen.
    public let antworten: [String]
    /// Titel des Wikipedia-Artikels zum Weiterlesen, mit „en:“ davor für die englische Ausgabe
    public let wiki: String
    public let werkzeug: Werkzeug?

    public var wikiURL: URL? { Weiterlesen.wikipedia(wiki) }

    /// Frage als Schritt, damit Quiz und Wiederholung dieselbe Aufgabe zeigen.
    public var aufgabe: Schritt {
        .init(inhalt: .auswahl(frage: frage, antworten: antworten, richtig: 0, erklaerung: kurz))
    }
}

public struct Punkt: Codable, Hashable, Sendable {
    public let titel: String
    public let text: String
    public let thema: String?

    public init(titel: String, text: String, thema: String? = nil) {
        self.titel = titel
        self.text = text
        self.thema = thema
    }
}

/// Wie tief eine Seite geht. Gilt in der ganzen App.
public enum Stufe: String, CaseIterable, Sendable {
    case einstieg, mittel, profi
    public var name: String { ["Einstieg", "Mittel", "Profi"][Self.allCases.firstIndex(of: self)!] }

    public func zeigt(_ a: Abschnitt) -> Bool {
        switch a {
        case .steckbrief, .unbekannt, .geschichte, .verwandt: true
        case .zeitstrahl, .varianten, .wertung: self != .einstieg
        case .aufbau: self == .profi
        }
    }
}

/// Nachschlagewerk mit vielen kurzen Einträgen, zum Beispiel 100 Unternehmen.
public struct Katalog: Codable, Identifiable, Hashable, Sendable {
    public struct Gruppe: Codable, Hashable, Sendable {
        public let titel: String
        public let eintraege: [Eintrag]
    }
    public struct Eintrag: Codable, Hashable, Identifiable, Sendable {
        public let id: String
        public let titel: String
        public let unten: String
        public let text: String
        public let profi: String?
        public let wiki: String
        /// Vertiefung mit eigenen Überschriften, etwa „Nebenwirkungen und warum“
        public let abschnitte: [Punkt]?
        public let pro: [String]?
        public let contra: [String]?
        /// Erscheinungsjahr, falls die zweite Zeile damit beginnt
        public var jahr: Int? { Int(unten.prefix(4)) }
    }
    public let id: String
    public let bereich: String
    public let titel: String
    public let slimely: String
    public let gruppen: [Gruppe]
    public var eintraege: [Eintrag] { gruppen.flatMap(\.eintraege) }
    public var hatPoster: Bool { id == "filme" || id == "serien" }
}

public struct Fund: Hashable, Identifiable, Sendable {
    public let katalog: Katalog
    public let eintrag: Katalog.Eintrag
    public var id: String { katalog.id + "/" + eintrag.id }
}

public enum Weiterlesen {
    /// Springt direkt zum Artikel. Heißt er etwas anders, zeigt Wikipedia die passende Suche statt eines Fehlers.
    public static func wikipedia(_ titel: String) -> URL? {
        let englisch = titel.hasPrefix("en:")
        return adresse("https://\(englisch ? "en" : "de").wikipedia.org/w/index.php", ["search": englisch ? String(titel.dropFirst(3)) : titel, "go": "Go"])
    }

    public static func englisch(_ titel: String) -> URL? { adresse("https://en.wikipedia.org/w/index.php", ["search": titel]) }
    public static func video(_ titel: String) -> URL? { adresse("https://www.youtube.com/results", ["search_query": titel]) }

    static func adresse(_ basis: String, _ werte: [String: String]) -> URL? {
        var c = URLComponents(string: basis)
        c?.queryItems = werte.sorted { $0.key < $1.key }.map { .init(name: $0.key, value: $0.value) }
        // Ein Plus im Titel würde sonst als Leerzeichen gelesen.
        let anfrage = c?.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        c?.percentEncodedQuery = anfrage
        return c?.url
    }
}

public struct Zusatzfrage: Codable, Hashable, Sendable {
    public let frage: String
    public let antworten: [String]
    public let erklaerung: String
}

/// Ausgeschriebene Themenseite. Alles ist freiwillig, was fehlt, zeigt die App als offen.
public struct Seite: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let stand: String
    public let modelle: [String]?
    public let steckbrief: [Punkt]?
    public let zeitstrahl: [Punkt]?
    public let aufbau: [Punkt]?
    public let varianten: [Punkt]?
    public let gut: [String]?
    public let schlecht: [String]?
    public let unbekannt: [Punkt]?
    public let geschichte: Punkt?
    public let verwandt: [Punkt]?
    public let fragen: [Zusatzfrage]?
    /// Nur gemeinfreie Texte, etwa von Goethe oder Schiller
    public let original: Punkt?
    public let quellen: [Quelle]

    public func hat(_ a: Abschnitt) -> Bool {
        switch a {
        case .steckbrief: steckbrief != nil
        case .zeitstrahl: zeitstrahl != nil
        case .aufbau: aufbau != nil
        case .varianten: varianten != nil
        case .wertung: gut != nil || schlecht != nil
        case .unbekannt: unbekannt != nil
        case .geschichte: geschichte != nil
        case .verwandt: verwandt != nil
        }
    }
}

/// Verbindung zweier Themen. Der Satz funktioniert in beide Richtungen.
public struct Sprung: Codable, Hashable, Sendable {
    public let a: String
    public let b: String
    public let satz: String
}

public struct Lied: Codable, Hashable, Identifiable, Sendable {
    public let thema: String
    public let titel: String
    public let von: String
    public let worum: String
    /// Kennung im Apple-Katalog. Darüber lädt die App die offizielle Hörprobe.
    public let apple: Int?
    public var id: String { thema + titel }
}

/// Selbst recherchierter Text zu einer Seite im Verzeichnis, das Wichtigste zuerst
public struct Topseite: Codable, Hashable, Sendable {
    public let abschnitte: [Punkt]
    public let quellen: [Quelle]
    /// Ausführliche Seiten haben mindestens sechs Abschnitte, die übrigen nur ein paar Hinweise.
    public var ausfuehrlich: Bool { abschnitte.count >= 6 }
    public func zeigt(_ s: Stufe) -> ArraySlice<Punkt> { abschnitte.prefix(!ausfuehrlich || s == .profi ? 99 : s == .mittel ? 5 : 2) }
}

public struct Automodell: Codable, Hashable, Sendable {
    public let titel: String
    public let urheber: String
    public let lizenz: String
    public let quelle: String
    public let geaendert: String
    /// Titel im Verzeichnis, auf dessen Seite das Modell steht
    public let seite: String?
    /// Wie weit das Modell zum Betrachter kippt, wenn man von oben hineinsehen muss
    public let neigung: Float?
    /// Namen der Teile im Modell, die umlackiert werden
    public let lack: [String]
}

public struct Inhalte: Sendable {
    public let bereiche: [Bereich]
    public let spruenge: [Sprung]
    public let vertiefungen: [String: Vertiefung]
    public let seiten: [String: Seite]
    public let debatten: [Debatte]
    public let lieder: [Lied]
    public let partien: [Partie]
    public let europa: Europakarte
    public let motorTeile: [String: String]
    public let modelle: [String: Automodell]
    public let kataloge: [Katalog]
    /// Fachbegriffe je Kurs-id
    public let begriffe: [String: [Punkt]]
    /// Vertiefter Text je Thema-id
    public let profi: [String: String]
    public let welt: Weltkarte
    public let deutschland: Deutschlandkarte
    public let routen: [Route]
    /// Je Titel im Verzeichnis
    public let top: [String: Topseite]
    public let mythen: [Mythos]
    /// Wie die Stimme Namen und Fremdwörter sprechen soll
    public let aussprache: [String: String]
    public let schnellkurse: [Schnellkurs]
    /// „12-27“ zu Ereignissen und Geburtstagen aus dem Verzeichnis
    public let jahrestage: [String: [Jahrestag]]
    /// Wikipedia-Titel zu Posteradresse. Die Bilder sind geschützt, deshalb steckt nur die Adresse in der App.
    public let poster: [String: String]
    public let themen: [Thema]
    private let nachId: [String: Thema]
    private let ort: [String: (Bereich, Kurs)]
    public let netz: Sprungnetz

    /// `ordner` ist Content im Repo oder im App-Bundle.
    public init(ordner: URL) throws {
        let d = JSONDecoder()
        func lies<T: Decodable>(_ typ: T.Type, _ url: URL) throws -> T {
            do { return try d.decode(typ, from: Data(contentsOf: url)) }
            catch { throw InhaltsFehler(datei: url.lastPathComponent, grund: "\(error)") }
        }
        func datei<T: Decodable>(_ typ: T.Type, _ name: String) throws -> T { try lies(typ, ordner.appendingPathComponent(name)) }
        func alle<T: Decodable>(_ typ: T.Type, _ name: String) throws -> [T] {
            try FileManager.default.contentsOfDirectory(at: ordner.appendingPathComponent(name), includingPropertiesForKeys: nil)
                .filter { $0.pathExtension == "json" }.sorted { $0.lastPathComponent < $1.lastPathComponent }
                .map { try lies(typ, $0) }
        }
        self.init(
            bereiche: try datei([Bereich].self, "themen.json"),
            spruenge: try datei([Sprung].self, "spruenge.json"),
            vertiefungen: try alle(Vertiefung.self, "vertiefung"),
            seiten: try alle(Seite.self, "seiten"),
            debatten: try alle(Debatte.self, "debatten"),
            lieder: try datei([Lied].self, "lieder.json"),
            partien: try datei([Partie].self, "partien.json"),
            europa: try datei(Europakarte.self, "europa.json"),
            motorTeile: try datei([String: String].self, "motor-teile.json"),
            modelle: try datei([String: Automodell].self, "modelle-herkunft.json"),
            kataloge: try alle(Katalog.self, "kataloge"),
            begriffe: try datei([String: [Punkt]].self, "fachbegriffe.json"),
            profi: try datei([String: String].self, "profi.json"),
            welt: try datei(Weltkarte.self, "welt.json"),
            deutschland: try datei(Deutschlandkarte.self, "deutschland.json"),
            routen: try datei([Route].self, "routen.json"),
            top: try datei([String: Topseite].self, "top.json"),
            mythen: try datei([Mythos].self, "mythen.json"),
            aussprache: try datei([String: String].self, "aussprache.json"),
            poster: try datei([String: String].self, "poster.json"),
            schnellkurse: try alle(Schnellkurs.self, "schnellkurse"),
            jahrestage: try datei([String: [Jahrestag]].self, "jahrestage.json"))
    }

    private init(bereiche: [Bereich], spruenge: [Sprung], vertiefungen: [Vertiefung], seiten: [Seite], debatten: [Debatte], lieder: [Lied],
                 partien: [Partie], europa: Europakarte, motorTeile: [String: String], modelle: [String: Automodell],
                 kataloge: [Katalog], begriffe: [String: [Punkt]], profi: [String: String],
                 welt: Weltkarte, deutschland: Deutschlandkarte, routen: [Route], top: [String: Topseite], mythen: [Mythos], aussprache: [String: String], poster: [String: String],
                 schnellkurse: [Schnellkurs], jahrestage: [String: [Jahrestag]]) {
        self.schnellkurse = schnellkurse
        self.jahrestage = jahrestage
        self.poster = poster
        self.bereiche = bereiche
        self.spruenge = spruenge
        self.vertiefungen = Dictionary(vertiefungen.map { ($0.id, $0) }) { a, _ in a }
        self.seiten = Dictionary(seiten.map { ($0.id, $0) }) { a, _ in a }
        self.debatten = debatten
        self.lieder = lieder
        self.partien = partien
        self.europa = europa
        self.motorTeile = motorTeile
        self.modelle = modelle
        self.kataloge = kataloge
        self.begriffe = begriffe
        self.profi = profi
        self.welt = welt
        self.deutschland = deutschland
        self.routen = routen
        self.top = top
        self.mythen = mythen
        self.aussprache = aussprache
        themen = bereiche.flatMap { $0.kurse.flatMap(\.themen) }
        nachId = Dictionary(themen.map { ($0.id, $0) }) { a, _ in a }
        var wo: [String: (Bereich, Kurs)] = [:]
        for b in bereiche { for k in b.kurse { for t in k.themen { wo[t.id] = (b, k) } } }
        ort = wo
        netz = Sprungnetz(spruenge)
    }

    /// Platzhalter, bis die App die echten Inhalte geladen hat.
    public static let leer = Inhalte(bereiche: [], spruenge: [], vertiefungen: [], seiten: [], debatten: [], lieder: [], partien: [],
                                     europa: .init(breite: 1, hoehe: 1, stand: "", laender: []), motorTeile: [:], modelle: [:], kataloge: [], begriffe: [:], profi: [:],
                                     welt: .leer, deutschland: .leer, routen: [], top: [:], mythen: [], aussprache: [:], poster: [:], schnellkurse: [], jahrestage: [:])

    public func thema(_ id: String) -> Thema? { nachId[id] }
    /// Kennung des 3D-Modells zu einer Seite im Verzeichnis
    public func poster(zu titel: String) -> URL? { poster[titel].flatMap(URL.init(string:)) }
    public func modell(seite: String) -> String? { modelle.first { $0.value.seite == seite }?.key }
    public func bereich(von id: String) -> Bereich? { ort[id]?.0 }
    public func kurs(von id: String) -> Kurs? { ort[id]?.1 }
    public func debatten(zu id: String) -> [Debatte] { debatten.filter { $0.thema == id } }
    public func lieder(zu id: String) -> [Lied] { lieder.filter { $0.thema == id } }

    /// Nächstes Thema im selben Kurs
    public func nach(_ id: String) -> Thema? {
        guard let t = kurs(von: id)?.themen, let i = t.firstIndex(where: { $0.id == id }), i + 1 < t.count else { return nil }
        return t[i + 1]
    }

    /// Jeden Tag ein anderes Thema, am selben Tag immer dasselbe.
    /// Aus den gewählten Bereichen, solange dort genug Themen liegen
    public func themaDesTages(_ datum: Date, interessen: [String], kalender: Calendar = .current) -> Thema {
        let t = bereiche.filter { interessen.contains($0.id) }.flatMap(\.kurse).flatMap(\.themen)
        guard t.count >= 14 else { return themaDesTages(datum, kalender: kalender) }
        let tag = kalender.dateComponents([.day], from: Date(timeIntervalSinceReferenceDate: 0), to: kalender.startOfDay(for: datum)).day ?? 0
        var weite = 37 % t.count
        while weite < 1 || Self.ggt(weite, t.count) != 1 { weite += 1 }
        return t[((tag % t.count + t.count) % t.count) * weite % t.count]
    }

    public func themaDesTages(_ datum: Date, kalender: Calendar = .current) -> Thema {
        let tag = kalender.dateComponents([.day], from: Date(timeIntervalSinceReferenceDate: 0), to: kalender.startOfDay(for: datum)).day ?? 0
        // Schrittweite ohne gemeinsamen Teiler mit der Anzahl: erst nach allen Themen kommt eines wieder.
        let n = themen.count
        var weite = 101 % n
        while weite < 1 || Self.ggt(weite, n) != 1 { weite += 1 }
        return themen[((tag % n + n) % n) * weite % n]
    }

    static func ggt(_ a: Int, _ b: Int) -> Int { b == 0 ? a : ggt(b, a % b) }

    /// Sucht in Titeln zuerst, dann in Kursnamen und Kurztexten.
    public func suche(_ text: String) -> [Thema] {
        let s = Self.falte(text.trimmingCharacters(in: .whitespaces))
        guard !s.isEmpty else { return [] }
        func rang(_ t: Thema) -> Int? {
            let titel = Self.falte(t.titel)
            if titel.hasPrefix(s) { return 0 }
            if titel.contains(s) { return 1 }
            if let k = kurs(von: t.id), Self.falte(k.titel).contains(s) { return 2 }
            return Self.falte(t.kurz).contains(s) ? 3 : nil
        }
        return themen.enumerated().compactMap { i, t in rang(t).map { ($0, i, t) } }
            .sorted { ($0.0, $0.1) < ($1.0, $1.1) }.map(\.2)
    }

    public func eintrag(_ katalog: String, _ id: String) -> Fund? {
        kataloge.first { $0.id == katalog }.flatMap { k in k.eintraege.first { $0.id == id }.map { Fund(katalog: k, eintrag: $0) } }
    }

    public func kataloge(in bereich: String) -> [Katalog] { kataloge.filter { $0.bereich == bereich } }

    public func sucheEintraege(_ text: String) -> [Fund] {
        let s = Self.falte(text.trimmingCharacters(in: .whitespaces))
        guard s.count > 1 else { return [] }
        let alle = kataloge.flatMap { k in k.eintraege.map { Fund(katalog: k, eintrag: $0) } }
        let imTitel = alle.filter { Self.falte($0.eintrag.titel).contains(s) }
        return imTitel + alle.filter { !Self.falte($0.eintrag.titel).contains(s) && Self.falte($0.eintrag.text).contains(s) }
    }

    static func falte(_ s: String) -> String { s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "de_DE")) }

    /// Aufgabe zu einer Lernkarte: entweder die Frage der Themenseite oder ein Schritt aus einer Lektion.
    public func aufgabe(lektion: String, schritt: Int) -> Schritt? {
        if let t = thema(lektion) {
            if schritt == 0 { return t.aufgabe }
            guard let f = seiten[lektion]?.fragen, f.indices.contains(schritt - 1) else { return nil }
            return .init(inhalt: .auswahl(frage: f[schritt - 1].frage, antworten: f[schritt - 1].antworten, richtig: 0, erklaerung: f[schritt - 1].erklaerung))
        }
        for v in vertiefungen.values {
            if let l = v.lektionen.first(where: { $0.id == lektion }) {
                return l.schritte.indices.contains(schritt) && l.schritte[schritt].istAufgabe ? l.schritte[schritt] : nil
            }
        }
        return nil
    }

    /// Zehn Fragen, die ganze Woche dieselben. Gelerntes kommt bevorzugt, der Rest ist neu.
    public func wochenquiz(_ datum: Date, fertig: Set<String>, kalender: Calendar = .current) -> [Thema] {
        let k = kalender.dateComponents([.weekOfYear, .yearForWeekOfYear], from: datum)
        var zufall = Zufall(UInt64((k.yearForWeekOfYear ?? 0) * 100 + (k.weekOfYear ?? 0)))
        let gemischt = themen.shuffled(using: &zufall)
        let gelernt = gemischt.filter { fertig.contains($0.id) }.prefix(6)
        let rest = gemischt.filter { t in !gelernt.contains { $0.id == t.id } }.prefix(10 - gelernt.count)
        return Array(gelernt) + Array(rest)
    }
}

public struct InhaltsFehler: Error, CustomStringConvertible {
    public let datei: String
    public let grund: String
    public var description: String { "\(datei): \(grund)" }
}

/// Zufall mit festem Startwert, damit Tests und Wochenquiz gleich bleiben (SplitMix64).
public struct Zufall: RandomNumberGenerator, Sendable {
    private var s: UInt64
    public init(_ start: UInt64) { s = start }
    public mutating func next() -> UInt64 {
        s &+= 0x9E37_79B9_7F4A_7C15
        var z = s
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
