import Foundation

/// Das große Verzeichnis: zehntausende Seiten aus der deutschen Wikipedia, komplett auf dem Gerät.
/// Im Speicher liegt nur das Register. Texte und Bilder werden erst beim Öffnen aus den Paketen geholt.
public struct Seitenkopf: Identifiable, Hashable, Sendable {
    public let nr: Int
    public let titel: String
    public let unten: String
    public let rubrik: Int
    /// Baujahr, Ereignisjahr oder Geburtsjahr. Vor Christus negativ.
    public let jahr: Int?
    public let ende: Int?
    public let istPerson: Bool
    /// ISO-Kürzel mit drei Buchstaben, passend zur Weltkarte
    public let land: String?
    public let breite: Double?
    public let laenge: Double?
    /// Oben stehen die bekanntesten Seiten.
    public let rang: Int
    public let grossesBild: Bool
    public let bild: Bildort?
    /// Textblock und Platz darin. Mehrere Seiten sind zusammen gepackt, das spart ein Viertel.
    let ab: Int
    let gross: Int
    let platz: Int
    public var id: Int { nr }

    public static func == (a: Self, b: Self) -> Bool { a.nr == b.nr }
    public func hash(into h: inout Hasher) { h.combine(nr) }
}

public struct Bildort: Hashable, Sendable {
    public let paket: Int
    public let ab: Int
    public let gross: Int
}

public struct Rubrik: Codable, Hashable, Identifiable, Sendable {
    public let id: Int
    public let bereich: String
    public let titel: String
    /// Marken stehen in einer eigenen Liste unter „Marken“.
    public let marke: Bool
    public let anzahl: Int
}

public struct Rangliste: Codable, Hashable, Identifiable, Sendable {
    public struct Platz: Codable, Hashable, Sendable {
        public let nr: Int
        public let wert: Double
    }
    public let id: String
    public let bereich: String
    public let titel: String
    public let einheit: String
    public let plaetze: [Platz]

    public func text(_ w: Double) -> String { Zahlen.schreibe(w) + (einheit.isEmpty ? "" : " " + einheit) }
}

public enum Zahlen {
    public static func schreibe(_ w: Double) -> String {
        if w >= 1e9 { return kurz(w / 1e9) + " Mrd." }
        if w >= 1e7 { return kurz(w / 1e6) + " Mio." }
        let ganz = w.rounded() == w || w >= 1000
        var s = ganz ? String(Int(w.rounded())) : kurz(w)
        if ganz, s.count > 4 {
            var stellen = Array(s), i = stellen.count - 3
            while i > 0 { stellen.insert(".", at: i); i -= 3 }
            s = String(stellen)
        }
        return s
    }
    private static func kurz(_ w: Double) -> String {
        let r = (w * 100).rounded() / 100
        return (r == r.rounded() ? String(Int(r)) : String(r)).replacingOccurrences(of: ".", with: ",")
    }
}

public enum Baustein: Hashable, Sendable {
    case titel(Int, String), absatz(String), liste([String]), tabelle([[String]]), bild(Int), zitat(String)

    /// Alles Lesbare in einem Stück, für Suche, Vorlesen und Slimely
    public var text: String {
        switch self {
        case let .titel(_, t), let .absatz(t), let .zitat(t): t
        case let .liste(l): l.joined(separator: ". ")
        case let .tabelle(z): z.map { $0.joined(separator: ", ") }.joined(separator: ". ")
        case .bild: ""
        }
    }
}

public struct Artikelbild: Hashable, Sendable {
    public let ort: Bildort
    public let breite: Int
    public let hoehe: Int
    /// Dateiname bei Wikimedia, darüber laufen Urheber, Lizenz und die scharfe Fassung.
    public let datei: String
    public let text: String

    public func scharf(breite: Int = 960) -> URL? { adresse("Spezial:Dateipfad/", "?width=\(breite)") }
    public var herkunft: URL? { adresse("Datei:", "") }

    private func adresse(_ vor: String, _ nach: String) -> URL? {
        // Kleine Vorschaubilder von Zeichnungen heißen „X.svg.png“, die Datei selbst „X.svg“.
        let n = datei.hasSuffix(".svg.png") ? String(datei.dropLast(4)) : datei
        var erlaubt = CharacterSet.urlPathAllowed
        erlaubt.remove(charactersIn: "?&+;")
        return n.addingPercentEncoding(withAllowedCharacters: erlaubt).flatMap { URL(string: "https://de.wikipedia.org/wiki/" + vor + $0 + nach) }
    }
}

