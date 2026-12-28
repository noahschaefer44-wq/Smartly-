import Foundation

/// Eine kurze Lektion, in der sich etwas bewegt: erst zeigen, dann mitmachen. Quelle: Content/lektionen, Schreibweise in INHALTE.md.
/// Alles liegt auf einer Fläche, die 100 breit und `brett.hoehe` hoch ist.
public struct Lehrstunde: Identifiable, Sendable, Hashable {
    public enum Brettart: String, Sendable, CaseIterable {
        case schach, dame, muehle, vier, immo, siedler, karte, tafel
        public var hoehe: Double { switch self { case .vier: 86; case .siedler: Siedler.flaeche.h; case .karte, .tafel: 80; default: 100 } }
        /// So nah muss man an einem Feld tippen
        var greifweite: Double { switch self { case .schach, .dame: 7; case .muehle: 9; case .vier: 60; case .immo: 6; case .siedler: 6; default: 12 } }
    }

    public struct Stein: Identifiable, Sendable, Hashable {
        public enum Art: Sendable, Hashable {
            case schach(Int8), dame, koenigin, scheibe, kasten, kreis, slime, wort, truppe, spielkarte(Spielkarte), rueckseite, wuerfel(Int), haus(Int), siedlung, stadt, strasse, nebel
        }
        public let id: String
        public internal(set) var art: Art, x: Double, y: Double, b: Double, h: Double, farbe: String, text = "", dreh = 0.0
    }
    /// Hervorgehobenes Feld, oder mit Breite und Höhe ein Rahmen um einen Stein
    public struct Marke: Sendable, Hashable { public let x: Double, y: Double, farbe: String, feld: String; public var b = 0.0, h = 0.0 }
    public struct Pfeil: Sendable, Hashable { public let vonX: Double, vonY: Double, nachX: Double, nachY: Double, farbe: String }
    public enum Aufgabe: Sendable, Hashable {
        case tippe(ziele: [Marke], text: String, tipp: String)
        /// Die erste Antwort ist die richtige.
        case wahl(frage: String, antworten: [String])
    }
    /// Was passiert, wenn man sich falsch entscheidet: ein Satz und ein oder mehrere Bilder nacheinander
    public struct Folge: Sendable, Hashable {
        public internal(set) var satz: String, bilder: [[Stein]]
        public internal(set) var marken: [Marke] = [], pfeile: [Pfeil] = []
    }
    public struct Schritt: Sendable, Hashable {
        public var satz: String
        public var steine: [Stein] = []
        public var marken: [Marke] = [], pfeile: [Pfeil] = []
        public var aufgabe: Aufgabe?
        /// Nach der Nummer der falschen Antwort. 0 gilt für jeden falschen Tipp aufs Brett.
        public var folgen: [Int: Folge] = [:]
        /// Einleitung, mit der die Aufgabe allein stehen kann. Nur solche kommen in die Tore vor den Stufen.
        public var tor: String?
    }
    /// Unbewegter Untergrund einer Landkarte
    public struct Gelaende: Sendable, Hashable { public let art: String, punkte: [Double] }

    public let id: String, kasten: String, titel: String, unten: String
    public internal(set) var brett = Brettart.tafel
    public internal(set) var gelaende: [Gelaende] = []
    /// Startzahl der Insel, nur für Neuland-Lektionen
    public internal(set) var insel: UInt64 = 1
    public internal(set) var schritte: [Schritt] = []

    /// Lesen oder zuhören, zusehen und überlegen
    public var minuten: Int { max(1, Int((Double(schritte.count) * 12 + Double(schritte.count { $0.aufgabe != nil }) * 10) / 60 + 0.5)) }

    public static let farben: [String: UInt32] = ["blau": 0x5B8DEF, "rot": 0xE2574A, "gruen": 0x5FAE58, "gelb": 0xF2C14B, "orange": 0xEE9640, "lila": 0x9B7BD8, "grau": 0x9AA0A8, "pink": 0xE07FB0,
                                                  "weiss": 0xFFFFFF, "schwarz": 0x33343A, "braun": 0x96683F, "hell": 0xDDE6F5, "tuerkis": 0x45AFB5]

    // MARK: Felder

