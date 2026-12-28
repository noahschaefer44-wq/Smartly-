import Foundation

/// Der Weg durch ein Spiel: drei Stufen mit Lektionen, kurzen Partien, einem Tor davor und einem Endgegner am Ende.
/// Was geschafft ist, steht als Kennung in `Lernstand.lektionen`, alte Lektionen zählen also weiter.
public struct Lernpfad: Sendable {
    public struct Station: Identifiable, Hashable, Sendable {
        public enum Art: String, Sendable { case tor, lektion, kurz, endgegner }
        public let id: String, art: Art, titel: String, stufe: Int
    }
    public let kasten: String
    public let stationen: [Station]

    public static let stufen = ["Einstieg", "Fortgeschritten", "Profi"]

    /// Welche Lektion in welche Stufe gehört
    static let plan: [String: [[String]]] = [
        "monopoly": [["immo-regeln", "wuerfel", "bahnhoefe"], ["orange-zuerst", "drei-haeuser", "verhandeln"], ["hausknappheit", "gefaengnis", "geld-halten"]],
        "catan": [["siedler-regeln", "zahlen", "startplatz"], ["holz-lehm", "hafen", "catan-handeln"], ["raeuber", "catan-meer", "catan-staedte"]],
        "poker": [["poker-ablauf", "poker-blaetter", "poker-start"], ["poker-position", "poker-outs", "poker-potodds"], ["poker-bluff", "poker-kopf"]],
        "schach": [["schach-figuren", "schach-eroeffnung", "grundreihenmatt"], ["gabel", "fesselung", "spiess"], ["abzugsangriff", "ablenkung", "zwischenzug", "opposition"]],
        "dame": [["dame-regeln"], ["dame-mitte", "dame-grundreihe"], ["dame-opfer"]],
        "muehle": [["muehle-regeln"], ["muehle-anfang", "zwickmuehle"], ["muehle-einsperren"]],
        "vier": [["vier-regeln"], ["vier-mitte", "vier-zwickmuehle"], ["vier-zugzwang"]],
    ]

    public init?(_ kasten: String, titel: (String) -> String?) {
        guard let p = Self.plan[kasten] else { return nil }
        self.kasten = kasten
        var l: [Station] = []
        for (n, ids) in p.enumerated() {
            if n > 0 { l.append(.init(id: "tor:\(kasten):\(n)", art: .tor, titel: "Tor zu „\(Self.stufen[n])“", stufe: n)) }
            for (i, id) in ids.enumerated() {
                l.append(.init(id: id, art: .lektion, titel: titel(id) ?? id, stufe: n))
                // Die kurze Partie kommt vor der letzten Lektion, wenn es mehrere gibt, sonst danach.
                if i == max(0, ids.count - 2) { l.append(.init(id: "kurz:\(kasten):\(n)", art: .kurz, titel: Stationsspiel(kasten, n, boss: false)?.titel ?? "Kurze Partie", stufe: n)) }
            }
            l.append(.init(id: "boss:\(kasten):\(n)", art: .endgegner, titel: "Endgegner", stufe: n))
        }
        stationen = l
    }

    public func offen(stufe n: Int, _ fertig: Set<String>) -> Bool {
        n == 0 || fertig.contains("tor:\(kasten):\(n)") || stationen.filter { $0.stufe == n - 1 && $0.art != .tor }.allSatisfy { fertig.contains($0.id) }
    }
    /// Tore darf man immer versuchen, alles andere kommt der Reihe nach.
    public func offen(_ s: Station, _ fertig: Set<String>) -> Bool {
        if s.art == .tor || fertig.contains(s.id) { return true }
        return offen(stufe: s.stufe, fertig) && stationen.prefix { $0.id != s.id }.filter { $0.stufe == s.stufe && $0.art != .tor }.allSatisfy { fertig.contains($0.id) }
    }
    /// Wo Slimely gerade sitzt: die erste offene Station der weitesten Stufe, sonst eine frühere, die noch fehlt
    public func hier(_ fertig: Set<String>) -> Station? {
        let zuTun = stationen.filter { $0.art != .tor && !fertig.contains($0.id) && offen($0, fertig) }
        return zuTun.max { $0.stufe < $1.stufe }
    }
    public func geschafft(_ fertig: Set<String>) -> Int { stationen.count { $0.art != .tor && fertig.contains($0.id) } }
    public var laenge: Int { stationen.count { $0.art != .tor } }
    public func pokal(_ fertig: Set<String>) -> Bool { fertig.contains("boss:\(kasten):2") }

