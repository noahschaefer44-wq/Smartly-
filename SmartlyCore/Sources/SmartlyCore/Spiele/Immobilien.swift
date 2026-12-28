import Foundation

/// „Schleimhausen“: Straßen kaufen, Häuser bauen, Miete kassieren. Eigenes Brett, eigene Preise und Karten.
public struct Immobilien: Codable, Equatable, Sendable {
    // MARK: Brett

    public enum Art: Equatable, Sendable { case start, strasse(Int), bahn, werk, post, ueberraschung, steuer(Int), glas, pause, insGlas }
    public struct Feld: Sendable {
        public let name: String, art: Art, preis: Int
        public var gruppe: Int? { if case let .strasse(g) = art { g } else { nil } }
        public var kaeuflich: Bool { preis > 0 }
        /// Ohne Haus, mit 1 bis 4 Häusern, mit Hotel. Der größte Sprung kommt beim dritten Haus.
        public var mieten: [Int] { [0.08, 0.4, 1.2, 3, 3.7, 4.4].map { Int((Double(preis) * $0 / 2).rounded()) * 2 } }
        public var pfand: Int { preis / 2 }
        public var hauspreis: Int { gruppe.map { 50 * ($0 / 2 + 1) } ?? 0 }
    }
    public static let gruppennamen = ["Braun", "Hellblau", "Pink", "Orange", "Rot", "Gelb", "Grün", "Dunkelblau"]
    public static let brett: [Feld] = {
        func s(_ n: String, _ g: Int, _ p: Int) -> Feld { .init(name: n, art: .strasse(g), preis: p) }
        func x(_ n: String, _ a: Art, _ p: Int = 0) -> Feld { .init(name: n, art: a, preis: p) }
        let post = x("Flaschenpost", .post), neu = x("Überraschung", .ueberraschung)
        return [
            x("Start", .start), s("Pfützenweg", 0, 60), post, s("Schlammgasse", 0, 70), x("Rutsche Nord", .bahn, 200),
            s("Tropfstraße", 1, 100), neu, s("Blubberweg", 1, 110), s("Nieselplatz", 1, 120), x("Pfützensteuer", .steuer(150)),
            x("Einweckglas", .glas), s("Glibberallee", 2, 140), s("Wackelweg", 2, 150), x("Blubberwerk", .werk, 150), s("Puddingstraße", 2, 160),
            x("Rutsche Ost", .bahn, 200), s("Kürbisgasse", 3, 180), post, s("Laternenweg", 3, 190), s("Honigplatz", 3, 200),
            x("Badepause", .pause), s("Kirschallee", 4, 220), s("Theaterstraße", 4, 230), neu, s("Ruhmesweg", 4, 240),
            x("Rutsche Süd", .bahn, 200), s("Zitronenweg", 5, 260), x("Glitzerwerk", .werk, 150), s("Quietschgasse", 5, 270), s("Sonnenufer", 5, 280),
            x("Ab ins Glas", .insGlas), s("Moosallee", 6, 300), post, s("Farnstraße", 6, 310), s("Froschplatz", 6, 320),
            x("Rutsche West", .bahn, 200), neu, s("Gelpalast", 7, 350), x("Glitzersteuer", .steuer(100)), s("Slimelys Schloss", 7, 400),
        ]
    }()
    public static let gruppen: [[Int]] = (0..<8).map { g in brett.indices.filter { brett[$0].gruppe == g } }
    public static let bahnen = brett.indices.filter { brett[$0].art == .bahn }
    public static let werke = brett.indices.filter { brett[$0].art == .werk }
    public static let glas = 10, lohn = 200, kaution = 50

    // MARK: Karten

