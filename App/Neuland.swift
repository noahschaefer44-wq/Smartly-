import SmartlyCore
import SwiftUI

/// Siedlerspiel gegen Slimely und seine Leute
struct NeulandAnsicht: View {
    @Environment(AppModell.self) private var modell
    @Environment(Stationspartie.self) private var station: Stationspartie?
    @AppStorage("neulandStufe") private var stufe = 2
    @AppStorage("neulandGegner") private var gegner = 2
    @AppStorage("neulandLaenge") private var laenge = 1
    @State private var spiel: Siedler?
    @State private var gemerkt: Siedler?
    @State private var bau = Bau.nichts
    @State private var blatt: Blatt?
    @State private var lauf = 0
    @State private var denkt = false
    @State private var abwurf = [0, 0, 0, 0, 0]

    private enum Bau: Equatable { case nichts, strasse, siedlung, stadt }
    private enum Blatt: Identifiable { case tausch, karten; var id: Self { self } }

    var body: some View {
        Group {
            if let g = spiel { partie(g) } else {
                Spielstart(titel: "Neuland", text: "Siedle auf der Insel, ernte bei jedem Wurf und tausche, was dir fehlt. Wer zuerst genug Punkte hat, gewinnt.", szene: "schiff", gegner: $gegner, hoechstens: 3,
                           laengen: ["6 Punkte", "8 Punkte", "10 Punkte"], laenge: $laenge, stufe: $stufe, weiter: gemerkt == nil ? nil : { setze(gemerkt!) }) {
                    setze(Siedler(namen: Array(Spielfarbe.namen.prefix(gegner + 1)), ziel: [6, 8, 10][min(2, laenge)]))
                } mehr: { EmptyView() }
            }
        }
        .background(Farbe.grund)
        .navigationTitle("Neuland").navigationBarTitleDisplayMode(.inline)
        .toolbar { if spiel != nil, station == nil { Button("Neu", systemImage: "arrow.counterclockwise") { lauf += 1; denkt = false; gemerkt = spiel?.ende == nil ? spiel : nil; spiel = nil } } }
        .onAppear {
            if case let .neuland(g)? = station?.spiel.start { if spiel == nil { setze(g) } else { setze(spiel!) }; return }
            gemerkt = Spielstand.lies(Siedler.self, "neuland")
            if UserDefaults.standard.bool(forKey: "spielprobe") { probe() } else if let g = spiel { setze(g) }
        }
        .onDisappear { lauf += 1; denkt = false }
        .environment(\.akzent, Color(ink: 0xB4532A))
    }

    private func partie(_ g: Siedler) -> some View {
        VStack(spacing: 10) {
            insel(g)
            leute(g).padding(.horizontal, 16)
            Spielsatz(satz: satz(g), wer: sprecher(g)).padding(.horizontal, 20)
            Spacer(minLength: 0)
            vorrat(g).padding(.horizontal, 16)
            knoepfe(g).padding(.horizontal, 16).padding(.bottom, 8)
        }
        .sheet(item: $blatt) { b in
            Group { if b == .tausch { Tauschblatt(spiel: g, tu: { t in blatt = nil; mache(t) }) } else { Kartenblatt(spiel: g, tu: { t in blatt = nil; mache(t) }) } }
                .presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: g.wurf)
    }

    private func satz(_ g: Siedler) -> String {
        guard g.ende == nil else { return g.ende == 0 ? "Du hast gewonnen. Die Insel gehört dir." : "\(g.spieler[g.ende!].name) gewinnt. Gleich noch mal?" }
        if g.amZug == 0 {
            switch g.phase {
            case .setzen: return "Such dir eine Kreuzung mit guten Zahlen und verschiedenen Rohstoffen."
            case .setzeStrasse: return "Und eine Straße daran."
            case .raeuber: return "Schick den Nebel auf ein Feld, das jemand anderem gehört."
            case .stehlen: return "Wem nimmst du eine Karte weg?"
            case .abwerfen: return "Du hast zu viele Karten. Wirf \(g.spieler[0].anzahl / 2) ab."
            default: break
            }
            if bau != .nichts { return "Tippe auf einen hellen Punkt auf der Insel." }
        }
        return g.meldungen.last.map(Anrede.du) ?? "Es geht los."
    }