public struct Artikel: Decodable, Hashable, Sendable {
    public let wiki: String
    public let steckbrief: [[String]]
    public let bilder: [Artikelbild]
    public let bausteine: [Baustein]
    public let verwandt: [Int]
    /// Ein auffälliger Satz mitten aus dem Artikel
    public let auffaellig: String
    public let werte: [String: Double]

    enum CodingKeys: String, CodingKey { case wiki = "t", steckbrief = "s", bilder = "b", bausteine = "x", verwandt = "v", auffaellig = "k", werte = "w" }

    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        wiki = try c.decode(String.self, forKey: .wiki)
        steckbrief = try c.decode([[String]].self, forKey: .steckbrief)
        bilder = try c.decode([BildZeile].self, forKey: .bilder).map(\.bild)
        bausteine = try c.decode([BausteinZeile].self, forKey: .bausteine).map(\.b)
        verwandt = try c.decode([Int].self, forKey: .verwandt)
        auffaellig = try c.decode(String.self, forKey: .auffaellig)
        werte = try c.decode([String: Double].self, forKey: .werte)
    }

    private struct BildZeile: Decodable {
        let bild: Artikelbild
        init(from d: Decoder) throws {
            var c = try d.unkeyedContainer()
            let ort = Bildort(paket: try c.decode(Int.self), ab: try c.decode(Int.self), gross: try c.decode(Int.self))
            bild = .init(ort: ort, breite: try c.decode(Int.self), hoehe: try c.decode(Int.self), datei: try c.decode(String.self), text: try c.decode(String.self))
        }
    }

    private struct BausteinZeile: Decodable {
        let b: Baustein
        init(from d: Decoder) throws {
            var c = try d.unkeyedContainer()
            switch try c.decode(String.self) {
            case "h": b = .titel(try c.decode(Int.self), try c.decode(String.self))
            case "l": b = .liste(try c.decode([String].self))
            case "t": b = .tabelle(try c.decode([[String]].self))
            case "b": b = .bild(try c.decode(Int.self))
            case "z": b = .zitat(try c.decode(String.self))
            default: b = .absatz(try c.decode(String.self))
            }
        }
    }

    /// Einstieg sind die ersten Absätze, Mittel etwa eine Minute aus allen Kapiteln, Profi der ganze Artikel.
    public func auswahl(_ stufe: Stufe) -> [Baustein] {
        if stufe == .profi { return bausteine }
        var vorn: [Baustein] = [], zeichen = 0
        for b in bausteine {
            if case .titel = b { break }
            if case let .absatz(t) = b, zeichen < (stufe == .einstieg ? 500 : 900) {
                vorn.append(.absatz(Self.kuerze(t, auf: stufe == .einstieg ? 420 : 700)))
                zeichen += t.count
            }
        }
        if stufe == .einstieg { return vorn }
        // Je Hauptkapitel der erste Absatz, bis die Lesezeit von gut einer Minute voll ist
        var rest = 1_500, kapitel: String?, warBild = false
        for b in bausteine {
            guard rest > 150 else { break }
            switch b {
            case let .titel(1, t): kapitel = t; warBild = false
            case let .absatz(t):
                guard let k = kapitel, t.count > 80, !t.hasSuffix(":") else { continue }
                let kurz = Self.kuerze(t, auf: min(420, rest))
                vorn += [.titel(1, k), .absatz(kurz)]
                rest -= kurz.count
                kapitel = nil
            case .bild where kapitel == nil && !warBild && zeichen > 0 && vorn.contains { if case .titel = $0 { true } else { false } }:
                vorn.append(b)
                warBild = true
            default: break
            }
        }
        return vorn
    }

    /// Kürzt am Satzende, nicht mitten im Wort.
    public static func kuerze(_ t: String, auf n: Int) -> String {
        guard t.count > n else { return t }
        let kopf = t.prefix(n)
        var i = kopf.endIndex
        while i > kopf.startIndex {
            i = kopf.index(before: i)
            guard ".!?".contains(kopf[i]), i > kopf.startIndex else { continue }
            let davor = kopf[kopf.index(before: i)]
            let danach = t[t.index(after: i)...].first
            if davor.isLowercase || ")“\"".contains(davor), danach == " ", kopf.distance(from: kopf.startIndex, to: i) > n / 4 { return String(kopf[...i]) }
        }
        return String(kopf.prefix(upTo: kopf.lastIndex(of: " ") ?? kopf.endIndex)) + " …"
    }

    private static let kritikWoerter = ["kritik", "kontrovers", "vorwürf", "skandal", "mängel", "probleme", "nachteil", "umstritten", "streit", "debatte", "schwächen", "gefahren", "risiken", "nebenwirkung"]
    private static let kritikSaetze = ["kritisier", "umstritten", "kritiker", "vorgeworfen", "vorwurf", "wurde bemängelt", "fragwürdig", "widerleg", "bezweifel", "nebenwirkung"]

    /// Was der Artikel selbst an Kritik nennt: erst ganze Kapitel, sonst einzelne Sätze.
    public var kritik: [String] {
        var drin = false, tiefe = 9, funde: [String] = []
        for b in bausteine {
            if case let .titel(n, t) = b {
                let k = t.lowercased()
                if Self.kritikWoerter.contains(where: { k.contains($0) }), !k.contains("kritik der ") { drin = true; tiefe = n } else if n <= tiefe { drin = false }
            } else if drin, case let .absatz(t) = b, t.count > 60 {
                funde.append(Self.kuerze(t, auf: 420))
            }
        }
        if funde.isEmpty {
            for case let .absatz(t) in bausteine {
                for s in Self.saetze(t) where s.count < 420 && Self.kritikSaetze.contains(where: { s.lowercased().contains($0) }) { funde.append(s) }
            }
        }
        return Array(funde.prefix(6))
    }

    static func saetze(_ t: String) -> [String] {
        var r: [String] = [], jetzt = "", vorher: Character = " "
        for (i, z) in zip(t.indices, t) {
            jetzt.append(z)
            let n = t.index(after: i)
            if ".!?".contains(z), vorher.isLowercase || vorher == ")", n == t.endIndex || t[n] == " " {
                r.append(jetzt.trimmingCharacters(in: .whitespaces))
                jetzt = ""
            }
            vorher = z
        }
        let rest = jetzt.trimmingCharacters(in: .whitespaces)
        return rest.isEmpty ? r : r + [rest]
    }
}