    // MARK: Tor

    public struct Torfrage: Hashable, Sendable { public let lektion: String, schritt: Int }
    public static let torfragen = 6, torziel = 5

    /// Aufgaben aus den Lektionen, die man mit dem Tor überspringt. Bei jedem Versuch andere.
    public func tor(_ stufe: Int, aus alle: [Lehrstunde], zufall: inout some RandomNumberGenerator) -> [Torfrage] {
        let ids = (Self.plan[kasten] ?? []).prefix(stufe).flatMap { $0 }
        var vorrat = ids.map { id -> [Torfrage] in
            guard let l = alle.first(where: { $0.id == id }) else { return [] }
            return l.schritte.indices.filter { l.schritte[$0].aufgabe != nil && l.schritte[$0].tor != nil }.map { Torfrage(lektion: id, schritt: $0) }.shuffled(using: &zufall)
        }
        var aus: [Torfrage] = []
        // Reihum, damit jede Lektion vorkommt
        while aus.count < Self.torfragen, vorrat.contains(where: { !$0.isEmpty }) {
            for i in vorrat.indices.shuffled(using: &zufall) where !vorrat[i].isEmpty && aus.count < Self.torfragen { aus.append(vorrat[i].removeFirst()) }
        }
        return aus.shuffled(using: &zufall)
    }
}

extension Lernstand {
    public func hat(_ k: Kleidung) -> Bool { lektionen.contains(k.station) }
    /// Zeichnungen, die Slimely gerade trägt
    public var tracht: [String] { [kleid, hut].compactMap { Kleidung[$0] }.filter(hat).map(\.code) }
    /// Neu Gewonnenes zieht er gleich an.
    public mutating func zieheAn(_ k: Kleidung) { if k.platz == .hut { hut = k.id } else { kleid = k.id } }
}

/// Eine Partie, die auf dem Weg liegt: eine kurze mitten im Spiel oder der Endgegner.
public struct Stationsspiel: Identifiable, Sendable {
    public enum Start: Sendable { case schach(String?), dame(Dame), muehle(Muehle), vier(VierGewinnt), schleimhausen(Immobilien), neuland(Siedler), poker(Poker) }
    public let id: String, titel: String, auftrag: String, staerke: Int, boss: Bool, farbe: UInt32
    /// Baut die Anfangsstellung. Kostet bei Partien, die schon laufen, etwas Rechenzeit, deshalb erst beim Losspielen.
    public let start: @Sendable () -> Start

    static let namen = ["Du", "Slimely", "Glibbi", "Wabbel", "Schlotz"]

    public init?(id: String) {
        let t = id.split(separator: ":").map(String.init)
        guard t.count == 3, let n = Int(t[2]) else { return nil }
        self.init(t[1], n, boss: t[0] == "boss")
    }