    enum Wirkung: Sendable { case geld(Int), jeder(Int), geheZu(Int), zurueck(Int), insGlas, freikarte, haeuser(Int, Int), naechsteRutsche }
    static let post: [(String, Wirkung)] = [
        ("Deine Tante schickt dir Geld. Du bekommst 100.", .geld(100)), ("Du hast beim Rutschwettbewerb gewonnen. Du bekommst 50.", .geld(50)),
        ("Zahnarzt, obwohl du keine Zähne hast. Zahle 50.", .geld(-50)), ("Geburtstag! Jeder schenkt dir 20.", .jeder(20)),
        ("Du findest ein altes Sparschwein. Du bekommst 150.", .geld(150)), ("Rücke vor bis Start.", .geheZu(0)),
        ("Du klebst im Einweckglas fest. Geh direkt dorthin.", .insGlas), ("Schuhlöffel für das Glas. Du kommst damit einmal frei.", .freikarte),
        ("Die Stadt zahlt dir zu viel Pfützensteuer zurück. Du bekommst 80.", .geld(80)), ("Neue Seife für alle Häuser: 40 je Haus, 110 je Hotel.", .haeuser(40, 110)),
        ("Du verkaufst Limonade am Platz. Du bekommst 30.", .geld(30)), ("Du hast den Bibliotheksteppich vollgeschleimt. Zahle 100.", .geld(-100)),
    ]
    static let ueberraschung: [(String, Wirkung)] = [
        ("Ein Gewitter spült dich drei Felder zurück.", .zurueck(3)), ("Spring auf die nächste Rutsche.", .naechsteRutsche),
        ("Ausflug zu Slimelys Schloss.", .geheZu(39)), ("Kürbisfest! Geh zur Kürbisgasse.", .geheZu(16)),
        ("Du läufst zu schnell über den Marktplatz. Ab ins Einweckglas.", .insGlas), ("Deine Aktien der Rutschbahn steigen. Du bekommst 120.", .geld(120)),
        ("Strafzettel für Rutschen ohne Helm. Zahle 20.", .geld(-20)), ("Eine Tür im Deckel. Du kommst damit einmal aus dem Glas.", .freikarte),
        ("Die Dächer tropfen: 25 je Haus, 100 je Hotel.", .haeuser(25, 100)), ("Runde ausgegeben. Zahle jedem 30.", .jeder(-30)),
        ("Rücke vor bis Start.", .geheZu(0)), ("Das Theater spielt dein Stück. Geh zur Theaterstraße.", .geheZu(22)),
    ]

    // MARK: Stand

    public struct Spieler: Codable, Equatable, Sendable {
        public var name: String, geld = 1500, ort = 0
        /// 0: frei. Sonst wie viele Würfe im Glas schon misslungen sind, plus 1.
        public var imGlas = 0, freikarten = 0, pleite = false
    }
    public struct Besitz: Codable, Equatable, Sendable { public var wem: Int, haeuser = 0, beliehen = false }
    public struct Angebot: Codable, Equatable, Sendable {
        public var von: Int, an: Int, gibt: [Int], gibtGeld: Int, will: [Int], willGeld: Int
        public init(von: Int, an: Int, gibt: [Int], gibtGeld: Int, will: [Int], willGeld: Int) { self.von = von; self.an = an; self.gibt = gibt; self.gibtGeld = gibtGeld; self.will = will; self.willGeld = willGeld }
    }
    public struct Auktion: Codable, Equatable, Sendable { public var feld: Int, gebot = 0, bieter: Int? = nil, dabei: [Int], dran: Int }
    public enum Phase: Codable, Equatable, Sendable {
        case wuerfeln, kaufen(Int), auktion(Auktion), schulden(Int, an: Int?), fertig, handel(Angebot, danach: Bool), ende(Int)
    }
    public enum Tat: Codable, Equatable, Sendable {
        case wuerfeln, kaufen, ablehnen, biete(Int), passe, baue(Int), reisseAb(Int), beleihe(Int), loeseAus(Int)
        case kaution, freikarte, handel(Angebot), antworte(Bool), zahle, aufgeben, weiter
    }

    public private(set) var spieler: [Spieler]
    /// Je Feld, nil heißt: gehört der Bank
    public private(set) var besitz = [Besitz?](repeating: nil, count: 40)
    public private(set) var dran = 0
    public private(set) var phase = Phase.wuerfeln
    public private(set) var wurf: [Int] = []
    public private(set) var runde = 1
    /// nil: bis nur noch einer Geld hat
    public let runden: Int?
    /// Was passiert ist, das Neueste zuletzt
    public private(set) var meldungen: [String] = []
    /// Text der zuletzt gezogenen Karte
    public private(set) var karte: String?
    private var pasche = 0
    private var gehandelt: [Int] = []
    private var saat: UInt64

    public init(namen: [String], runden: Int?, saat: UInt64 = .random(in: 0 ... .max)) {
        spieler = namen.map { Spieler(name: $0) }
        self.runden = runden
        self.saat = saat
    }

    public var amZug: Int {
        switch phase {
        case let .auktion(a): a.dran
        case let .handel(a, _): a.an
        default: dran
        }
    }
    public var ende: Int? { if case let .ende(w) = phase { w } else { nil } }
    public var haeuserUebrig: Int { 32 - besitz.reduce(0) { $0 + ($1.map { $0.haeuser < 5 ? $0.haeuser : 0 } ?? 0) } }
    public var hotelsUebrig: Int { 12 - besitz.count { $0?.haeuser == 5 } }
    public func felder(von p: Int) -> [Int] { besitz.indices.filter { besitz[$0]?.wem == p } }
    public func komplett(_ g: Int, _ p: Int) -> Bool { Self.gruppen[g].allSatisfy { besitz[$0]?.wem == p } }