    public static func punkt(_ t: String, auf brett: Brettart) -> (x: Double, y: Double)? {
        if t.contains(",") {
            let z = t.split(separator: ",").compactMap { Double($0) }
            return z.count == 2 ? (z[0], z[1]) : nil
        }
        let c = Array(t)
        func buchstabe(_ n: Int) -> Int? { c.count == 2 ? "abcdefgh".firstIndex(of: c[0]).map { "abcdefgh".distance(from: "abcdefgh".startIndex, to: $0) }.flatMap { $0 < n ? $0 : nil } : nil }
        switch brett {
        case .schach, .dame:
            guard let x = buchstabe(8), let y = c[1].wholeNumberValue, (1...8).contains(y) else { return nil }
            return ((Double(x) + 0.5) * 12.5, (8.5 - Double(y)) * 12.5)
        case .muehle:
            guard let x = buchstabe(7), let y = c[1].wholeNumberValue, (1...7).contains(y), Muehle.punkte.contains(where: { $0.x == x && $0.y == 7 - y }) else { return nil }
            return (8 + Double(x) * 14, 8 + Double(7 - y) * 14)
        case .vier:
            guard let x = buchstabe(7), let y = c[1].wholeNumberValue, (1...6).contains(y) else { return nil }
            return ((Double(x) + 0.5) * 100 / 7, (6.5 - Double(y)) * 86 / 6)
        case .immo:
            guard let n = Int(t), (0..<40).contains(n) else { return nil }
            let r = Immobilien.rahmen(n)
            return (r.x + r.b / 2, r.y + r.h / 2)
        case .siedler:
            guard let a = c.first, let n = Int(t.dropFirst()) else { return nil }
            switch a {
            case "h" where Siedler.hexe.indices.contains(n): return Siedler.platz(Siedler.hexe[n])
            case "e" where Siedler.ecken.indices.contains(n): return Siedler.platz(Siedler.ecken[n])
            case "k" where Siedler.kanten.indices.contains(n):
                let p = Siedler.ecken[Siedler.kanten[n][0]], q = Siedler.ecken[Siedler.kanten[n][1]]
                return Siedler.platz((x: (p.x + q.x) / 2, y: (p.y + q.y) / 2))
            default: return nil
            }
        default: return nil
        }
    }

    // MARK: Lesen

    public struct Fehler: Error, CustomStringConvertible { public let description: String }

    public static func lies(_ text: String) throws -> [Lehrstunde] {
        var alle: [Lehrstunde] = [], jetzt: Lehrstunde?, stand: [Stein] = [], zeile = 0, zweig: Int?, haupt: [Stein] = []
        // Ein Zweig endet mit dem nächsten Satz, dann geht es auf dem Hauptweg weiter.
        func zurueck() { if zweig != nil { stand = haupt; zweig = nil } }
        func f(_ s: String) -> Fehler { Fehler(description: "Zeile \(zeile), \(jetzt?.id ?? "?"): \(s)") }
        func teile(_ s: Substring) -> [String] { s.split(separator: "|", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) } }

