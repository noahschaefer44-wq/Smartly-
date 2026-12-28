import SmartlyCore
import SwiftUI

/// Immobilienspiel gegen Slimely und seine Leute. Das Brett ist klein, deshalb steht alles Wichtige in der Mitte.
struct SchleimhausenAnsicht: View {
    @Environment(AppModell.self) private var modell
    @Environment(Stationspartie.self) private var station: Stationspartie?
    @Environment(\.accessibilityReduceMotion) private var ruhig
    @AppStorage("schleimhausenStufe") private var stufe = 2
    @AppStorage("schleimhausenGegner") private var gegner = 2
    @AppStorage("schleimhausenLaenge") private var laenge = 1
    @State private var spiel: Immobilien?
    /// Wo die Figuren gerade gezeigt werden. Sie laufen der Regel Feld für Feld hinterher.
    @State private var orte: [Int] = []
    @State private var laeuft = false
    @State private var lauf = 0
    @State private var schau: Int?
    @State private var blatt: Blatt?
    @State private var gemerkt: Immobilien?
    @State private var gezaehlt = false

    private enum Blatt: Identifiable { case besitz, handel; var id: Self { self } }
    private static let laengen: [Int?] = [15, 30, nil]

    var body: some View {
        Group {
            if let g = spiel { partie(g) } else {
                Spielstart(titel: "Schleimhausen", text: "Kauf Straßen, mach Farben voll, bau Häuser. Wer am Ende am meisten besitzt, gewinnt.", szene: "bauen", gegner: $gegner, hoechstens: 3,
                           laengen: ["15 Runden", "30 Runden", "Bis zum Schluss"], laenge: $laenge, stufe: $stufe, weiter: gemerkt == nil ? nil : { setze(gemerkt!) }) {
                    setze(Immobilien(namen: Array(Spielfarbe.namen.prefix(gegner + 1)), runden: Self.laengen[min(2, laenge)]))
                } mehr: { EmptyView() }
            }
        }
        .background(Farbe.grund)
        .navigationTitle("Schleimhausen").navigationBarTitleDisplayMode(.inline)
        .toolbar { if spiel != nil, station == nil { Button("Neu", systemImage: "arrow.counterclockwise") { lauf += 1; laeuft = false; gemerkt = spiel?.ende == nil ? spiel : nil; spiel = nil } } }
        .onAppear {
            if case let .schleimhausen(g)? = station?.spiel.start { if spiel == nil { setze(g) } else { setze(spiel!) }; return }
            gemerkt = Spielstand.lies(Immobilien.self, "schleimhausen")
            if UserDefaults.standard.bool(forKey: "spielprobe") { probe() }
            else if let g = spiel { setze(g) }
        }
        .onDisappear { lauf += 1; laeuft = false }
        .environment(\.akzent, Color(ink: 0x2E7D4F))
    }

    // MARK: Aufbau

    private func partie(_ g: Immobilien) -> some View {
        VStack(spacing: 12) {
            brett(g).padding(.horizontal, 8)
            leute(g).padding(.horizontal, 16)
            Spielsatz(satz: g.meldungen.last.map(Anrede.du) ?? "Du fängst an. Würfle.", wer: g.spieler.indices.first { g.meldungen.last?.hasPrefix(g.spieler[$0].name) ?? false } ?? 1).padding(.horizontal, 20)
            Spacer(minLength: 0)
            knoepfe(g).padding(.horizontal, 16).padding(.bottom, 8)
        }
        .sheet(item: $blatt) { b in
            Group { if b == .besitz { Besitzblatt(spiel: g, tu: { mache($0) }) } else { Handelsblatt(spiel: g, tu: { blatt = nil; mache($0) }) } }
                .presentationDetents([.large]).presentationDragIndicator(.visible)
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: g.wurf)
    }