    public init?(_ kasten: String, _ n: Int, boss: Bool, saat: UInt64 = .random(in: 0 ... .max)) {
        guard (0...2).contains(n), let k = Spielkasten.alle.first(where: { $0.id == kasten }) else { return nil }
        id = "\(boss ? "boss" : "kurz"):\(kasten):\(n)"
        self.boss = boss
        staerke = boss ? n + 1 : max(1, n)
        farbe = [0xE2574A, 0x9B7BD8, 0xF2A23F][n]
        @Sendable func leute(_ g: Int) -> [String] { Array(Self.namen.prefix(g + 1)) }
        if boss {
            titel = "Endgegner"
            switch k.spiel {
            case .schach: start = { .schach(nil) }; auftrag = "Setz mich matt."
            case .dame: start = { .dame(Dame()) }; auftrag = "Schlag alle meine Steine oder sperr sie ein."
            case .muehle: start = { .muehle(Muehle()) }; auftrag = "Lass mir nur zwei Steine übrig."
            case .vier: start = { .vier(VierGewinnt()) }; auftrag = "Bring vier in eine Reihe."
            case .schleimhausen: start = { .schleimhausen(Immobilien(namen: leute(n + 1), runden: [12, 18, 25][n], saat: saat)) }; auftrag = "Sei nach \([12, 18, 25][n]) Runden am reichsten."
            case .neuland: start = { .neuland(Siedler(namen: leute(n + 1), ziel: [6, 8, 10][n], saat: saat)) }; auftrag = "Hol dir \([6, 8, 10][n]) Punkte vor allen anderen."
            case .poker: start = { .poker(Poker(namen: leute([1, 2, 4][n]), haende: [8, 12, 18][n], saat: saat)) }; auftrag = "Hab nach \([8, 12, 18][n]) Händen die meisten Chips."
            case nil: return nil
            }
            return
        }
        switch k.spiel {
        case .schach:
            (titel, auftrag) = [("Zwei Türme", "Setz den König mit deinen zwei Türmen matt."), ("Dame gegen König", "Setz den König mit Dame und König matt. Pass auf, dass er immer noch ziehen kann."), ("Der letzte Bauer", "Bring den Bauern durch und mach eine Dame daraus.")][n]
            start = { .schach(["8/8/3k4/8/8/8/R7/1R2K3 w - - 0 1", "8/8/3k4/8/8/8/4K3/3Q4 w - - 0 1", "4k3/8/4K3/4P3/8/8/8/8 w - - 0 1"][n]) }
        case .dame:
            (titel, auftrag) = [("Fünf gegen drei", "Du hast zwei Steine mehr. Mach daraus einen Sieg."), ("Deine erste Dame", "Dein Weg ist frei. Hol dir die Dame und räum auf."), ("Endspiel", "Nur noch wenige Steine. Komm durch, bevor ich es tue.")][n]
            start = { .dame(Dame([["........", "..s.....", ".......s", "....s...", ".....w..", "..w.w...", ".w......", "......w."],
                                ["........", "s.....s.", ".w......", "......s.", "...w....", "......w.", ".....w..", "..w....."],
                                ["........", "......s.", ".s......", "..w.....", ".....s..", "....w...", ".w...w..", "w......."]][n], dran: 1)) }
        case .muehle:
            (titel, auftrag) = [("Mehr Steine", "Du hast sieben, ich habe vier. Schließ Mühlen, bis mir nur zwei bleiben."), ("Die Mühle steht", "Du hast eine Zwickmühle. Pendle, bis ich nicht mehr kann."), ("Eng wird es", "Gleich viele Steine, aber meine stehen schlecht.")][n]
            @Sendable func brett(_ ich: [Int], _ er: [Int]) -> [Int8] { var f = [Int8](repeating: 0, count: 24); ich.forEach { f[$0] = 1 }; er.forEach { f[$0] = -1 }; return f }
            start = { .muehle([Muehle(felder: brett([0, 1, 3, 9, 13, 15, 21], [4, 10, 18, 23]), dran: 1),
                             Muehle(felder: brett([0, 6, 7, 8, 14, 17], [2, 4, 11, 12, 19, 21]), dran: 1),
                             Muehle(felder: brett([1, 9, 3, 13, 15, 7], [0, 2, 4, 6, 12, 20]), dran: 1)][n]) }
        case .vier:
            (titel, auftrag) = [("Fast geschafft", "Du bist im Vorteil. Finde die Reihe."), ("Mitten im Spiel", "Bau eine doppelte Drohung, bevor ich es tue."), ("Volles Brett", "Zähl die Felder. Wer muss am Ende wohin?")][n]
            start = { .vier([VierGewinnt([".......", ".......", ".......", "...x...", "..ox...", ".oxxo.."], dran: 1),
                           VierGewinnt([".......", ".......", "...o...", "...x...", "..ox...", "..xxo.."], dran: 1),
                           VierGewinnt([".......", "...o...", "...x...", "..oox..", "..xxo..", ".oxxo.."], dran: 1)][n]) }
        case .schleimhausen:
            (titel, auftrag) = [("Sechs Runden", "Die ersten Runden laufen schon. Sei nach sechs weiteren am reichsten."), ("Eine volle Farbe", "Dir gehört schon eine ganze Farbe. Mach etwas daraus."), ("Knapp bei Kasse", "Zu dritt, und überall stehen Häuser. Komm heil durch acht Runden.")][n]
            start = { .schleimhausen(Immobilien.mittendrin(n, namen: leute(n == 2 ? 2 : 1))) }
        case .neuland:
            (titel, auftrag) = [("Kleine Insel", "Wer zuerst fünf Punkte hat, gewinnt. Die ersten Siedlungen stehen schon."), ("Zu dritt", "Zwei Nachbarn wollen denselben Platz. Sei zuerst bei sechs Punkten."), ("Der Räuber geht um", "Hol sechs Punkte, während die anderen dich bremsen.")][n]
            start = { .neuland(Siedler.mittendrin(namen: leute(n == 0 ? 1 : n + 1), ziel: n == 0 ? 5 : 6, saat: saat)) }
        case .poker:
            (titel, auftrag) = [("Nur wir zwei", "Fünf Hände gegen mich. Hab am Ende mehr Chips."), ("Kleiner Stapel", "Alle haben nur 300 Chips. Wähl deine Hände gut aus."), ("Voller Tisch", "Vier Gegner, sechs Hände. Bleib ruhig.")][n]
            start = { .poker(Poker(namen: leute([1, 2, 4][n]), chips: [1000, 300, 600][n], haende: [5, 6, 6][n], saat: saat)) }
        case nil: return nil
        }
    }
}