/// Bildpakete, erst beim ersten Zugriff geöffnet. Ein später geladenes Paket ist sofort nutzbar.
final class Pakete: @unchecked Sendable {
    private let schloss = NSLock()
    private var offen: [Int: Data] = [:]
    private let anzahl: Int, orte: [URL]
    init(anzahl: Int, orte: [URL]) { self.anzahl = anzahl; self.orte = orte }
    func paket(_ n: Int) -> Data? {
        guard n >= 0, n < anzahl else { return nil }
        return schloss.withLock {
            if let d = offen[n] { return d }
            for o in orte {
                if let d = try? Data(contentsOf: o.appendingPathComponent("bilder-\(n).bin"), options: .mappedIfSafe) { offen[n] = d; return d }
            }
            return nil
        }
    }
}

/// Die letzten entpackten Textblöcke. Verwandte Seiten liegen oft im selben.
final class Blocklager: @unchecked Sendable {
    private let schloss = NSLock()
    private var liste: [(ab: Int, daten: Data)] = []
    func hole(_ ab: Int, _ lies: () -> Data?) -> Data? {
        if let d = schloss.withLock({ liste.first { $0.ab == ab }?.daten }) { return d }
        guard let d = lies() else { return nil }
        schloss.withLock { liste.insert((ab, d), at: 0); if liste.count > 6 { liste.removeLast() } }
        return d
    }
}

/// Wert, der erst beim ersten Gebrauch entsteht
final class Spaeter<W: Sendable>: @unchecked Sendable {
    private let schloss = NSLock(), baue: @Sendable () -> W
    private var fertig: W?
    init(_ b: @escaping @Sendable () -> W) { baue = b }
    var werte: W { schloss.withLock { if let fertig { return fertig }; let w = baue(); fertig = w; return w } }
}

public struct Schaetzfrage: Hashable, Sendable {
    public let nr: Int
    public let titel: String, liste: String, einheit: String
    public let wert: Double, von: Double, bis: Double

    public init(nr: Int, titel: String, liste: String, einheit: String, wert: Double, von: Double, bis: Double) {
        (self.nr, self.titel, self.liste, self.einheit, self.wert, self.von, self.bis) = (nr, titel, liste, einheit, wert, von, bis)
    }
    public func text(_ w: Double) -> String { Zahlen.schreibe(w) + (einheit.isEmpty ? "" : " " + einheit) }
    /// Der Regler springt in glatten Schritten, etwa einem Zweihundertstel der Spanne.
    public func gerundet(_ w: Double) -> Double {
        let roh = max((bis - von) / 200, .leastNormalMagnitude), z = pow(10, floor(log10(roh)))
        let s = [1, 2, 5, 10].map { $0 * z }.first { $0 >= roh * 0.999 } ?? roh
        return (w / s).rounded() * s
    }
    /// 0 bis 10 Punkte. Zehn Prozent daneben gibt noch volle Punkte.
    public func punkte(_ tipp: Double) -> Int {
        let daneben = abs(tipp - wert) / max(abs(wert), .leastNonzeroMagnitude)
        return daneben <= 0.1 ? 10 : max(0, Int((10 * (1 - (daneben - 0.1) / 0.5)).rounded()))
    }
}