    private func brett(_ g: Immobilien) -> some View {
        GeometryReader { r in
            let k = r.size.width / 100
            ZStack(alignment: .topLeading) {
                Brettgrund(art: .immo)
                ForEach(0..<40, id: \.self) { f in
                    if let b = g.besitz[f] {
                        let q = Immobilien.rahmen(f)
                        Hausbild(anzahl: b.haeuser, farbe: Spielfarbe.zahlen[b.wem]).frame(width: (b.haeuser == 0 ? 6.4 : 7) * k).opacity(b.beliehen ? 0.35 : 1)
                            .position(hauslage(f, q, k)).transition(.scale.combined(with: .opacity))
                    }
                }
                if let s = schau { let q = Immobilien.rahmen(s); RoundedRectangle(cornerRadius: k).stroke(Farbe.text, lineWidth: 0.9 * k).frame(width: q.b * k, height: q.h * k).position(x: (q.x + q.b / 2) * k, y: (q.y + q.h / 2) * k) }
                ForEach(g.spieler.indices, id: \.self) { p in
                    if !g.spieler[p].pleite, orte.indices.contains(p) {
                        Spielschleim(farbe: Spielfarbe.zahlen[p]).frame(width: 9.4 * k).shadow(color: .black.opacity(0.3), radius: 1.5, y: 1)
                            .position(figur(p, orte, k)).zIndex(p == g.dran ? 9 : 5)
                    }
                }
                mitte(g).frame(width: 69 * k, height: 69 * k).position(x: 50 * k, y: 50 * k)
            }
            .contentShape(.rect)
            .onTapGesture { p in
                let x = p.x / k, y = p.y / k
                let f = (0..<40).first { let q = Immobilien.rahmen($0); return x >= q.x && x < q.x + q.b && y >= q.y && y < q.y + q.h }
                withAnimation(.snappy) { schau = f == schau ? nil : f }
            }
        }
        .aspectRatio(1, contentMode: .fit).clipShape(.rect(cornerRadius: 12))
        .accessibilityElement(children: .contain)
    }

    private func hauslage(_ f: Int, _ q: (x: Double, y: Double, b: Double, h: Double), _ k: Double) -> CGPoint {
        // Zum Rand hin, damit die Farbe frei bleibt
        let d = 3.6
        switch f / 10 {
        case 0: return CGPoint(x: (q.x + q.b / 2) * k, y: (q.y + d) * k)
        case 1: return CGPoint(x: (q.x + q.b - d) * k, y: (q.y + q.h / 2) * k)
        case 2: return CGPoint(x: (q.x + q.b / 2) * k, y: (q.y + q.h - d) * k)
        default: return CGPoint(x: (q.x + d) * k, y: (q.y + q.h / 2) * k)
        }
    }

    private func figur(_ p: Int, _ orte: [Int], _ k: Double) -> CGPoint {
        let q = Immobilien.rahmen(orte[p]), mit = orte.indices.filter { orte[$0] == orte[p] }, i = Double(mit.firstIndex(of: p) ?? 0) - Double(mit.count - 1) / 2
        let quer = orte[p] / 10 % 2 == 0
        return CGPoint(x: (q.x + q.b / 2 + (quer ? i * 2.4 : i * 3.4)) * k, y: (q.y + q.h / 2 + (quer ? i * 3 : i * 2)) * k)
    }

    @ViewBuilder private func mitte(_ g: Immobilien) -> some View {
        if let f = schau ?? kaufFeld(g) { Feldkarte(spiel: g, feld: f) } else {
            VStack(spacing: 10) {
                if let e = g.ende {
                    Spielschleim(farbe: Spielfarbe.zahlen[e], stimmung: .happy).frame(width: 96)
                    Text(e == 0 ? "Du hast gewonnen" : "\(g.spieler[e].name) gewinnt").font(.saira(.title2, fett: true))
                    Text("mit \(g.vermoegen(e)) Talern Vermögen").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                } else {
                    if !g.wurf.isEmpty { HStack(spacing: 10) { ForEach(g.wurf.indices, id: \.self) { Wuerfelbild(augen: g.wurf[$0]).frame(width: 44) } }.id(g.meldungen.count > 0 ? g.wurf.description + "\(g.runde)\(g.dran)" : "").transition(.scale(scale: 0.5).combined(with: .opacity)) }
                    if let k = g.karte { Text(k).font(.saira(.subheadline)).multilineTextAlignment(.center).padding(12).background(Farbe.grund, in: .rect(cornerRadius: 12)) }
                    Text(g.runden.map { "Runde \(g.runde) von \($0)" } ?? "Runde \(g.runde)").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                    if g.runde < 3 { Text("Tippe auf ein Feld, dann siehst du Preis und Miete.").font(.saira(.footnote)).foregroundStyle(Farbe.leise).multilineTextAlignment(.center) }
                }
            }
            .animation(.snappy, value: g.wurf)
        }
    }