    /// Wer in der letzten Meldung vorkommt, sagt sie auch.
    private func sprecher(_ g: Siedler) -> Int { g.amZug == 0 ? g.spieler.indices.first { g.meldungen.last?.hasPrefix(g.spieler[$0].name) ?? false && bau == .nichts && g.phase == .bauen } ?? 1 : g.amZug }

    // MARK: Insel

    private func insel(_ g: Siedler) -> some View {
        let hell = helleFelder(g)
        return GeometryReader { r in
            let k = r.size.width / 100
            ZStack(alignment: .topLeading) {
                Inselgrund(land: g.land, haefen: g.haefen, hell: g.wurf.isEmpty || g.phase == .wuerfeln ? [] : Set(g.land.indices.filter { g.land[$0].zahl == g.wurf.reduce(0, +) && g.nebel != $0 }))
                ForEach(0..<72, id: \.self) { n in
                    if let p = g.strassen[n] { strasse(n, k).fill(Color(ink: Spielfarbe.zahlen[p])).overlay { strasse(n, k).stroke(.white, lineWidth: 0.35 * k) }.transition(.opacity) }
                }
                ForEach(0..<54, id: \.self) { e in
                    if let b = g.bauten[e] {
                        let q = Siedler.platz(Siedler.ecken[e])
                        Siedlungsbild(farbe: Spielfarbe.zahlen[b.wem], stadt: b.stadt).frame(width: (b.stadt ? 8.6 : 6) * k, height: (b.stadt ? 7.2 : 6) * k).position(x: q.x * k, y: q.y * k).transition(.scale.combined(with: .opacity))
                    }
                }
                let n = Siedler.platz(Siedler.hexe[g.nebel])
                Image(systemName: "cloud.fog.fill").font(.system(size: 7.4 * k)).foregroundStyle(Color(ink: 0x2E3138)).shadow(color: .white, radius: 1.5).position(x: n.x * k, y: (n.y - 5.4) * k)
                ForEach(hell, id: \.nr) { h in
                    Circle().fill(.white).overlay { Circle().stroke(Farbe.orange, lineWidth: 0.9 * k) }.frame(width: 5.4 * k, height: 5.4 * k).position(x: h.x * k, y: h.y * k).transition(.scale)
                }
                if !g.wurf.isEmpty { HStack(spacing: 4) { ForEach(g.wurf.indices, id: \.self) { Wuerfelbild(augen: g.wurf[$0]).frame(width: 30) } }.padding(10) }
            }
            .contentShape(.rect)
            .onTapGesture { p in
                guard let h = hell.min(by: { hypot($0.x * k - p.x, $0.y * k - p.y) < hypot($1.x * k - p.x, $1.y * k - p.y) }), hypot(h.x * k - p.x, h.y * k - p.y) < 34 else { return }
                bau = .nichts
                mache(h.tat)
            }
            .accessibilityElement(children: .ignore).accessibilityLabel("Insel")
            .accessibilityActions { ForEach(hell.prefix(20), id: \.nr) { h in Button(h.name) { bau = .nichts; mache(h.tat) } } }
        }
        .aspectRatio(100 / Siedler.flaeche.h, contentMode: .fit)
        .animation(.snappy, value: bau)
    }

    private struct Punkt { let nr: Int, x: Double, y: Double, tat: Siedler.Tat, name: String }