public final class Archiv: Sendable {
    public typealias Entpacker = @Sendable (Data) -> Data?

    public let koepfe: [Seitenkopf]
    private let nachTitel: [String: Int]
    private let rufnamen: Spaeter<[String: Int]>
    public let rubriken: [Rubrik]
    public let ranglisten: [Rangliste]
    public let stand: String
    /// Zu welchem Artikel ein eigener Text gehört: „t:a-klasse“ oder „k:stoffe/kreatin“
    private let eigene: [String: Int]
    private let eigenerText: [Int: String]
    private let jeRubrik: [[Int]]
    private let jeJahr: [Int: [Int]]
    private let jeLand: [String: [Int]]
    private let texte: Data
    private let bilder: Pakete
    private let entpacken: Entpacker
    private let bloecke = Blocklager()
    private let suchtext: [UInt8]
    private let suchanfang: [Int32]

    private struct Beiwerk: Decodable {
        let stand: String
        let rubriken: [Rubrik]
        let ranglisten: [Rangliste]
        let eigene: [String: Int]
        let pakete: Int
    }

    /// `nachgeladen`: Dort sucht das Archiv Bildpakete, die nicht in der App stecken.
    public init(ordner: URL, nachgeladen: URL? = nil, entpacken: @escaping Entpacker) throws {
        self.entpacken = entpacken
        let bei = try JSONDecoder().decode(Beiwerk.self, from: Data(contentsOf: ordner.appendingPathComponent("beiwerk.json")))
        stand = bei.stand
        rubriken = bei.rubriken
        ranglisten = bei.ranglisten
        eigene = bei.eigene
        eigenerText = Dictionary(bei.eigene.map { ($1, $0) }) { a, b in min(a, b) }
        texte = try Data(contentsOf: ordner.appendingPathComponent("texte.bin"), options: .mappedIfSafe)
        bilder = Pakete(anzahl: bei.pakete, orte: [ordner] + (nachgeladen.map { [$0] } ?? []))
        koepfe = try Self.register(Data(contentsOf: ordner.appendingPathComponent("register.tsv")))
        let alle = koepfe
        rufnamen = Spaeter { Self.rufnamen(alle) }
        nachTitel = Dictionary(koepfe.map { ($0.titel, $0.nr) }) { a, _ in a }

        var r = [[Int]](repeating: [], count: rubriken.count), j: [Int: [Int]] = [:], l: [String: [Int]] = [:]
        for k in koepfe {
            if r.indices.contains(k.rubrik) { r[k.rubrik].append(k.nr) }
            if let x = k.jahr { j[x, default: []].append(k.nr) }
            if let x = k.ende, x != k.jahr { j[x, default: []].append(k.nr) }
            if let x = k.land { l[x, default: []].append(k.nr) }
        }
        jeRubrik = r
        jeJahr = j
        jeLand = l

        var alles: [UInt8] = [], anfang: [Int32] = []
        alles.reserveCapacity(koepfe.count * 24)
        for k in koepfe {
            anfang.append(Int32(alles.count))
            alles.append(10)
            alles.append(contentsOf: Self.falte(k.titel).utf8)
        }
        alles.append(10)
        suchtext = alles
        suchanfang = anfang
    }