    private func kaufFeld(_ g: Immobilien) -> Int? {
        if laeuft && g.amZug == 0 { return nil }
        if case let .kaufen(f) = g.phase { return f }
        if case let .auktion(a) = g.phase { return a.feld }
        return nil
    }

    private func leute(_ g: Immobilien) -> some View {
        HStack(spacing: 8) {
            ForEach(g.spieler.indices, id: \.self) { p in
                let s = g.spieler[p]
                HStack(spacing: 4) {
                    Spielschleim(farbe: Spielfarbe.zahlen[p], stimmung: s.imGlas > 0 ? .sulky : .calm).frame(width: 27)
                    VStack(alignment: .leading, spacing: -1) {
                        Text(s.name).font(.saira(.footnote)).foregroundStyle(Farbe.leise).lineLimit(1).minimumScaleFactor(0.75)
                        Text(s.pleite ? "pleite" : "\(s.geld)").font(.saira(.subheadline, fett: true)).monospacedDigit().contentTransition(.numericText()).lineLimit(1).minimumScaleFactor(0.7)
                    }
                }
                .padding(.horizontal, 6).frame(maxWidth: .infinity, minHeight: 48)
                .background(Farbe.flaeche, in: .rect(cornerRadius: 12))
                .overlay { if g.dran == p, g.ende == nil { RoundedRectangle(cornerRadius: 12).strokeBorder(Spielfarbe.von(p), lineWidth: 2.5) } }
                .opacity(s.pleite ? 0.45 : 1).accessibilityElement(children: .combine)
            }
        }
        .animation(.snappy, value: g.spieler)
    }

    // MARK: Knöpfe

    @ViewBuilder private func knoepfe(_ g: Immobilien) -> some View {
        if g.ende != nil { Button("Neue Partie") { gemerkt = nil; spiel = nil }.buttonStyle(HauptKnopf()).opacity(station == nil ? 1 : 0).disabled(station != nil) }
        else if g.amZug != 0 || laeuft { Text(laeuft ? " " : "\(g.spieler[g.amZug].name) ist dran").foregroundStyle(Farbe.leise).frame(maxWidth: .infinity, minHeight: 56) }
        else {
            VStack(spacing: 10) {
                switch g.phase {
                case .wuerfeln:
                    reihe(g)
                    if g.spieler[0].imGlas > 0 {
                        HStack(spacing: 10) {
                            Spielknopf(titel: "50 zahlen", bild: "key.fill", aus: !g.darf(.kaution)) { mache(.kaution) }
                            Spielknopf(titel: "Karte nutzen", bild: "envelope.open.fill", aus: !g.darf(.freikarte)) { mache(.freikarte) }
                        }
                    }
                    Button(g.spieler[0].imGlas > 0 ? "Auf Pasch würfeln" : "Würfeln") { mache(.wuerfeln) }.buttonStyle(HauptKnopf())
                case let .kaufen(f):
                    HStack(spacing: 10) {
                        Button("Versteigern") { mache(.ablehnen) }.font(.saira(.body, fett: true)).frame(maxWidth: .infinity, minHeight: 56).background(Farbe.flaeche, in: .capsule)
                        Button("Kaufen, \(Immobilien.brett[f].preis)") { mache(.kaufen) }.buttonStyle(HauptKnopf()).disabled(!g.darf(.kaufen))
                    }
                case let .auktion(a):
                    Text(a.bieter.map { "Höchstes Gebot: \(a.gebot) von \($0 == 0 ? "dir" : g.spieler[$0].name)" } ?? "Noch kein Gebot").font(.saira(.subheadline, fett: true)).monospacedDigit()
                    HStack(spacing: 10) {
                        ForEach([10, 50, 100], id: \.self) { n in Spielknopf(titel: "Biete \(a.gebot + n)", bild: "plus", aus: !g.darf(.biete(a.gebot + n))) { mache(.biete(a.gebot + n)) } }
                        Spielknopf(titel: "Aussteigen", bild: "xmark") { mache(.passe) }
                    }
                case let .schulden(n, _):
                    Text("Du schuldest \(n) und hast \(g.spieler[0].geld).").font(.saira(.subheadline, fett: true)).monospacedDigit()
                    HStack(spacing: 10) {
                        Spielknopf(titel: "Geld auftreiben", bild: "house.and.flag") { blatt = .besitz }
                        Spielknopf(titel: "Aufgeben", bild: "flag", aus: g.darf(.zahle)) { mache(.aufgeben) }
                    }
                    Button("Zahlen") { mache(.zahle) }.buttonStyle(HauptKnopf()).disabled(!g.darf(.zahle))
                case let .handel(a, _):
                    Angebotstext(spiel: g, angebot: a)
                    HStack(spacing: 10) {
                        Button("Ablehnen") { mache(.antworte(false)) }.font(.saira(.body, fett: true)).frame(maxWidth: .infinity, minHeight: 56).background(Farbe.flaeche, in: .capsule)
                        Button("Annehmen") { mache(.antworte(true)) }.buttonStyle(HauptKnopf())
                    }
                case .fertig:
                    reihe(g)
                    Button("Zug beenden") { mache(.weiter) }.buttonStyle(HauptKnopf())
                case .ende: EmptyView()
                }
            }
        }
    }