    private func helleFelder(_ g: Siedler) -> [Punkt] {
        guard g.amZug == 0, !denkt else { return [] }
        func ecke(_ e: Int) -> (x: Double, y: Double) { Siedler.platz(Siedler.ecken[e]) }
        func orte(_ e: Int) -> String { Siedler.eckhexe[e].map { h in g.land[h].rohstoff.map { "\($0.name) \(g.land[h].zahl)" } ?? "Wüste" }.joined(separator: ", ") }
        var l: [Punkt] = []
        func ecken(_ t: (Int) -> Siedler.Tat) { for e in 0..<54 where g.darf(t(e)) { let q = ecke(e); l.append(Punkt(nr: e, x: q.x, y: q.y, tat: t(e), name: orte(e))) } }
        func kanten() {
            for n in 0..<72 where g.darf(.strasse(n)) {
                let a = ecke(Siedler.kanten[n][0]), b = ecke(Siedler.kanten[n][1])
                l.append(Punkt(nr: 100 + n, x: (a.x + b.x) / 2, y: (a.y + b.y) / 2, tat: .strasse(n), name: "Straße Richtung " + orte(Siedler.kanten[n][1])))
            }
        }
        switch g.phase {
        case .setzen: ecken { .siedlung($0) }
        case .setzeStrasse: kanten()
        case .raeuber:
            for h in 0..<19 where h != g.nebel { let q = Siedler.platz(Siedler.hexe[h]); l.append(Punkt(nr: 200 + h, x: q.x, y: q.y - 5, tat: .raeuber(h), name: g.land[h].rohstoff.map { "\($0.name) \(g.land[h].zahl)" } ?? "Wüste")) }
        case .bauen:
            if g.freieWege > 0 { kanten() } else {
                switch bau { case .strasse: kanten(); case .siedlung: ecken { .siedlung($0) }; case .stadt: ecken { .stadt($0) }; case .nichts: break }
            }
        default: break
        }
        return l
    }

    private func strasse(_ n: Int, _ k: Double) -> Path {
        let a = Siedler.platz(Siedler.ecken[Siedler.kanten[n][0]]), b = Siedler.platz(Siedler.ecken[Siedler.kanten[n][1]])
        let p = CGPoint(x: (a.x + (b.x - a.x) * 0.2) * k, y: (a.y + (b.y - a.y) * 0.2) * k), q = CGPoint(x: (a.x + (b.x - a.x) * 0.8) * k, y: (a.y + (b.y - a.y) * 0.8) * k)
        return Path { w in w.move(to: p); w.addLine(to: q) }.strokedPath(.init(lineWidth: 2.4 * k, lineCap: .round))
    }