    public func vermoegen(_ p: Int) -> Int {
        spieler[p].geld + felder(von: p).reduce(0) { s, f in
            let b = besitz[f]!, x = Self.brett[f]
            return s + (b.beliehen ? x.pfand : x.preis) + b.haeuser * x.hauspreis
        }
    }

    public func miete(_ f: Int, augen: Int) -> Int {
        guard let b = besitz[f], !b.beliehen else { return 0 }
        switch Self.brett[f].art {
        case let .strasse(g): return b.haeuser == 0 && komplett(g, b.wem) ? Self.brett[f].mieten[0] * 2 : Self.brett[f].mieten[b.haeuser]
        case .bahn: return [25, 50, 100, 200][Self.bahnen.count { besitz[$0]?.wem == b.wem } - 1]
        case .werk: return augen * (Self.werke.allSatisfy { besitz[$0]?.wem == b.wem } ? 10 : 4)
        default: return 0
        }
    }

    // MARK: Was geht

    private var frei: Bool { phase == .wuerfeln || phase == .fertig }
    private var darfVerkaufen: Bool { if case .schulden = phase { true } else { frei } }

    public func darf(_ t: Tat) -> Bool {
        let ich = spieler[dran]
        switch t {
        case .wuerfeln: return phase == .wuerfeln
        case .kaufen: if case let .kaufen(f) = phase { return ich.geld >= Self.brett[f].preis } else { return false }
        case .ablehnen: if case .kaufen = phase { return true } else { return false }
        case let .biete(n): if case let .auktion(a) = phase { return n > a.gebot && n <= spieler[a.dran].geld } else { return false }
        case .passe: if case .auktion = phase { return true } else { return false }
        case let .baue(f):
            guard frei, let g = Self.brett[f].gruppe, komplett(g, dran), let b = besitz[f], b.haeuser < 5, ich.geld >= Self.brett[f].hauspreis else { return false }
            return Self.gruppen[g].allSatisfy { besitz[$0]!.haeuser >= b.haeuser && !besitz[$0]!.beliehen } && (b.haeuser == 4 ? hotelsUebrig > 0 : haeuserUebrig > 0)
        case let .reisseAb(f):
            guard darfVerkaufen, let b = besitz[f], b.wem == dran, b.haeuser > 0, let g = Self.brett[f].gruppe else { return false }
            return Self.gruppen[g].allSatisfy { besitz[$0]!.haeuser <= b.haeuser }
        case let .beleihe(f):
            guard darfVerkaufen, let b = besitz[f], b.wem == dran, !b.beliehen else { return false }
            return Self.brett[f].gruppe.map { Self.gruppen[$0].allSatisfy { (besitz[$0]?.haeuser ?? 0) == 0 } } ?? true
        case let .loeseAus(f): return frei && besitz[f]?.wem == dran && besitz[f]!.beliehen && ich.geld >= Self.ausloesen(f)
        case .kaution: return phase == .wuerfeln && ich.imGlas > 0 && ich.geld >= Self.kaution
        case .freikarte: return phase == .wuerfeln && ich.imGlas > 0 && ich.freikarten > 0
        case let .handel(a):
            guard frei, a.von == dran, a.an != dran, !spieler[a.an].pleite, a.gibtGeld >= 0, a.willGeld >= 0, ich.geld >= a.gibtGeld, spieler[a.an].geld >= a.willGeld else { return false }
            guard !(a.gibt.isEmpty && a.will.isEmpty) else { return false }
            return a.gibt.allSatisfy { handelbar($0, von: dran) } && a.will.allSatisfy { handelbar($0, von: a.an) }
        case .antworte: if case .handel = phase { return true } else { return false }
        case .zahle: if case let .schulden(n, _) = phase { return ich.geld >= n } else { return false }
        case .aufgeben: if case .schulden = phase { return true } else { return false }
        case .weiter: return phase == .fertig
        }
    }
    public static func ausloesen(_ f: Int) -> Int { brett[f].pfand * 11 / 10 }
    public func handelbar(_ f: Int, von p: Int) -> Bool {
        besitz[f]?.wem == p && (Self.brett[f].gruppe.map { Self.gruppen[$0].allSatisfy { (besitz[$0]?.haeuser ?? 0) == 0 } } ?? true)
    }
    /// Geld, das man durch Abreißen und Beleihen noch auftreiben kann
    public func notgroschen(_ p: Int) -> Int {
        spieler[p].geld + felder(von: p).reduce(0) { $0 + besitz[$1]!.haeuser * Self.brett[$1].hauspreis / 2 + (besitz[$1]!.beliehen ? 0 : Self.brett[$1].pfand) }
    }