    /// Eine Zeile je Seite, Felder mit Tabulator getrennt. Von Hand gelesen, weil es beim Start schnell gehen muss.
    static func register(_ d: Data) throws -> [Seitenkopf] {
        var aus: [Seitenkopf] = []
        aus.reserveCapacity(d.count / 90)
        try d.withUnsafeBytes { (roh: UnsafeRawBufferPointer) in
            let b = roh.bindMemory(to: UInt8.self)
            var i = 0
            var feld: [Range<Int>] = []
            while i < b.count {
                feld.removeAll(keepingCapacity: true)
                var von = i
                while i < b.count, b[i] != 10 {
                    if b[i] == 9 { feld.append(von..<i); von = i + 1 }
                    i += 1
                }
                feld.append(von..<i)
                i += 1
                guard feld.count >= 16 else { throw InhaltsFehler(datei: "register.tsv", grund: "Zeile \(aus.count + 1) hat \(feld.count) Felder") }
                func s(_ n: Int) -> String { String(decoding: UnsafeBufferPointer(rebasing: b[feld[n]]), as: UTF8.self) }
                func z(_ n: Int) -> Int? {
                    let r = feld[n]
                    if r.isEmpty { return nil }
                    var w = 0, p = r.lowerBound
                    let minus = b[p] == 45
                    if minus { p += 1 }
                    while p < r.upperBound { w = w &* 10 &+ Int(b[p] &- 48); p += 1 }
                    return minus ? -w : w
                }
                let paket = z(13)
                aus.append(.init(nr: aus.count, titel: s(0), unten: s(1), rubrik: z(2) ?? 0, jahr: z(3), ende: z(4), istPerson: z(5) == 1,
                                 land: feld[6].isEmpty ? nil : s(6), breite: z(7).map { Double($0) / 1000 }, laenge: z(8).map { Double($0) / 1000 },
                                 rang: z(9) ?? 0, grossesBild: z(10) == 1, bild: paket.map { .init(paket: $0, ab: z(14) ?? 0, gross: z(15) ?? 0) },
                                 ab: z(11) ?? 0, gross: z(12) ?? 0, platz: feld.count > 16 ? z(16) ?? 0 : 0))
            }
        }
        return aus
    }

    static func falte(_ s: String) -> String { Inhalte.falte(s) }

    static func zeile(_ n: Int, in d: Data) -> Data? {
        var von = d.startIndex
        for _ in 0..<n { guard let i = d[von...].firstIndex(of: 10) else { return nil }; von = i + 1 }
        return d[von..<(d[von...].firstIndex(of: 10) ?? d.endIndex)]
    }

    public func artikel(_ nr: Int) -> Artikel? {
        guard koepfe.indices.contains(nr) else { return nil }
        let k = koepfe[nr]
        guard k.ab + k.gross <= texte.count, let block = bloecke.hole(k.ab, { entpacken(texte.subdata(in: texte.startIndex + k.ab ..< texte.startIndex + k.ab + k.gross)) }), let roh = Self.zeile(k.platz, in: block) else { return nil }
        return try? JSONDecoder().decode(Artikel.self, from: roh)
    }

    public func bild(_ o: Bildort) -> Data? {
        guard let p = bilder.paket(o.paket), o.ab + o.gross <= p.count else { return nil }
        return p.subdata(in: p.startIndex + o.ab ..< p.startIndex + o.ab + o.gross)
    }

    /// Frage aus dem Verzeichnis: eine Beschreibung, vier Titel aus derselben Rubrik. So reicht das Quiz über alle Bereiche.
    public func frage<Z: RandomNumberGenerator>(mindestrang: Int = 500, zufall: inout Z) -> (seite: Seitenkopf, schritt: Schritt)? {
        for _ in 0..<60 {
            guard let r = rubriken.randomElement(using: &zufall), jeRubrik.indices.contains(r.id) else { return nil }
            // Die Rubrik ist nach Bekanntheit sortiert.
            let topf = jeRubrik[r.id].prefix(120).map { koepfe[$0] }.filter { $0.rang >= mindestrang && Self.fragbar($0) }
            guard let k = topf.randomElement(using: &zufall) else { continue }
            var andere: [Seitenkopf] = []
            for x in topf.shuffled(using: &zufall) where andere.count < 3 && x.istPerson == k.istPerson && x.unten != k.unten && x.titel != k.titel { andere.append(x) }
            guard andere.count == 3 else { continue }
            let antworten = [k.titel] + andere.map(\.titel)
            return (k, Schritt(inhalt: .auswahl(frage: (k.istPerson ? "Wer ist gemeint? " : "Was ist gemeint? ") + k.unten, antworten: antworten, richtig: 0, erklaerung: "\(k.titel): \(k.unten)")))
        }
        return nil
    }