    private func reihe(_ g: Immobilien) -> some View {
        HStack(spacing: 10) {
            Spielknopf(titel: g.felder(von: 0).contains { g.darf(.baue($0)) } ? "Bauen" : "Mein Besitz", bild: "house.fill", aus: g.felder(von: 0).isEmpty) { blatt = .besitz }
            Spielknopf(titel: "Tauschen", bild: "arrow.left.arrow.right", aus: !g.besitz.contains { $0 != nil && $0?.wem != 0 }) { blatt = .handel }
        }
    }

    // MARK: Ablauf

    private func setze(_ g: Immobilien) {
        lauf += 1
        laeuft = false
        spiel = g
        orte = g.spieler.map(\.ort)
        gezaehlt = false
        gemerkt = nil
        weiter()
    }

    private func mache(_ t: Immobilien.Tat) {
        guard !laeuft, let g = spiel, g.amZug == 0, g.darf(t) else { return }
        schau = nil
        let l = lauf
        Task { await zeige(t, l); weiter() }
    }

    /// Führt einen Schritt aus und lässt die Figur laufen.
    private func zeige(_ t: Immobilien.Tat, _ l: Int) async {
        guard var g = spiel else { return }
        laeuft = true
        let vorher = g
        g.tu(t)
        withAnimation(.snappy) { spiel = g }
        if station == nil { Spielstand.sichere(g.ende == nil ? g : nil, "schleimhausen") }
        for p in g.spieler.indices where orte.indices.contains(p) && orte[p] != g.spieler[p].ort && !g.spieler[p].pleite {
            let ziel = g.spieler[p].ort, weit = (ziel - orte[p] + 40) % 40
            if ruhig || g.spieler[p].imGlas > 0 && vorher.spieler[p].imGlas == 0 && weit != g.wurf.reduce(0, +) || weit > 34 {
                withAnimation(.spring(duration: 0.6)) { orte[p] = ziel }
                try? await Task.sleep(for: .milliseconds(500))
            } else {
                for _ in 0..<weit {
                    withAnimation(.easeOut(duration: 0.13)) { orte[p] = (orte[p] + 1) % 40 }
                    try? await Task.sleep(for: .milliseconds(weit > 14 ? 60 : 130))
                    guard l == lauf else { return }
                }
            }
        }
        guard l == lauf else { return }
        laeuft = false
        if let e = g.ende, let station { station.ende(e == 0); return }
        if g.ende == 0, !gezaehlt { gezaehlt = true; modell.stand.spielGewonnen() }
    }