    // MARK: Handeln

    @discardableResult public mutating func tu(_ t: Tat) -> Bool {
        guard darf(t) else { return false }
        let ich = dran, name = spieler[dran].name
        switch t {
        case .wuerfeln: wuerfle()
        case .kaufen:
            guard case let .kaufen(f) = phase else { return false }
            spieler[ich].geld -= Self.brett[f].preis
            besitz[f] = Besitz(wem: ich)
            melde("\(name) kauft \(Self.brett[f].name) für \(Self.brett[f].preis).")
            nachZug()
        case .ablehnen:
            guard case let .kaufen(f) = phase else { return false }
            let dabei = spieler.indices.filter { !spieler[$0].pleite }
            phase = .auktion(Auktion(feld: f, dabei: dabei, dran: ich))
            melde("\(Self.brett[f].name) wird versteigert.")
        case let .biete(n):
            guard case var .auktion(a) = phase else { return false }
            a.gebot = n
            a.bieter = a.dran
            melde("\(spieler[a.dran].name) bietet \(n).")
            naechsterBieter(&a)
        case .passe:
            guard case var .auktion(a) = phase else { return false }
            let raus = a.dran
            melde("\(spieler[raus].name) steigt aus.")
            naechsterBieter(&a, raus: raus)
        case let .baue(f):
            spieler[ich].geld -= Self.brett[f].hauspreis
            besitz[f]!.haeuser += 1
            melde("\(name) baut \(besitz[f]!.haeuser == 5 ? "ein Hotel" : "ein Haus") auf \(Self.brett[f].name).")
        case let .reisseAb(f):
            // Fehlen Häuser im Vorrat, muss mehr als ein Stockwerk weg.
            if besitz[f]!.haeuser == 5, haeuserUebrig < 4 {
                let bleibt = haeuserUebrig
                spieler[ich].geld += (5 - bleibt) * Self.brett[f].hauspreis / 2
                besitz[f]!.haeuser = bleibt
            } else {
                spieler[ich].geld += Self.brett[f].hauspreis / 2
                besitz[f]!.haeuser -= 1
            }
            melde("\(name) reißt auf \(Self.brett[f].name) etwas ab.")
        case let .beleihe(f):
            besitz[f]!.beliehen = true
            spieler[ich].geld += Self.brett[f].pfand
            melde("\(name) beleiht \(Self.brett[f].name) und bekommt \(Self.brett[f].pfand).")
        case let .loeseAus(f):
            besitz[f]!.beliehen = false
            spieler[ich].geld -= Self.ausloesen(f)
            melde("\(name) löst \(Self.brett[f].name) wieder aus.")
        case .kaution:
            spieler[ich].geld -= Self.kaution
            spieler[ich].imGlas = 0
            melde("\(name) zahlt \(Self.kaution) und ist frei.")
        case .freikarte:
            spieler[ich].freikarten -= 1
            spieler[ich].imGlas = 0
            melde("\(name) kommt mit einer Karte frei.")
        case let .handel(a):
            gehandelt.append(a.an)
            phase = .handel(a, danach: phase == .fertig)
        case let .antworte(ja):
            guard case let .handel(a, danach) = phase else { return false }
            if ja {
                spieler[a.von].geld += a.willGeld - a.gibtGeld
                spieler[a.an].geld += a.gibtGeld - a.willGeld
                for f in a.gibt { besitz[f]!.wem = a.an }
                for f in a.will { besitz[f]!.wem = a.von }
                melde("\(spieler[a.von].name) und \(spieler[a.an].name) tauschen.")
            } else { melde("\(spieler[a.an].name) lehnt den Tausch ab.") }
            phase = danach ? .fertig : .wuerfeln
        case .zahle:
            guard case let .schulden(n, an) = phase else { return false }
            phase = .fertig
            bezahle(n, an: an)
            if case .schulden = phase {} else { nachZug() }
        case .aufgeben:
            guard case let .schulden(_, an) = phase else { return false }
            pleite(an: an)
        case .weiter: naechster()
        }
        // Beim Vorausdenken braucht niemand Texte.
        if meldungen.count > 60 { meldungen.removeFirst(meldungen.count - 60) }
        return true
    }