    /// Bild zeigen, Titel raten. Bei Autos aus den bekannten Modellen verschiedener Marken, sonst wäre es nicht lösbar.
    public func bilderfrage<Z: RandomNumberGenerator>(zufall: inout Z) -> (seite: Seitenkopf, schritt: Schritt)? {
        let gut = rubriken.filter { !$0.marke && Self.bildrubriken.contains($0.titel) && $0.anzahl >= 8 }
        let marken = rubriken.filter(\.marke)
        for _ in 0..<40 {
            var topf: [Seitenkopf]
            if !marken.isEmpty, gut.isEmpty || Int.random(in: 0..<6, using: &zufall) == 0 {
                topf = marken.compactMap { r in jeRubrik[r.id].prefix(3).map { koepfe[$0] }.filter { $0.bild != nil && $0.rang > 350 && $0.jahr != nil }.randomElement(using: &zufall) }
            } else if let r = gut.randomElement(using: &zufall) { topf = jeRubrik[r.id].prefix(40).map { koepfe[$0] }.filter { $0.bild != nil } } else { return nil }
            guard topf.count >= 4 else { continue }
            topf.shuffle(using: &zufall)
            let l = Array(topf.prefix(4))
            return (l[0], Schritt(inhalt: .auswahl(frage: l[0].istPerson ? "Wer ist das?" : "Was ist das?", antworten: l.map(\.titel), richtig: 0, erklaerung: "\(l[0].titel). \(l[0].unten)")))
        }
        return nil
    }
    /// Rubriken, bei denen das Bild wirklich die Sache zeigt
    static let bildrubriken: Set<String> = ["Rennwagen", "Gemälde", "Bauwerke", "Panzer", "Kampfflugzeuge", "Hubschrauber", "Pistolen und Revolver", "Gewehre", "Raubtiere und große Tiere", "Hunde und Katzen", "Tiere", "Hochhäuser und Riesenbauten", "US-Präsidenten", "Kanzler und Bundespräsidenten", "Schauspieler und Regisseure", "Unternehmer und Investoren", "Metropolen", "Kriegsschiffe und U-Boote", "Gerichte der Welt", "Käse"]

    /// Schätzfrage aus den Ranglisten: Zahl, Einheit und Spanne für den Regler
    public func schaetzfrage<Z: RandomNumberGenerator>(zufall: inout Z) -> Schaetzfrage? {
        guard let l = ranglisten.filter({ l in
            let w = l.plaetze.map(\.wert)
            // Bei zu großer Spanne liegt alles am linken Rand des Reglers.
            return w.count >= 8 && (w.min() ?? 0) > 0 && (w.max() ?? 0) / (w.min() ?? 1) < 20
        }).randomElement(using: &zufall), let p = l.plaetze.prefix(30).randomElement(using: &zufall) else { return nil }
        let w = l.plaetze.map(\.wert)
        return Schaetzfrage(nr: p.nr, titel: koepfe[p.nr].titel, liste: l.titel, einheit: l.einheit, wert: p.wert, von: (w.min() ?? 0) * 0.6, bis: (w.max() ?? 1) * 1.15)
    }

    /// Welche Seite meint jemand, der einfach losredet? Die längste passende Wortfolge gewinnt, dann die bekannteste Seite.
    public func thema(in text: String) -> Seitenkopf? {
        let w = text.split { !$0.isLetter && !$0.isNumber && $0 != "-" }.map(String.init)
        for n in stride(from: min(5, w.count), through: 1, by: -1) {
            var beste: Seitenkopf?
            for i in 0...(w.count - n) {
                let teil = Array(w[i..<(i + n)])
                // Ein einzelnes Wort zählt nur als Hauptwort, sonst wäre „Warum“ schon ein Thema.
                guard n > 1 ? teil.contains { $0.first?.isUppercase == true } : teil[0].first?.isUppercase == true && !Seitenwissen.stopp.contains(teil[0].lowercased()) && !Self.gruss.contains(teil[0].lowercased()) else { continue }
                let nr = nachTitel[teil.joined(separator: " ")] ?? rufnamen.werte[Self.stamm(teil)]
                if let k = nr.map({ koepfe[$0] }), k.rang > (beste?.rang ?? (n > 1 ? 0 : 120)) { beste = k }
            }
            if let beste { return beste }
        }
        return nil
    }
    static let gruss: Set<String> = ["hallo", "hi", "hey", "danke", "bitte", "slimely", "tag", "morgen", "abend", "okay", "ja", "nein", "thema", "seite", "ding", "sache", "mensch", "leute", "erzähl", "erkläre", "erklär", "sag"]

    /// „schwarze Löcher“ und „Schwarzes Loch“ sollen dasselbe ergeben, ebenso „Autos“ und „Auto“.
    static func stamm(_ w: [String]) -> String {
        w.map { x in
            var t = falte(x)
            for e in ["en", "er", "es", "em", "e", "n", "s"] where t.count - e.count >= 3 && t.hasSuffix(e) { t.removeLast(e.count); break }
            return t
        }.joined(separator: " ")
    }