    private func weiter() {
        let l = lauf
        Task {
            while l == lauf, let g = spiel, g.ende == nil, g.amZug != 0 {
                let n = station?.spiel.staerke ?? stufe
                async let t = Self.denke(g, n)
                try? await Task.sleep(for: .milliseconds(750))
                let tat = await t
                guard l == lauf, spiel == g else { return }
                await zeige(tat, l)
            }
        }
    }

    @concurrent nonisolated private static func denke(_ g: Immobilien, _ stufe: Int) async -> Immobilien.Tat { g.entscheidung(stufe: stufe) }

    /// Mitten im Spiel, für Bildschirmfotos
    private func probe() {
        var g = Immobilien(namen: Array(Spielfarbe.namen.prefix(4)), runden: 30, saat: 12), k = 0
        while k < 900, g.runde < 15 || g.amZug != 0 || g.phase != .wuerfeln { g.tu(g.entscheidung(stufe: 2, proben: 1)); k += 1 }
        spiel = g
        orte = g.spieler.map(\.ort)
        if let b = UserDefaults.standard.string(forKey: "blatt") { blatt = b == "handel" ? .handel : .besitz }
    }
}

/// Was ein Feld kostet und bringt
private struct Feldkarte: View {
    let spiel: Immobilien
    let feld: Int
    var body: some View {
        let f = Immobilien.brett[feld], b = spiel.besitz[feld]
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                if f.gruppe == nil { Image(systemName: Brettgrund.zeichen(feld)) }
                Text(f.name).font(.saira(.headline, fett: true)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .foregroundStyle(f.gruppe.map { Spielfarbe.schrift(auf: Spielfarbe.gruppen[$0]) } ?? Farbe.grund)
            .padding(.horizontal, 8).frame(maxWidth: .infinity, minHeight: 38).background(f.gruppe.map { Color(ink: Spielfarbe.gruppen[$0]) } ?? Farbe.text)
            VStack(spacing: 2) {
                switch f.art {
                case .strasse:
                    ForEach(0..<6, id: \.self) { n in zeile(["Leer", "1 Haus", "2 Häuser", "3 Häuser", "4 Häuser", "Hotel"][n], f.mieten[n], fett: b?.haeuser == n && b?.beliehen == false) }
                    Divider()
                    zeile("Ein Haus kostet", f.hauspreis, fett: false)
                case .bahn: ForEach(0..<4, id: \.self) { n in zeile(n == 0 ? "1 Rutsche" : "\(n + 1) Rutschen", [25, 50, 100, 200][n], fett: false) }
                case .werk: Text("Ein Werk: Würfelsumme mal 4. Beide: mal 10.").font(.saira(.footnote)).multilineTextAlignment(.center)
                default: Text(erklaert(f.art)).font(.saira(.footnote)).multilineTextAlignment(.center)
                }
                if f.kaeuflich { Text(b.map { "Gehört \($0.wem == 0 ? "dir" : spiel.spieler[$0.wem].name)" + ($0.beliehen ? ", beliehen" : "") } ?? "Kostet \(f.preis)").font(.saira(.footnote, fett: true)).padding(.top, 2) }
            }
            .padding(10)
        }
        .background(Farbe.grund, in: .rect(cornerRadius: 12)).clipShape(.rect(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Farbe.linie, lineWidth: 1) }
        .padding(4)
    }
    private func zeile(_ t: String, _ n: Int, fett: Bool) -> some View {
        HStack { Text(t); Spacer(); Text("\(n)").monospacedDigit() }.font(.saira(.footnote, fett: fett))
    }
    private func erklaert(_ a: Immobilien.Art) -> String {
        switch a {
        case .start: "Jedes Mal, wenn du hier vorbeikommst, gibt es 200."
        case .glas: "Wer nur vorbeikommt, ist zu Besuch. Wer hineingesteckt wird, braucht einen Pasch, 50 oder eine Karte."
        case .pause: "Hier passiert nichts. Genieß es."
        case .insGlas: "Direkt ins Einweckglas, ohne über Start zu gehen."
        case let .steuer(n): "Du zahlst \(n)."
        case .post, .ueberraschung: "Du ziehst eine Karte. Meistens geht es um Geld, manchmal um eine Reise."
        default: ""
        }
    }
}