    private var still = false
    private mutating func melde(_ s: String) { if !still { meldungen.append(s) } }
    private mutating func zahl(_ r: Range<Int>) -> Int {
        var z = Zufall(saat)
        saat = z.next()
        return Int.random(in: r, using: &z)
    }

    private mutating func wuerfle() {
        let a = zahl(1..<7), b = zahl(1..<7), name = spieler[dran].name
        wurf = [a, b]
        karte = nil
        if spieler[dran].imGlas > 0 {
            if a == b {
                spieler[dran].imGlas = 0
                melde("\(name) würfelt Pasch und ist frei.")
            } else if spieler[dran].imGlas < 3 {
                spieler[dran].imGlas += 1
                melde("\(name) bleibt im Glas.")
                phase = .fertig
                return
            } else {
                spieler[dran].imGlas = 0
                melde("\(name) muss nach drei Versuchen \(Self.kaution) zahlen.")
                pasche = 0
                bezahle(Self.kaution, an: nil)
                if case .schulden = phase { spieler[dran].ort = (Self.glas + a + b) % 40; return }
            }
            pasche = 0
        } else {
            pasche = a == b ? pasche + 1 : 0
            if pasche == 3 {
                melde("\(name) würfelt dreimal Pasch. Das war zu schnell.")
                insGlas()
                return
            }
            melde("\(name) würfelt \(a + b).")
        }
        gehe(a + b)
    }

    private mutating func gehe(_ n: Int) {
        let neu = spieler[dran].ort + n
        spieler[dran].ort = (neu + 40) % 40
        if neu >= 40 {
            spieler[dran].geld += Self.lohn
            melde("\(spieler[dran].name) kommt über Start und bekommt \(Self.lohn).")
        }
        lande()
    }

    private mutating func lande() {
        let f = spieler[dran].ort, name = spieler[dran].name, feld = Self.brett[f]
        phase = .fertig
        switch feld.art {
        case .strasse, .bahn, .werk:
            guard let b = besitz[f] else { phase = .kaufen(f); return }
            if b.wem != dran, !b.beliehen {
                let m = miete(f, augen: wurf.reduce(0, +))
                melde("\(name) zahlt \(m) Miete an \(spieler[b.wem].name).")
                bezahle(m, an: b.wem)
            }
        case let .steuer(n):
            melde("\(name) zahlt \(n) \(feld.name).")
            bezahle(n, an: nil)
        case .insGlas:
            insGlas()
            return
        case .post, .ueberraschung:
            let l = feld.art == .post ? Self.post : Self.ueberraschung
            let k = l[zahl(0..<l.count)]
            karte = k.0
            melde("\(name) zieht: \(k.0)")
            wirke(k.1)
            return
        default: break
        }
        if case .schulden = phase { return }
        nachZug()
    }

    private mutating func wirke(_ w: Wirkung) {
        switch w {
        case let .geld(n): if n >= 0 { spieler[dran].geld += n } else { bezahle(-n, an: nil) }
        case let .jeder(n):
            let andere = spieler.indices.filter { $0 != dran && !spieler[$0].pleite }
            if n > 0 { for a in andere { let x = min(n, spieler[a].geld); spieler[a].geld -= x; spieler[dran].geld += x } } else {
                for a in andere { let x = min(-n, spieler[dran].geld); spieler[dran].geld -= x; spieler[a].geld += x }
            }
        case let .geheZu(f): gehe((f - spieler[dran].ort + 40) % 40); return
        case let .zurueck(n): spieler[dran].ort -= n; lande(); return
        case .naechsteRutsche:
            let o = spieler[dran].ort
            gehe(Self.bahnen.map { ($0 - o + 40) % 40 }.min()!)
            return
        case .insGlas: insGlas(); return
        case .freikarte: spieler[dran].freikarten += 1
        case let .haeuser(h, o):
            let n = felder(von: dran).reduce(0) { $0 + (besitz[$1]!.haeuser == 5 ? o : besitz[$1]!.haeuser * h) }
            if n > 0 { bezahle(n, an: nil) }
        }
        if case .schulden = phase { return }
        nachZug()
    }

    private mutating func bezahle(_ n: Int, an: Int?) {
        guard spieler[dran].geld >= n else { phase = .schulden(n, an: an); return }
        spieler[dran].geld -= n
        if let an { spieler[an].geld += n }
    }