    private func leute(_ g: Siedler) -> some View {
        HStack(spacing: 8) {
            ForEach(g.spieler.indices, id: \.self) { p in
                let s = g.spieler[p]
                HStack(spacing: 6) {
                    Spielschleim(farbe: Spielfarbe.zahlen[p]).frame(width: 30)
                    VStack(alignment: .leading, spacing: -1) {
                        Text("\(g.punkte(p, offen: p != 0 && g.ende == nil))/\(g.ziel)").font(.saira(.body, fett: true))
                        HStack(spacing: 3) {
                            Image(systemName: "rectangle.portrait.on.rectangle.portrait")
                            Text("\(s.anzahl)")
                            if g.laengste == p { Image(systemName: "road.lanes").accessibilityLabel("längste Straße") }
                            if g.groessteWache == p { Image(systemName: "shield.fill").accessibilityLabel("größte Wache") }
                        }
                        .font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                    }
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.75)
                }
                .padding(.horizontal, 6).frame(maxWidth: .infinity, minHeight: 46).background(Farbe.flaeche, in: .rect(cornerRadius: 12))
                .overlay { if g.dran == p, g.ende == nil { RoundedRectangle(cornerRadius: 12).strokeBorder(Spielfarbe.von(p), lineWidth: 2.5) } }
                .accessibilityElement(children: .combine).accessibilityLabel("\(s.name): \(g.punkte(p, offen: p != 0)) Punkte, \(s.anzahl) Karten")
            }
        }
    }

    // MARK: Vorrat und Knöpfe

    private func vorrat(_ g: Siedler) -> some View {
        var wirft = false
        if case .abwerfen = g.phase, g.amZug == 0 { wirft = true }
        return HStack(spacing: 8) {
            ForEach(0..<5, id: \.self) { r in
                let n = g.spieler[0].karten[r] - (wirft ? abwurf[r] : 0)
                // Nur beim Abwerfen ein Knopf, sonst wären die Karten blass wie gesperrte Knöpfe.
                if wirft {
                    Button { if n > 0, abwurf.reduce(0, +) < g.spieler[0].anzahl / 2 { abwurf[r] += 1 } } label: { Rohstoffkarte(rohstoff: r, zahl: n) }
                        .accessibilityLabel("\(Siedler.Rohstoff.allCases[r].name) abwerfen, noch \(n)")
                } else { Rohstoffkarte(rohstoff: r, zahl: n).accessibilityElement(children: .ignore).accessibilityLabel("\(Siedler.Rohstoff.allCases[r].name): \(n)") }
            }
        }
    }

    @ViewBuilder private func knoepfe(_ g: Siedler) -> some View {
        if g.ende != nil { Button("Neue Partie") { gemerkt = nil; spiel = nil }.buttonStyle(HauptKnopf()).opacity(station == nil ? 1 : 0).disabled(station != nil) }
        else if g.amZug != 0 || denkt { Text("\(g.spieler[g.amZug].name) ist dran").foregroundStyle(Farbe.leise).frame(maxWidth: .infinity, minHeight: 56) }
        else {
            switch g.phase {
            case .wuerfeln:
                HStack(spacing: 10) {
                    if g.darf(.spiele(.waechter, [])) { Spielknopf(titel: "Wächter", bild: "shield.fill") { mache(.spiele(.waechter, [])) }.frame(width: 96) }
                    Button("Würfeln") { mache(.wuerfeln) }.buttonStyle(HauptKnopf())
                }
            case .abwerfen:
                HStack(spacing: 10) {
                    Button("Zurück") { abwurf = [0, 0, 0, 0, 0] }.font(.saira(.body, fett: true)).frame(maxWidth: .infinity, minHeight: 56).background(Farbe.flaeche, in: .capsule)
                    Button("\(abwurf.reduce(0, +)) abwerfen") { let l = abwurf; abwurf = [0, 0, 0, 0, 0]; mache(.wirfAb(l)) }.buttonStyle(HauptKnopf()).disabled(!g.darf(.wirfAb(abwurf)))
                }
            case let .stehlen(l, _):
                HStack(spacing: 10) { ForEach(l, id: \.self) { p in Spielknopf(titel: g.spieler[p].name, bild: "hand.raised.fill") { mache(.stiehl(p)) } } }
            case let .handel(a, _):
                VStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(g.spieler[a.von].name) gibt dir").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                        Buendel(karten: a.gibt)
                        Text("und möchte").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                        Buendel(karten: a.will)
                    }
                    .padding(12).frame(maxWidth: .infinity, alignment: .leading).background(Farbe.flaeche, in: .rect(cornerRadius: 14))
                    HStack(spacing: 10) {
                        Button("Ablehnen") { mache(.antworte(false)) }.font(.saira(.body, fett: true)).frame(maxWidth: .infinity, minHeight: 56).background(Farbe.flaeche, in: .capsule)
                        Button("Annehmen") { mache(.antworte(true)) }.buttonStyle(HauptKnopf()).disabled(!g.darf(.antworte(true)))
                    }
                }
            case .bauen:
                VStack(spacing: 10) {
                    HStack(spacing: 8) {
                        bauknopf(g, .strasse, "Straße", "road.lanes", (0..<72).contains { g.darf(.strasse($0)) })
                        bauknopf(g, .siedlung, "Siedlung", "house.fill", (0..<54).contains { g.darf(.siedlung($0)) })
                        bauknopf(g, .stadt, "Stadt", "building.2.fill", (0..<54).contains { g.darf(.stadt($0)) })
                        Spielknopf(titel: "Karten", bild: "rectangle.on.rectangle.angled") { blatt = .karten }
                        Spielknopf(titel: "Tauschen", bild: "arrow.left.arrow.right", aus: g.spieler[0].anzahl == 0) { blatt = .tausch }
                    }
                    Button("Zug beenden") { bau = .nichts; mache(.weiter) }.buttonStyle(HauptKnopf())
                }
            default: Color.clear.frame(height: 56)
            }
        }
    }

    private func bauknopf(_ g: Siedler, _ b: Bau, _ t: String, _ bild: String, _ geht: Bool) -> some View {
        Spielknopf(titel: t, bild: bild, aus: !geht, an: bau == b) { bau = bau == b ? .nichts : b }
    }

    // MARK: Ablauf

    private func setze(_ g: Siedler) { lauf += 1; denkt = false; spiel = g; gemerkt = nil; bau = .nichts; weiter() }

    private func mache(_ t: Siedler.Tat) {
        guard !denkt, var g = spiel, g.amZug == 0, g.tu(t) else { return }
        uebernimm(g)
        weiter()
    }

    private func uebernimm(_ g: Siedler) {
        let vorher = spiel?.ende
        withAnimation(.snappy) { spiel = g }
        if station == nil { Spielstand.sichere(g.ende == nil ? g : nil, "neuland") }
        if let e = g.ende, let station { station.ende(e == 0); return }
        if vorher == nil, g.ende == 0 { modell.stand.spielGewonnen() }
    }

    private func weiter() {
        let l = lauf
        guard spiel?.amZug != 0 else { return }
        denkt = true
        Task {
            while l == lauf, let g = spiel, g.ende == nil, g.amZug != 0 {
                let n = station?.spiel.staerke ?? stufe
                async let t = Self.denke(g, n)
                try? await Task.sleep(for: .milliseconds(700))
                let tat = await t
                guard l == lauf, spiel == g else { return }
                var h = g
                guard h.tu(tat) else { break }
                uebernimm(h)
            }
            if l == lauf { denkt = false }
        }
    }

    @concurrent nonisolated private static func denke(_ g: Siedler, _ stufe: Int) async -> Siedler.Tat { g.entscheidung(stufe: stufe) }

    private func probe() {
        var g = Siedler(namen: Array(Spielfarbe.namen.prefix(4)), ziel: 10, saat: 4), k = 0
        while k < 900, g.runde < 9 || g.amZug != 0 || g.phase != .bauen { g.tu(g.entscheidung(stufe: 2)); k += 1 }
        spiel = g
        if let b = UserDefaults.standard.string(forKey: "blatt") { blatt = b == "karten" ? .karten : .tausch }
    }
}