    /// Zusätzliche Namen: Grundform, Titel ohne Klammer und bei bekannten Leuten der Nachname
    static func rufnamen(_ k: [Seitenkopf]) -> [String: Int] {
        var aus: [String: Int] = [:]
        func setze(_ n: String, _ x: Seitenkopf) { if n.count > 2, x.rang > (aus[n].map { k[$0].rang } ?? -1) { aus[n] = x.nr } }
        for x in k {
            let w = x.titel.prefix { $0 != "(" }.split(separator: " ").map(String.init)
            setze(stamm(w), x)
            if x.istPerson, w.count > 1, x.rang > 800, let l = w.last { setze(stamm([l]), x) }
        }
        let titel = Dictionary(k.map { ($0.titel, $0.nr) }) { a, _ in a }
        for (n, t) in ["Auto": "Automobil", "Pkw": "Automobil", "Napoleon": "Napoleon Bonaparte", "KI": "Künstliche Intelligenz", "Handy": "Smartphone"] { if let i = titel[t] { aus[stamm([n])] = i } }
        return aus
    }

    /// Die Beschreibung muss etwas sagen und darf den Titel nicht verraten.
    static func fragbar(_ k: Seitenkopf) -> Bool {
        guard k.unten.count >= 24, !k.unten.contains("·"), !k.unten.hasSuffix(",") else { return false }
        let b = falte(k.unten)
        return !falte(k.titel).split(whereSeparator: { !$0.isLetter && !$0.isNumber }).contains { $0.count > 3 && b.contains($0.prefix(6)) }
    }

    public func rubriken(in bereich: String) -> [Rubrik] { rubriken.filter { $0.bereich == bereich && $0.anzahl > 0 } }
    public func seiten(in rubrik: Int) -> [Seitenkopf] { jeRubrik.indices.contains(rubrik) ? jeRubrik[rubrik].map { koepfe[$0] } : [] }
    public func anzahl(in bereich: String) -> Int { rubriken.lazy.filter { $0.bereich == bereich }.map(\.anzahl).reduce(0, +) }
    public func bereich(von nr: Int) -> String? { koepfe.indices.contains(nr) ? rubriken[koepfe[nr].rubrik].bereich : nil }
    public func nummer(eigen: String) -> Int? { eigene[eigen] }
    public func eigenes(zu nr: Int) -> String? { eigenerText[nr] }

    /// Titel, die mit dem Suchwort beginnen, stehen vorn, danach Wortanfänge, danach der Rest. Innerhalb zählt die Bekanntheit.
    public func suche(_ text: String, hoechstens: Int = 60) -> [Seitenkopf] {
        let worte = Self.falte(text).split(whereSeparator: { $0 == " " || $0 == "-" }).map { Array($0.utf8) }
        guard let erstes = worte.max(by: { $0.count < $1.count }), erstes.count > 1 else { return [] }
        var treffer: [(Int, Int)] = []
        suchtext.withUnsafeBufferPointer { b in
            erstes.withUnsafeBufferPointer { w in
                var i = 0, seite = 0
                let ende = b.count - w.count
                while i <= ende {
                    guard b[i] == w[0] else { i += 1; continue }
                    var n = 1
                    while n < w.count, b[i + n] == w[n] { n += 1 }
                    guard n == w.count else { i += 1; continue }
                    while seite + 1 < suchanfang.count, Int(suchanfang[seite + 1]) <= i { seite += 1 }
                    let von = Int(suchanfang[seite]) + 1, bis = seite + 1 < suchanfang.count ? Int(suchanfang[seite + 1]) : b.count - 1
                    if worte.allSatisfy({ Self.enthaelt(b, von, bis, $0) }) {
                        let anfang = i == von ? (bis - von == w.count ? 0 : 1) : (b[i - 1] == 32 || b[i - 1] == 45 || b[i - 1] == 40 ? 2 : 3)
                        treffer.append((anfang, seite))
                    }
                    i = bis
                }
            }
        }
        func punkte(_ t: (Int, Int)) -> Int { koepfe[t.1].rang - [-4000, 0, 250, 700][t.0] }
        return treffer.sorted { punkte($0) > punkte($1) }.prefix(hoechstens).map { koepfe[$0.1] }
    }

    private static func enthaelt(_ b: UnsafeBufferPointer<UInt8>, _ von: Int, _ bis: Int, _ w: [UInt8]) -> Bool {
        guard bis - von >= w.count else { return false }
        for i in von...(bis - w.count) where b[i] == w[0] {
            var n = 1
            while n < w.count, b[i + n] == w[n] { n += 1 }
            if n == w.count { return true }
        }
        return false
    }

    // MARK: Zeitmaschine

    public struct Jahr: Sendable {
        public let geschehen: [Seitenkopf]
        public let geboren: [Seitenkopf]
        public let gestorben: [Seitenkopf]
        public var leer: Bool { geschehen.isEmpty && geboren.isEmpty && gestorben.isEmpty }
    }