    private mutating func insGlas() {
        spieler[dran].ort = Self.glas
        spieler[dran].imGlas = 1
        pasche = 0
        melde("\(spieler[dran].name) sitzt im Einweckglas.")
        phase = .fertig
    }

    /// Nach einem Pasch geht es weiter, sonst kommt „Fertig“.
    private mutating func nachZug() { phase = pasche > 0 && spieler[dran].imGlas == 0 ? .wuerfeln : .fertig }

    private mutating func naechsterBieter(_ a: inout Auktion, raus: Int? = nil) {
        let i = a.dabei.firstIndex(of: a.dran)!
        if raus != nil { a.dabei.remove(at: i) } 
        if a.dabei.count == 1, a.bieter == a.dabei[0] || a.dabei.isEmpty, let w = a.bieter { zuschlag(a, w); return }
        if a.dabei.isEmpty { melde("Niemand will \(Self.brett[a.feld].name)."); nachZug(); return }
        a.dran = a.dabei[(raus == nil ? i + 1 : i) % a.dabei.count]
        if a.dran == a.bieter { zuschlag(a, a.dran) } else { phase = .auktion(a) }
    }
    private mutating func zuschlag(_ a: Auktion, _ w: Int) {
        spieler[w].geld -= a.gebot
        besitz[a.feld] = Besitz(wem: w)
        melde("\(spieler[w].name) ersteigert \(Self.brett[a.feld].name) für \(a.gebot).")
        nachZug()
    }

    private mutating func pleite(an: Int?) {
        let wer = dran
        melde("\(spieler[wer].name) ist pleite.")
        for f in felder(von: wer) {
            let x = besitz[f]!
            if let an {
                spieler[an].geld += x.haeuser * Self.brett[f].hauspreis / 2
                besitz[f] = Besitz(wem: an, beliehen: x.beliehen)
            } else { besitz[f] = nil }
        }
        if let an { spieler[an].geld += spieler[wer].geld; spieler[an].freikarten += spieler[wer].freikarten }
        spieler[wer].geld = 0
        spieler[wer].freikarten = 0
        spieler[wer].pleite = true
        pasche = 0
        naechster()
    }

    private mutating func naechster() {
        let uebrig = spieler.indices.filter { !spieler[$0].pleite }
        if uebrig.count == 1 { phase = .ende(uebrig[0]); return }
        pasche = 0
        gehandelt = []
        repeat {
            dran += 1
            if dran == spieler.count { dran = 0; runde += 1 }
        } while spieler[dran].pleite
        if let runden, runde > runden {
            runde = runden
            phase = .ende(uebrig.max { vermoegen($0) < vermoegen($1) }!)
            return
        }
        phase = .wuerfeln
    }

    // MARK: Slimely entscheidet

    /// Wie oft man auf den Gruppen landet und wie gut sich Häuser dort lohnen
    private static let guete = [0.8, 1.1, 1.15, 1.45, 1.3, 1.2, 1.0, 1.15]

    /// Was eine Lage für Spieler p wert ist, samt Aussicht auf vollständige Farben
    func aussicht(_ p: Int) -> Double {
        var w = Double(spieler[p].geld), r = 0
        for (g, felder) in Self.gruppen.enumerated() {
            var n = 0, summe = 0
            for f in felder {
                summe += Self.brett[f].preis
                if let b = besitz[f], b.wem == p { n += 1; w += Double((b.beliehen ? Self.brett[f].pfand : Self.brett[f].preis) + b.haeuser * Self.brett[f].hauspreis) }
            }
            if n == felder.count { w += Double(summe) * Self.guete[g] * 1.1 } else if n == felder.count - 1 { w += Double(summe) * Self.guete[g] * 0.18 }
        }
        for f in Self.bahnen + Self.werke { if let b = besitz[f], b.wem == p { w += Double(b.beliehen ? Self.brett[f].pfand : Self.brett[f].preis) } }
        for f in Self.bahnen where besitz[f]?.wem == p { r += 1 }
        return w + [0, 0, 80, 220, 420][r]
    }

    /// Bis zu diesem Preis würde p das Feld nehmen
    func grenze(_ f: Int, _ p: Int, stufe: Int) -> Int {
        var n = self
        n.besitz[f] = Besitz(wem: p)
        var w = n.aussicht(p) - aussicht(p)
        // Anderen eine Farbe zu verderben ist auch etwas wert.
        if stufe > 1, let g = Self.brett[f].gruppe, spieler.indices.contains(where: { q in q != p && Self.gruppen[g].allSatisfy { $0 == f || besitz[$0]?.wem == q } }) { w += Double(Self.brett[f].preis) * 0.4; }
        return Int(w * (stufe == 1 ? 0.55 : 0.95))
    }