private struct Rohstoffkarte: View {
    let rohstoff: Int, zahl: Int
    var body: some View {
        let c = Spielfarbe.rohstoffe[rohstoff]
        VStack(spacing: 1) {
            Image(systemName: Spielfarbe.rohbilder[rohstoff]).font(.system(size: 16)).frame(height: 20).padding(.top, 3)
            Text("\(zahl)").font(.saira(.body, fett: true)).monospacedDigit().contentTransition(.numericText())
        }
        .foregroundStyle(Spielfarbe.schrift(auf: c)).frame(maxWidth: .infinity, minHeight: 54).background(Color(ink: c), in: .rect(cornerRadius: 10)).opacity(zahl == 0 ? 0.5 : 1)
    }
}

private struct Buendel: View {
    let karten: [Int]
    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<5, id: \.self) { r in
                if karten[r] > 0 {
                    let c = Spielfarbe.rohstoffe[r]
                    HStack(spacing: 5) { Image(systemName: Spielfarbe.rohbilder[r]); Text("\(karten[r]) \(Siedler.Rohstoff.allCases[r].name)") }
                        .font(.saira(.subheadline, fett: true)).foregroundStyle(Spielfarbe.schrift(auf: c)).padding(.horizontal, 10).frame(minHeight: 34).background(Color(ink: c), in: .capsule)
                }
            }
        }
    }
}

/// Mit der Bank oder mit den anderen tauschen
private struct Tauschblatt: View {
    let spiel: Siedler
    let tu: (Siedler.Tat) -> Void
    @State private var gibt = [0, 0, 0, 0, 0]
    @State private var will = [0, 0, 0, 0, 0]