    public func imJahr(_ jahr: Int, bereich: String? = nil) -> Jahr {
        let alle = (jeJahr[jahr] ?? []).map { koepfe[$0] }.filter { bereich == nil || rubriken[$0.rubrik].bereich == bereich }.sorted { $0.rang > $1.rang }
        return .init(geschehen: alle.filter { !$0.istPerson }, geboren: alle.filter { $0.istPerson && $0.jahr == jahr }, gestorben: alle.filter { $0.istPerson && $0.ende == jahr })
    }

    // MARK: Karte

    public func imLand(_ land: String) -> [Seitenkopf] { (jeLand[land] ?? []).map { koepfe[$0] }.sorted { $0.rang > $1.rang } }
    public func anzahl(imLand land: String) -> Int { jeLand[land]?.count ?? 0 }
    public func orte(_ bereiche: Set<String>) -> [Seitenkopf] {
        koepfe.filter { $0.breite != nil && bereiche.contains(rubriken[$0.rubrik].bereich) }.sorted { $0.rang > $1.rang }
    }
}

extension Archiv {
    public func kopf(titel: String) -> Seitenkopf? { nachTitel[titel].map { koepfe[$0] } }
    /// Ausführliche eigene Seiten eines Bereichs, die bekanntesten zuerst
    public func topseiten(in bereich: String, _ i: Inhalte) -> [Seitenkopf] {
        i.top.filter(\.value.ausfuehrlich).keys.compactMap(kopf(titel:)).filter { self.bereich(von: $0.nr) == bereich }.sorted { ($0.rang, $1.titel) > ($1.rang, $0.titel) }
    }
    /// Übersichtsseiten wie „VW Golf“ haben oft keine Maße, ihre Generationen schon.
    public func genauer(als nr: Int) -> [Seitenkopf] {
        guard koepfe.indices.contains(nr) else { return [] }
        let k = koepfe[nr], anfang = k.titel.replacingOccurrences(of: "-Klasse", with: "") + " "
        return seiten(in: k.rubrik).filter { $0.nr != nr && $0.titel.hasPrefix(anfang) }
    }
}

/// Zwei Seiten nebeneinander: gemeinsame Angaben aus dem Steckbrief zuerst.
public struct Vergleich: Sendable {
    public struct Zeile: Hashable, Sendable {
        public let was: String
        public let links: String
        public let rechts: String
        /// -1: links größer, 1: rechts größer, 0: nicht vergleichbar oder gleich
        public let groesser: Int
    }
    public let zeilen: [Zeile]
    /// Länge und Höhe in Metern, wenn beide Seiten sie kennen
    public let masse: (links: (Double, Double), rechts: (Double, Double))?

    public init(_ a: Artikel, _ b: Artikel) {
        let namen = [("laenge", "Länge", "m"), ("breite", "Breite", "m"), ("hoehe", "Höhe", "m"), ("gewicht", "Gewicht", "kg"), ("kw", "Leistung", "PS"), ("kmh", "Tempo", "km/h"),
                     ("spannweite", "Spannweite", "m"), ("einwohner", "Einwohner", ""), ("flaeche", "Fläche", "km²"), ("mitarbeiter", "Mitarbeiter", "")]
        var z: [Zeile] = []
        for (k, n, e) in namen {
            guard let x = a.werte[k], let y = b.werte[k] else { continue }
            let f = k == "kw" ? 1.35962 : 1
            func t(_ w: Double) -> String { Zahlen.schreibe(k == "kw" ? (w * f).rounded() : w) + (e.isEmpty ? "" : " " + e) }
            z.append(.init(was: n, links: t(x), rechts: t(y), groesser: x == y ? 0 : x > y ? -1 : 1))
        }
        let schon = Set(z.map(\.was) + ["Leergewicht", "Motoren", "Gesamtlänge", "Leistung"].filter { n in z.contains { n.hasSuffix($0.was.lowercased()) || n == "Motoren" && $0.was == "Leistung" } })
        let rechts = Dictionary(b.steckbrief.compactMap { $0.count == 2 ? ($0[0], $0[1]) : nil }) { a, _ in a }
        for s in a.steckbrief where s.count == 2 && !schon.contains(s[0]) {
            if let r = rechts[s[0]] { z.append(.init(was: s[0], links: s[1], rechts: r, groesser: 0)) }
        }
        zeilen = z
        if let l = a.werte["laenge"], let h = a.werte["hoehe"], let l2 = b.werte["laenge"], let h2 = b.werte["hoehe"] { masse = ((l, h), (l2, h2)) } else { masse = nil }
    }
}