    /// Geld, das er zurückhält, je nachdem was ihm an Mieten droht
    private func reserve(_ p: Int, _ stufe: Int) -> Int {
        guard stufe > 1 else { return 40 }
        let o = spieler[p].ort
        let droht = (2...12).map { d in let f = (o + d) % 40; return besitz[f].map { $0.wem != p ? miete(f, augen: 7) : 0 } ?? 0 }.max() ?? 0
        // Beleihen geht immer noch, deshalb muss nicht die ganze Miete bar da sein.
        return min(400, max(60, droht / 2))
    }

    /// Soll p den Tausch annehmen?
    public func lohnt(_ a: Angebot, fuer p: Int, stufe: Int) -> Bool {
        var n = self
        n.spieler[a.von].geld += a.willGeld - a.gibtGeld
        n.spieler[a.an].geld += a.gibtGeld - a.willGeld
        for f in a.gibt { n.besitz[f]!.wem = a.an }
        for f in a.will { n.besitz[f]!.wem = a.von }
        let q = p == a.von ? a.an : a.von
        let mein = n.aussicht(p) - aussicht(p), sein = n.aussicht(q) - aussicht(q)
        return switch stufe {
        case 1: mein > -30
        default: mein > 20 && mein > sein * 0.35
        }
    }

    private func vorschlag(stufe: Int) -> Angebot? {
        let p = dran
        for g in [3, 4, 5, 2, 1, 7, 6, 0] {
            let fehlt = Self.gruppen[g].filter { besitz[$0]?.wem != p }
            guard fehlt.count == 1, let q = besitz[fehlt[0]]?.wem, !gehandelt.contains(q), handelbar(fehlt[0], von: q) else { continue }
            // Erst eine Straße anbieten, die ihm eine Farbe voll macht, dann Geld drauflegen.
            let tausch = felder(von: p).filter { f in Self.brett[f].gruppe.map { h in h != g && !komplett(h, p) } ?? true }.filter { handelbar($0, von: p) }
            let bar = max(0, spieler[p].geld - reserve(p, stufe))
            for gibt in [[]] + tausch.map({ [$0] }) {
                for geld in stride(from: 0, through: bar, by: 50) {
                    let a = Angebot(von: p, an: q, gibt: gibt, gibtGeld: geld, will: fehlt, willGeld: 0)
                    if darf(.handel(a)), lohnt(a, fuer: q, stufe: 2), lohnt(a, fuer: p, stufe: 2) { return a }
                }
            }
        }
        return nil
    }

    /// Der nächste Schritt für den, der gerade entscheiden muss. Außer auf „Leicht“ spielt er die Möglichkeiten vorher im Kopf durch.
    public func entscheidung(stufe: Int, proben gewuenscht: Int? = nil) -> Tat {
        let zuerst = einfach(stufe: min(2, stufe)), p = amZug, proben = gewuenscht ?? (stufe == 2 ? 5 : 40)
        guard stufe > 1 else { return zuerst }
        var wahl = [zuerst]
        func auch(_ t: Tat) { if darf(t), !wahl.contains(t) { wahl.append(t) } }
        switch phase {
        case .kaufen: auch(.kaufen); auch(.ablehnen)
        case let .auktion(a): auch(.biete(a.gebot + 10)); auch(.passe)
        case .handel: auch(.antworte(true)); auch(.antworte(false))
        case .wuerfeln, .fertig:
            if spieler[p].imGlas > 0, phase == .wuerfeln { auch(.wuerfeln); auch(.freikarte); auch(.kaution) } else {
                auch(phase == .wuerfeln ? .wuerfeln : .weiter)
                for f in felder(von: p).filter({ darf(.baue($0)) }).sorted(by: { bauwert($0, 2) > bauwert($1, 2) }).prefix(2) { auch(.baue(f)) }
            }
        default: return zuerst
        }
        guard wahl.count > 1 else { return zuerst }
        var beste = zuerst, wert = -Double.infinity
        for t in wahl {
            var w = 0.0
            for n in 0..<proben {
                var g = self
                // Andere Würfel als im echten Spiel, sonst wüsste er, was kommt.
                g.saat = UInt64(n) &* 0x9E37_79B9 &+ UInt64(runde * 40 + spieler[p].ort)
                g.still = true
                g.tu(t)
                let bis = g.runde + 14
                while g.ende == nil, g.runde < bis { g.tu(g.einfach(stufe: 2, handeln: false)) }
                if let e = g.ende { w += e == p ? 1 : 0 } else {
                    let alle = g.spieler.indices.map { g.spieler[$0].pleite ? 0 : max(0, g.aussicht($0)) }
                    w += alle[p] / max(1, alle.reduce(0, +))
                }
            }
            if w > wert + 0.000_1 { wert = w; beste = t }
        }
        return beste
    }