    var body: some View {
        let a = Siedler.Angebot(von: 0, gibt: gibt, will: will)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Tauschen").font(.saira(.title, fett: true))
                Text("Du gibst").font(.saira(.title3, fett: true))
                waehler($gibt) { spiel.spieler[0].karten[$0] }
                Text("Du bekommst").font(.saira(.title3, fett: true))
                waehler($will) { _ in 4 }
                Button("Den anderen anbieten") { tu(.handel(a)) }.buttonStyle(HauptKnopf()).disabled(!spiel.darf(.handel(a)))
                if let b = bank { Button("Mit der Bank tauschen") { tu(b) }.font(.saira(.body, fett: true)).frame(maxWidth: .infinity, minHeight: 56).background(Farbe.flaeche, in: .capsule) }
                Text("Bei der Bank kostet dich eine Karte: " + Siedler.Rohstoff.allCases.map { "\($0.name) \(spiel.tauschkurs(0, $0.rawValue))" }.joined(separator: ", ") + ".").font(.saira(.footnote)).foregroundStyle(Farbe.leise).monospacedDigit()
            }
            .padding(24)
        }
        .background(Farbe.grund).foregroundStyle(Farbe.text).font(.saira(.body)).buttonStyle(RuhigerKnopf())
    }

    private var bank: Siedler.Tat? {
        guard let g = (0..<5).first(where: { gibt[$0] > 0 }), let w = (0..<5).first(where: { will[$0] > 0 }), gibt.count(where: { $0 > 0 }) == 1, will.reduce(0, +) == 1, gibt[g] == spiel.tauschkurs(0, g) else { return nil }
        let t = Siedler.Tat.bank(gibt: g, will: w)
        return spiel.darf(t) ? t : nil
    }

    private func waehler(_ z: Binding<[Int]>, _ grenze: @escaping (Int) -> Int) -> some View {
        HStack(spacing: 8) {
            ForEach(0..<5, id: \.self) { r in
                VStack(spacing: 4) {
                    Button { if z.wrappedValue[r] < grenze(r) { z.wrappedValue[r] += 1 } } label: { Rohstoffkarte(rohstoff: r, zahl: z.wrappedValue[r]) }.accessibilityLabel("\(Siedler.Rohstoff.allCases[r].name) mehr, jetzt \(z.wrappedValue[r])")
                    Button { z.wrappedValue[r] = max(0, z.wrappedValue[r] - 1) } label: { Image(systemName: "minus").frame(maxWidth: .infinity, minHeight: 44) }.disabled(z.wrappedValue[r] == 0).accessibilityLabel("\(Siedler.Rohstoff.allCases[r].name) weniger")
                }
            }
        }
    }
}

/// Entwicklungskarten kaufen und ausspielen
private struct Kartenblatt: View {
    let spiel: Siedler
    let tu: (Siedler.Tat) -> Void
    @State private var wahl: [Int] = []
    @State private var offen: Siedler.Karte?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Entwicklungskarten").font(.saira(.title, fett: true))
                Button("Kaufen: 1 Wolle, 1 Korn, 1 Erz") { tu(.kaufeKarte) }.buttonStyle(HauptKnopf()).disabled(!spiel.darf(.kaufeKarte))
                Text("Noch \(spiel.kartenUebrig) im Stapel. Eine gekaufte Karte darfst du erst im nächsten Zug ausspielen.").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                ForEach(Siedler.Karte.allCases.filter { spiel.spieler[0].hand[$0.rawValue] > 0 }, id: \.self) { k in
                    VStack(alignment: .leading, spacing: 8) {
                        Text("\(k.name)" + (spiel.spieler[0].hand[k.rawValue] > 1 ? ", \(spiel.spieler[0].hand[k.rawValue]) Stück" : "")).font(.saira(.body, fett: true))
                        Text(k.text).foregroundStyle(Farbe.leise)
                        if k != .punkt {
                            if offen == k {
                                HStack(spacing: 8) {
                                    ForEach(0..<5, id: \.self) { r in
                                        Button { waehle(r, k) } label: { Rohstoffkarte(rohstoff: r, zahl: wahl.count { $0 == r }).opacity(1) }.accessibilityLabel(Siedler.Rohstoff.allCases[r].name)
                                    }
                                }
                            } else {
                                Button("Ausspielen") { if k == .erfindung || k == .monopol { offen = k; wahl = [] } else { tu(.spiele(k, [])) } }
                                    .font(.saira(.subheadline, fett: true)).padding(.horizontal, 16).frame(minHeight: 44).background(Farbe.grund, in: .capsule).disabled(!geht(k))
                            }
                        }
                    }
                    .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Farbe.flaeche, in: .rect(cornerRadius: 14))
                }
            }
            .padding(24)
        }
        .background(Farbe.grund).foregroundStyle(Farbe.text).font(.saira(.body)).buttonStyle(RuhigerKnopf())
    }

    private func geht(_ k: Siedler.Karte) -> Bool {
        switch k { case .erfindung: (0..<5).contains { spiel.darf(.spiele(k, [$0, $0])) }; case .monopol: spiel.darf(.spiele(k, [0])); default: spiel.darf(.spiele(k, [])) }
    }
    private func waehle(_ r: Int, _ k: Siedler.Karte) {
        wahl.append(r)
        if wahl.count == (k == .monopol ? 1 : 2) { if spiel.darf(.spiele(k, wahl)) { tu(.spiele(k, wahl)) } else { wahl = [] } }
    }
}