extension Immobilien {
    /// Eine Partie, die schon läuft. Die Startzahlen sind so gesucht, dass die Lage zum Auftrag passt.
    public static func mittendrin(_ n: Int, namen: [String], saat s: UInt64? = nil) -> Immobilien {
        let saat = s ?? saaten[n], bis = [5, 9, 12][n]
        var g = Immobilien(namen: namen, runden: bis + [6, 8, 8][n], saat: saat), k = 0
        while k < 900, g.ende == nil, g.runde < bis || g.amZug != 0 || g.phase != .wuerfeln { g.tu(g.entscheidung(stufe: 2, proben: 1)); k += 1 }
        return g
    }
    static let saaten: [UInt64] = [36, 90, 16]
}

extension Siedler {
    static func mittendrin(namen: [String], ziel: Int, saat: UInt64) -> Siedler {
        var g = Siedler(namen: namen, ziel: ziel, saat: saat), k = 0
        while k < 60, g.phase == .setzen { g.tu(g.entscheidung(stufe: 2)); k += 1 }
        return g
    }
}

// MARK: Strategien im Leben

/// „Was ist gerade los?“ Jede Lage führt zu Fällen, die man selbst entscheidet.
public struct Lebenslage: Identifiable, Hashable, Sendable {
    public let id: String, titel: String, unten: String, szene: String, farbe: UInt32, faelle: [String]

    public static let alle: [Lebenslage] = [
        .init(id: "streit", titel: "Jemand sieht es anders", unten: "Reden, ohne dass es knallt", szene: "politik", farbe: 0x2F5FC4, faelle: ["stahlmann", "sokratische-fragen", "zugestaendnis"]),
        .init(id: "trick", titel: "Jemand trickst im Gespräch", unten: "Erkennen und ruhig bleiben", szene: "krimi", farbe: 0x3B3F8F, faelle: ["whataboutism", "gish-galopp", "beweislast", "rahmen-setzen"]),
        .init(id: "entscheiden", titel: "Ich muss mich entscheiden", unten: "Bevor es teuer wird", szene: "psychologie", farbe: 0x7A3FA0, faelle: ["zweite-ordnung", "umkehren", "vom-ersten-her-denken", "nebel-des-krieges"]),
        .init(id: "stimmt", titel: "Stimmt das überhaupt?", unten: "Nachprüfen statt glauben", szene: "mythen", farbe: 0x4A3B8C, faelle: ["ockhams-rasiermesser", "bayes"]),
        .init(id: "voran", titel: "Ich komme nicht voran", unten: "Lernen, sortieren, merken", szene: "schule", farbe: 0x0F6E82, faelle: ["eisenhower", "pareto", "feynman-methode", "gedaechtnispalast"]),
        .init(id: "unterlegen", titel: "Der andere ist stärker", unten: "Sieben Schlachten, in denen du führst", szene: "geschichte", farbe: 0x8A5A2B, faelle: ["umfassung", "schiefe-schlachtordnung", "engpass", "austerlitz", "verbrannte-erde", "guerilla", "ooda"]),
        .init(id: "zusammen", titel: "Wir müssen zusammenarbeiten", unten: "Führen und vertrauen", szene: "fussball", farbe: 0xB8325F, faelle: ["auftragstaktik", "gefangenendilemma"]),
    ]
    public static func zu(_ fall: String) -> Lebenslage? { alle.first { $0.faelle.contains(fall) } }
}