        for roh in text.split(separator: "\n", omittingEmptySubsequences: false) {
            zeile += 1
            let z = roh.trimmingCharacters(in: .whitespaces)
            if z.isEmpty || z.hasPrefix("#") { continue }
            if z.hasPrefix("@") {
                zurueck()
                if let j = jetzt { alle.append(j) }
                let t = teile(z.dropFirst())
                guard t.count == 4 else { jetzt = nil; throw f("Kopf braucht Kennung, Kasten, Titel und Unterzeile") }
                jetzt = Lehrstunde(id: t[0], kasten: t[1], titel: t[2], unten: t[3])
                stand = []
                continue
            }
            guard var l = jetzt else { throw f("Zeile vor der ersten Lektion") }
            if z.hasPrefix("=") {
                zurueck()
                l.schritte.append(.init(satz: z.dropFirst().trimmingCharacters(in: .whitespaces), steine: stand))
                jetzt = l
                continue
            }
            let befehl = String(z.prefix { $0 != " " }), rest = z.dropFirst(befehl.count).trimmingCharacters(in: .whitespaces)
            let w = rest.prefix { $0 != "|" }.split(separator: " ").map(String.init)
            let schild = rest.firstIndex(of: "|").map { rest[rest.index(after: $0)...].trimmingCharacters(in: .whitespaces) } ?? ""
            func p(_ i: Int) throws -> (x: Double, y: Double) {
                guard w.indices.contains(i), let q = punkt(w[i], auf: l.brett) else { throw f("„\(w.indices.contains(i) ? w[i] : "")“ ist kein Feld") }
                return q
            }
            func mass(_ i: Int, _ d: (Double, Double)) -> (Double, Double) {
                guard w.indices.contains(i) else { return d }
                let m = w[i].split(separator: ",").compactMap { Double($0) }
                return m.count == 2 ? (m[0], m[1]) : m.count == 1 ? (m[0], m[0]) : d
            }
            func farbe(_ i: Int, _ d: String) throws -> String {
                guard w.indices.contains(i) else { return d }
                guard farben[w[i]] != nil else { throw f("Farbe „\(w[i])“ gibt es nicht") }
                return w[i]
            }
            /// Ein Stein nach seiner Kennung oder nach dem Feld, auf dem er steht
            func finde(_ t: String) -> Int? {
                if let i = stand.firstIndex(where: { $0.id == t }) { return i }
                guard let q = punkt(t, auf: l.brett) else { return nil }
                return stand.lastIndex { abs($0.x - q.x) < 0.6 && abs($0.y - q.y) < 0.6 }
            }
            func stein(_ t: String) throws -> Int { if let i = finde(t) { return i }; throw f("Auf „\(t)“ steht nichts") }
            func neu(_ s: Stein) throws { if stand.contains(where: { $0.id == s.id }) { throw f("„\(s.id)“ gibt es schon") }; stand.append(s) }
            func frisch() -> String { "\(l.id)-\(zeile)-\(stand.count)" }

            if befehl == "folge" {
                guard let n = w.first.flatMap({ Int($0) }), !schild.isEmpty, !l.schritte.isEmpty else { throw f("folge Nummer | Satz") }
                if case let .wahl(_, a) = l.schritte[l.schritte.count - 1].aufgabe, n == 0 || n >= a.count { throw f("Antwort \(n) gibt es nicht oder sie ist richtig") }
                zurueck()
                haupt = stand
                zweig = n
                l.schritte[l.schritte.count - 1].folgen[n] = Folge(satz: schild, bilder: [stand])
                jetzt = l
                continue
            }
            if befehl == "tor" {
                guard !l.schritte.isEmpty, l.schritte[l.schritte.count - 1].aufgabe != nil else { throw f("tor gehört unter eine Aufgabe") }
                l.schritte[l.schritte.count - 1].tor = schild
                jetzt = l
                continue
            }
            switch befehl {
            case "brett":
                guard let b = Brettart(rawValue: rest) else { throw f("Brett „\(rest)“ gibt es nicht") }
                l.brett = b
            case "insel": l.insel = UInt64(rest) ?? 1
            case "fluss", "meer", "wald", "berg", "stadt", "hang": l.gelaende.append(.init(art: befehl, punkte: rest.split { $0 == " " || $0 == "," }.compactMap { Double($0) }))
            case "stand":
                stand = []
                for (i, t) in try stellung(rest, l.brett).enumerated() {
                    guard let q = punkt(t.feld, auf: l.brett) else { throw f("Stellung passt nicht") }
                    stand.append(Stein(id: "\(l.id)-\(zeile)-\(i)", art: t.art, x: q.x, y: q.y, b: t.art == .scheibe && l.brett == .vier ? 12 : l.brett == .muehle ? 9.5 : 10.5, h: 0, farbe: t.farbe))
                }
            case "zug":
                let i = try stein(w.first ?? ""), q = try p(1)
                let geschlagen = stand.indices.first { $0 != i && abs(stand[$0].x - q.x) < 0.6 && abs(stand[$0].y - q.y) < 0.6 }
                (stand[i].x, stand[i].y) = (q.x, q.y)
                if w.count > 2, w[2] == "dame" { stand[i].art = stand[i].art == .dame ? .koenigin : .schach(5) }
                if let g = geschlagen, [.schach, .dame].contains(l.brett) { stand.remove(at: g) }
            case "setz":
                let q = try p(0)
                let art: Stein.Art, b: Double
                switch l.brett {
                case .schach:
                    guard let c = w.indices.contains(1) ? w[1].first : nil, let i = "PNBRQK".firstIndex(of: Character(c.uppercased())) else { throw f("Welche Figur?") }
                    let n = Int8("PNBRQK".distance(from: "PNBRQK".startIndex, to: i) + 1)
                    (art, b) = (.schach(c.isUppercase ? n : -n), 10.5)
                case .immo: (art, b) = (.haus(w.indices.contains(2) ? Int(w[2]) ?? 1 : 1), 5)
                case .siedler:
                    let a = w.indices.contains(2) ? w[2] : w[0].hasPrefix("k") ? "strasse" : w[0].hasPrefix("h") ? "nebel" : "siedlung"
                    (art, b) = (a == "stadt" ? .stadt : a == "strasse" ? .strasse : a == "nebel" ? .nebel : .siedlung, 7)
                default: (art, b) = (w.contains("koenigin") ? .koenigin : l.brett == .dame ? .dame : .scheibe, l.brett == .vier ? 12 : l.brett == .muehle ? 9.5 : 10.5)
                }
                var s = Stein(id: frisch(), art: art, x: q.x, y: q.y, b: b, h: b, farbe: l.brett == .schach ? "weiss" : try farbe(1, "blau"))
                if art == .strasse, let n = Int(w[0].dropFirst()) {
                    let k = Siedler.kanten[n], a = Siedler.ecken[k[0]], c = Siedler.ecken[k[1]]
                    s.dreh = atan2(c.y - a.y, c.x - a.x) * 180 / .pi
                }
                try neu(s)
            case "kasten", "kreis", "slime", "truppe", "wort":
                guard let id = w.first else { throw f("Kennung fehlt") }
                let q = try p(1)
                let art: Stein.Art = switch befehl { case "kasten": .kasten; case "kreis": .kreis; case "slime": .slime; case "truppe": .truppe; default: .wort }
                let m = mass(2, befehl == "kasten" ? (30, 14) : befehl == "truppe" ? (14, 7) : befehl == "wort" ? (5, 5) : (14, 14))
                var s = Stein(id: id, art: art, x: q.x, y: q.y, b: befehl == "wort" ? 2 * min(q.x, 100 - q.x) : m.0, h: m.1, farbe: try farbe(3, befehl == "wort" ? "schwarz" : "blau"), text: schild)
                if w.count > 4 { s.dreh = Double(w[4]) ?? 0 }
                try neu(s)
            case "karte":
                let q = try p(1)
                guard w.count > 2, let k = w[2] == "?" ? Stein.Art.rueckseite : Spielkarte(w[2]).map({ .spielkarte($0) }) else { throw f("Welche Karte?") }
                try neu(Stein(id: w[0], art: k, x: q.x, y: q.y, b: 13, h: 18, farbe: "weiss"))
            case "wuerfel":
                let q = try p(1)
                guard w.count > 2, let n = Int(w[2]), (1...6).contains(n) else { throw f("Welche Augenzahl?") }
                try neu(Stein(id: w[0], art: .wuerfel(n), x: q.x, y: q.y, b: 11, h: 11, farbe: w.count > 3 ? try farbe(3, "weiss") : "weiss"))
            case "geh":
                let i = try stein(w.first ?? ""), q = try p(1)
                (stand[i].x, stand[i].y) = (q.x, q.y)
                if w.count > 2 { stand[i].dreh = Double(w[2]) ?? 0 }
            case "gross": let i = try stein(w.first ?? ""), m = mass(1, (10, 10)); (stand[i].b, stand[i].h) = m
            case "farbe": let i = try stein(w.first ?? ""); stand[i].farbe = try farbe(1, "blau")
            case "text": let i = try stein(w.first ?? ""); stand[i].text = schild
            case "zeig":
                let i = try stein(w.first ?? "")
                guard w.count > 1 else { throw f("Was zeigen?") }
                if let k = Spielkarte(w[1]) { stand[i].art = .spielkarte(k) } else if let n = Int(w[1]) { stand[i].art = l.brett == .immo ? .haus(n) : .wuerfel(n) } else if w[1] == "stadt" { stand[i].art = .stadt }
            case "weg": for t in w { let i = try stein(t); stand.remove(at: i) }
            case "alles" where rest == "weg": stand = []
            case "mark", "pfeil", "tippe", "wahl": break
            default: throw f("„\(befehl)“ kenne ich nicht")
            }

            // Was zum aktuellen Satz gehört und danach wieder verschwindet
            if var s = l.schritte.last {
                // Im Zweig sammeln sich die Bilder in der Folge, der Schritt selbst bleibt, wie er ist.
                let vorher = s
                if zweig != nil { (s.marken, s.pfeile) = (s.folgen[zweig!]!.marken, s.folgen[zweig!]!.pfeile) } else { s.steine = stand }
                switch befehl {
                case "mark":
                    let c = w.last.flatMap { farben[$0] == nil ? nil : $0 }
                    for t in w where t != c {
                        if let q = punkt(t, auf: l.brett) { s.marken.append(.init(x: q.x, y: q.y, farbe: c ?? "gelb", feld: t)) } else {
                            let i = try stein(t)
                            s.marken.append(.init(x: stand[i].x, y: stand[i].y, farbe: c ?? "gelb", feld: t, b: stand[i].b, h: max(stand[i].h, 4)))
                        }
                    }
                case "pfeil":
                    func ort(_ t: String) throws -> (x: Double, y: Double) { if let q = punkt(t, auf: l.brett) { return q }; let i = try stein(t); return (stand[i].x, stand[i].y) }
                    /// Bei Kästen beginnt und endet der Pfeil am Rand, sonst verdeckt er die Schrift.
                    func rand(_ t: String, _ von: (x: Double, y: Double), _ nach: (x: Double, y: Double)) -> (x: Double, y: Double) {
                        guard punkt(t, auf: l.brett) == nil, let i = finde(t) else {
                            // Auf Brettern ein Stück vor der Feldmitte enden, damit die Figur sichtbar bleibt
                            let weit = hypot(nach.x - von.x, nach.y - von.y)
                            guard [.schach, .dame, .immo, .muehle].contains(l.brett), weit > 15 else { return von }
                            return (von.x + (nach.x - von.x) / weit * 4.4, von.y + (nach.y - von.y) / weit * 4.4)
                        }
                        let dx = nach.x - von.x, dy = nach.y - von.y
                        let k = min(abs(dx) < 0.01 ? 9 : (stand[i].b / 2 + 1.5) / abs(dx), abs(dy) < 0.01 ? 9 : (stand[i].h / 2 + 1.5) / abs(dy))
                        return k < 0.48 ? (von.x + dx * k, von.y + dy * k) : von
                    }
                    guard w.count > 1 else { throw f("Pfeil braucht Anfang und Ende") }
                    let m = try ort(w[0]), n = try ort(w[1]), a = rand(w[0], m, n), b = rand(w[1], n, m)
                    s.pfeile.append(.init(vonX: a.x, vonY: a.y, nachX: b.x, nachY: b.y, farbe: try farbe(2, "orange")))
                case "tippe":
                    let t = teile(Substring(rest))
                    guard t.count == 3 else { throw f("tippe Feld | Aufgabe | Hinweis") }
                    s.aufgabe = .tippe(ziele: try w.map { t in
                        guard let q = punkt(t, auf: l.brett) ?? finde(t).map({ (stand[$0].x, stand[$0].y) }) else { throw f("„\(t)“ ist kein Feld") }
                        return .init(x: q.0, y: q.1, farbe: "gruen", feld: t)
                    }, text: t[1], tipp: t[2])
                case "wahl":
                    let t = teile(Substring(rest))
                    guard t.count >= 3, !t.contains("") else { throw f("wahl Frage | richtig | falsch") }
                    s.aufgabe = .wahl(frage: t[0], antworten: Array(t.dropFirst()))
                default: break
                }
                if let n = zweig {
                    var v = vorher
                    v.folgen[n]!.bilder = [stand]
                    (v.folgen[n]!.marken, v.folgen[n]!.pfeile) = (s.marken, s.pfeile)
                    s = v
                }
                l.schritte[l.schritte.count - 1] = s
            }
            jetzt = l
        }
        if let j = jetzt { alle.append(j) }
        for l in alle {
            if l.schritte.count < 5, l.kasten != "raetsel" { throw Fehler(description: "\(l.id): nur \(l.schritte.count) Schritte") }
            if !l.schritte.contains(where: { $0.aufgabe != nil }) { throw Fehler(description: "\(l.id): nichts zum Mitmachen") }
            for s in l.schritte { for g in s.folgen.values where g.satz.count > 170 { throw Fehler(description: "\(l.id): Folge zu lang: \(g.satz.prefix(40))") } }
            for s in l.schritte where s.satz.count > 230 { throw Fehler(description: "\(l.id): Satz zu lang (\(s.satz.count)): \(s.satz.prefix(40))") }
            for s in l.schritte { for t in s.steine where t.x < 0 || t.x > 100 || t.y < -1 || t.y > l.brett.hoehe + 1 { throw Fehler(description: "\(l.id): \(t.id) liegt außerhalb") } }
        }
        return alle
    }

    private static func stellung(_ t: String, _ b: Brettart) throws -> [(feld: String, art: Stein.Art, farbe: String)] {
        var l: [(feld: String, art: Stein.Art, farbe: String)] = []
        let spalten = Array("abcdefgh")
        switch b {
        case .schach:
            for (y, z) in t.split(separator: "/", omittingEmptySubsequences: false).enumerated() {
                var x = 0
                for c in z {
                    if let n = c.wholeNumberValue { x += n; continue }
                    guard x < 8, y < 8, let i = "pnbrqk".firstIndex(of: Character(c.lowercased())) else { throw Fehler(description: "FEN falsch: \(t)") }
                    let n = Int8("pnbrqk".distance(from: "pnbrqk".startIndex, to: i) + 1)
                    l.append(("\(spalten[x])\(8 - y)", .schach(c.isUppercase ? n : -n), "weiss"))
                    x += 1
                }
                if x != 8 { throw Fehler(description: "FEN-Reihe \(y + 1) hat \(x) Felder: \(t)") }
            }
        default:
            // „blau a1 b2 rot c3 rot:koenigin d4“
            var f = "blau", art: Stein.Art = b == .dame ? .dame : .scheibe
            for w in t.split(separator: " ").map(String.init) {
                let k = w.split(separator: ":").map(String.init)
                if farben[k[0]] != nil { f = k[0]; art = k.count > 1 ? .koenigin : b == .dame ? .dame : .scheibe } else { l.append((w, art, f)) }
            }
        }
        return l
    }

    /// Trifft der Finger eines der gesuchten Felder?
    public func trifft(_ x: Double, _ y: Double, _ ziele: [Marke]) -> Bool {
        ziele.contains { brett == .vier ? abs($0.x - x) < 7.2 : hypot($0.x - x, $0.y - y) <= brett.greifweite }
    }
}