    private func einfach(stufe: Int, handeln: Bool = true) -> Tat {
        let p = amZug
        switch phase {
        case let .kaufen(f):
            let preis = Self.brett[f].preis
            guard darf(.kaufen) else { return .ablehnen }
            // Auf „Leicht“ lässt er jede vierte Gelegenheit liegen und spart zu viel.
            if stufe == 1 { return (runde + f) % 4 != 0 && spieler[p].geld - preis > 150 ? .kaufen : .ablehnen }
            return grenze(f, p, stufe: stufe) >= preis && spieler[p].geld - preis >= min(80, reserve(p, stufe) / 3) ? .kaufen : .ablehnen
        case let .auktion(a):
            let hoechst = min(grenze(a.feld, p, stufe: stufe), spieler[p].geld - (stufe == 1 ? 100 : reserve(p, stufe) / 2))
            let n = a.gebot + (a.gebot < 100 ? 10 : 20)
            return n <= hoechst && darf(.biete(n)) ? .biete(n) : .passe
        case let .handel(a, _): return .antworte(lohnt(a, fuer: p, stufe: stufe))
        case let .schulden(n, _):
            if spieler[p].geld >= n { return .zahle }
            if notgroschen(p) < n { return .aufgeben }
            let meine = felder(von: p)
            // Zuerst Einzelstücke beleihen, dann Häuser abreißen, volle Farben zuletzt.
            func rang(_ f: Int) -> Double { Self.brett[f].gruppe.map { komplett($0, p) ? 1000 * Self.guete[$0] : Double(Self.brett[f].preis) } ?? 300 }
            if let f = meine.filter({ darf(.beleihe($0)) }).min(by: { rang($0) < rang($1) }), rang(f) < 700 { return .beleihe(f) }
            if let f = meine.filter({ darf(.reisseAb($0)) }).min(by: { Self.guete[Self.brett[$0].gruppe!] < Self.guete[Self.brett[$1].gruppe!] }) { return .reisseAb(f) }
            if let f = meine.first(where: { darf(.beleihe($0)) }) { return .beleihe(f) }
            return .aufgeben
        case .wuerfeln, .fertig:
            if spieler[p].imGlas > 0, phase == .wuerfeln {
                // Früh raus und kaufen, spät lieber sitzen bleiben.
                let frei = Self.brett.indices.count { Self.brett[$0].kaeuflich && besitz[$0] == nil }
                if stufe == 1 || frei > 8 { if darf(.freikarte) { return .freikarte }; if spieler[p].geld > 250, darf(.kaution) { return .kaution } }
                return .wuerfeln
            }
            if let b = ausbau(p, stufe) { return b }
            if handeln, stufe > 1, let a = vorschlag(stufe: stufe) { return .handel(a) }
            return phase == .wuerfeln ? .wuerfeln : .weiter
        case .ende: return .weiter
        }
    }

    private func ausbau(_ p: Int, _ stufe: Int) -> Tat? {
        let halt = reserve(p, stufe)
        let meine = felder(von: p)
        // Auf „Leicht“ hört er nach zwei Häusern auf, kurz bevor es sich richtig lohnt.
        if let f = meine.filter({ f in darf(.baue(f)) && (stufe > 1 || besitz[f]!.haeuser < 2) && spieler[p].geld - Self.brett[f].hauspreis >= halt })
            // Überall zuerst drei Häuser, dort springt die Miete am stärksten.
            .max(by: { bauwert($0, stufe) < bauwert($1, stufe) }), stufe == 1 ? spieler[p].geld > 500 : true { return .baue(f) }
        if let f = meine.first(where: { darf(.loeseAus($0)) && spieler[p].geld - Self.ausloesen($0) >= halt + 150 }) { return .loeseAus(f) }
        return nil
    }
    private func bauwert(_ f: Int, _ stufe: Int) -> Double {
        let h = besitz[f]!.haeuser, m = Self.brett[f].mieten
        guard stufe > 1 else { return Double(-h) }
        return (h < 3 ? 100 : 0) + Self.guete[Self.brett[f].gruppe!] * Double(m[h + 1] - m[h]) / Double(Self.brett[f].hauspreis)
    }
}