private struct Angebotstext: View {
    let spiel: Immobilien, angebot: Immobilien.Angebot
    var body: some View {
        func text(_ f: [Int], _ g: Int) -> String { (f.map { Immobilien.brett[$0].name } + (g > 0 ? ["\(g) Taler"] : [])).joined(separator: " und ") }
        return VStack(alignment: .leading, spacing: 4) {
            Text("\(spiel.spieler[angebot.von].name) gibt dir \(text(angebot.gibt, angebot.gibtGeld)).")
            Text("Dafür will er \(text(angebot.will, angebot.willGeld)).").font(.saira(.body, fett: true))
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(12).background(Farbe.flaeche, in: .rect(cornerRadius: 14))
    }
}

/// Bauen, abreißen, beleihen
private struct Besitzblatt: View {
    let spiel: Immobilien
    let tu: (Immobilien.Tat) -> Void
    @Environment(\.dismiss) private var zu
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Dein Besitz").font(.saira(.title, fett: true))
                    Spacer()
                    Text("\(spiel.spieler[0].geld) Taler").font(.saira(.title3, fett: true)).monospacedDigit().contentTransition(.numericText())
                }
                Text("Noch \(spiel.haeuserUebrig) Häuser und \(spiel.hotelsUebrig) Hotels im Vorrat.").font(.saira(.footnote)).foregroundStyle(Farbe.leise).monospacedDigit()
                ForEach(spiel.felder(von: 0), id: \.self) { f in zeile(f) }
                Button("Fertig") { zu() }.buttonStyle(HauptKnopf()).padding(.top, 8)
            }
            .padding(24)
        }
        .background(Farbe.grund).foregroundStyle(Farbe.text).font(.saira(.body)).buttonStyle(RuhigerKnopf())
        .animation(.snappy, value: spiel)
    }

    private func zeile(_ f: Int) -> some View {
        let x = Immobilien.brett[f], b = spiel.besitz[f]
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 3).fill(x.gruppe.map { Color(ink: Spielfarbe.gruppen[$0]) } ?? Farbe.leise).frame(width: 8, height: 34)
                VStack(alignment: .leading, spacing: 0) {
                    Text(x.name).font(.saira(.body, fett: true))
                    Text(b?.beliehen == true ? "beliehen, bringt nichts" : x.art == .werk ? "bringt Würfelsumme mal \(spiel.miete(f, augen: 1))" : "bringt \(spiel.miete(f, augen: 7))").font(.saira(.footnote)).foregroundStyle(Farbe.leise).monospacedDigit()
                }
                Spacer()
                if let h = b?.haeuser, h > 0 { Hausbild(anzahl: h, farbe: Spielfarbe.zahlen[0]).frame(width: 30) }
            }
            HStack(spacing: 8) {
                if x.gruppe != nil {
                    klein("Bauen, \(x.hauspreis)", .baue(f))
                    if (b?.haeuser ?? 0) > 0 { klein("Abreißen, +\(x.hauspreis / 2)", .reisseAb(f)) }
                }
                if b?.beliehen == true { klein("Auslösen, \(Immobilien.ausloesen(f))", .loeseAus(f)) } else if (b?.haeuser ?? 0) == 0 { klein("Beleihen, +\(x.pfand)", .beleihe(f)) }
            }
        }
        .padding(12).background(Farbe.flaeche, in: .rect(cornerRadius: 14))
    }

    private func klein(_ t: String, _ tat: Immobilien.Tat) -> some View {
        Button { tu(tat) } label: { Text(t).font(.saira(.footnote, fett: true)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.8).padding(.horizontal, 12).frame(minHeight: 44).background(Farbe.grund, in: .capsule) }.disabled(!spiel.darf(tat))
    }
}

/// Einen Tausch zusammenstellen
private struct Handelsblatt: View {
    let spiel: Immobilien
    let tu: (Immobilien.Tat) -> Void
    @State private var mit = 1
    @State private var gibt: Set<Int> = []
    @State private var will: Set<Int> = []
    @State private var geld = 0.0