extension Immobilien {
    /// Lage eines Felds auf einer Fläche von 100 mal 100. Start ist oben links, es geht im Uhrzeigersinn.
    public static func rahmen(_ n: Int) -> (x: Double, y: Double, b: Double, h: Double) {
        let ecke = 13.6, breit = (100 - 2 * 13.6) / 9, i = n % 10, lang = ecke + Double(i - 1) * breit
        switch n / 10 {
        case 0: return i == 0 ? (0, 0, ecke, ecke) : (lang, 0, breit, ecke)
        case 1: return i == 0 ? (100 - ecke, 0, ecke, ecke) : (100 - ecke, lang, ecke, breit)
        case 2: return i == 0 ? (100 - ecke, 100 - ecke, ecke, ecke) : (100 - lang - breit, 100 - ecke, breit, ecke)
        default: return i == 0 ? (0, 100 - ecke, ecke, ecke) : (0, 100 - lang - breit, ecke, breit)
        }
    }
}

extension Siedler {
    static let massstab = 100 / (5 * 3.0.squareRoot() + 1.7)
    /// Fläche, auf der die Insel mit Meer und Häfen liegt
    public static let flaeche = (b: 100.0, h: 9.7 * massstab)
    /// Kantenlänge eines Sechsecks auf dieser Fläche
    public static var kante: Double { massstab }
    public static func platz(_ p: (x: Double, y: Double)) -> (x: Double, y: Double) { (50 + p.x * massstab, flaeche.h / 2 + p.y * massstab) }
}

extension Lehrstunde {
    /// Lektion zu einem Eintrag des alten Strategien-Katalogs. Links und Suche führen damit weiter ans Ziel.
    public static func ersatz(fuer eintrag: String) -> String {
        ["ablenkung-und-hinlenkung": "ablenkung", "bahnhoefe-ja-werke-nein": "bahnhoefe", "holz-und-lehm": "holz-lehm", "raeuber-und-ritter": "raeuber", "seefahrer": "catan-meer",
         "entdecker-und-piraten": "catan-meer", "staedte-und-ritter": "catan-staedte", "haendler-und-barbaren": "catan-staedte", "schere-stein-papier": "schere", "dame-mitte-halten": "dame-mitte",
         "dame-grundreihe-bewachen": "dame-grundreihe", "muehle-zwickmuehle": "zwickmuehle", "vier-gewinnt": "vier-mitte"][eintrag] ?? eintrag
    }
}

extension Lehrstunde {
    /// Der Schritt, der als kleines Bild am meisten zeigt
    public var vorschau: Schritt { schritte.max { $0.steine.count + 2 * $0.pfeile.count + $0.marken.count < $1.steine.count + 2 * $1.pfeile.count + $1.marken.count } ?? schritte[0] }
}