    var body: some View {
        let andere = spiel.spieler.indices.filter { $0 != 0 && !spiel.spieler[$0].pleite }, p = andere.contains(mit) ? mit : andere.first ?? 1
        let a = Immobilien.Angebot(von: 0, an: p, gibt: gibt.sorted(), gibtGeld: max(0, Int(geld)), will: will.sorted(), willGeld: max(0, -Int(geld)))
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Tauschen").font(.saira(.title, fett: true))
                HStack(spacing: 10) {
                    ForEach(andere, id: \.self) { q in
                        Button { mit = q; will = []; geld = 0 } label: {
                            VStack(spacing: 2) { Spielschleim(farbe: Spielfarbe.zahlen[q]).frame(width: 54); Text(spiel.spieler[q].name).font(.saira(.footnote, fett: true)) }
                                .padding(8).frame(maxWidth: .infinity).background(Farbe.flaeche, in: .rect(cornerRadius: 14)).overlay { if q == p { RoundedRectangle(cornerRadius: 14).strokeBorder(Farbe.text, lineWidth: 2) } }
                        }
                        .accessibilityAddTraits(q == p ? .isSelected : [])
                    }
                }
                liste("Du gibst", 0, $gibt)
                liste("Du bekommst", p, $will)
                VStack(alignment: .leading, spacing: 4) {
                    Text(geld == 0 ? "Kein Geld dazu" : geld > 0 ? "Du legst \(Int(geld)) drauf" : "\(spiel.spieler[p].name) legt \(Int(-geld)) drauf").font(.saira(.body, fett: true)).monospacedDigit()
                    let links = -Double(spiel.spieler[p].geld / 10 * 10), rechts = Double(spiel.spieler[0].geld / 10 * 10)
                    if rechts > links { Slider(value: $geld, in: links...rechts, step: 10).tint(Spielfarbe.von(p)).accessibilityLabel("Geld dazu") }
                }
                Text(spiel.lohnt(a, fuer: p, stufe: 2) && spiel.darf(.handel(a)) ? "Das könnte klappen." : "Überleg dir, was \(spiel.spieler[p].name) davon hat.").foregroundStyle(Farbe.leise)
                Button("Anbieten") { tu(.handel(a)) }.buttonStyle(HauptKnopf()).disabled(!spiel.darf(.handel(a)))
            }
            .padding(24)
        }
        .background(Farbe.grund).foregroundStyle(Farbe.text).font(.saira(.body)).buttonStyle(RuhigerKnopf())
    }

    private func liste(_ t: String, _ p: Int, _ wahl: Binding<Set<Int>>) -> some View {
        let l = spiel.felder(von: p).filter { spiel.handelbar($0, von: p) }
        return VStack(alignment: .leading, spacing: 8) {
            Text(t).font(.saira(.title3, fett: true))
            if l.isEmpty { Text("Nichts zum Tauschen da").foregroundStyle(Farbe.leise) }
            LazyVGrid(columns: [.init(.adaptive(minimum: 148), spacing: 8)], spacing: 8) {
                ForEach(l, id: \.self) { f in
                    let an = wahl.wrappedValue.contains(f), g = Immobilien.brett[f].gruppe
                    Button { if an { wahl.wrappedValue.remove(f) } else { wahl.wrappedValue.insert(f) } } label: {
                        HStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 3).fill(g.map { Color(ink: Spielfarbe.gruppen[$0]) } ?? Farbe.leise).frame(width: 8, height: 26)
                            Text(Immobilien.brett[f].name).font(.saira(.footnote, fett: true)).lineLimit(1).minimumScaleFactor(0.7)
                            Spacer(minLength: 0)
                            if an { Image(systemName: "checkmark").font(.footnote.bold()) }
                        }
                        .padding(.horizontal, 10).frame(minHeight: 44).background(Farbe.flaeche, in: .rect(cornerRadius: 12)).overlay { if an { RoundedRectangle(cornerRadius: 12).strokeBorder(Farbe.text, lineWidth: 2) } }
                    }
                    .accessibilityAddTraits(an ? .isSelected : [])
                }
            }
        }
    }
}
