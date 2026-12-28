import SmartlyCore
import SwiftUI

/// Texas Hold’em um Spielchips. Es gibt nichts zu kaufen und nichts zu gewinnen.
struct PokerAnsicht: View {
    @Environment(AppModell.self) private var modell
    @Environment(Stationspartie.self) private var station: Stationspartie?
    @AppStorage("pokerStufe") private var stufe = 2
    @AppStorage("pokerGegner") private var gegner = 3
    @AppStorage("pokerLaenge") private var laenge = 1
    @AppStorage("pokerHilfe") private var hilfe = true
    @State private var spiel: Poker?
    @State private var gemerkt: Poker?
    @State private var lauf = 0
    @State private var denkt = false
    @State private var auf = 0.0
    @State private var erhoeht = false
    @State private var lage: (chance: Double, noetig: Double)?

    private static let laengen: [Int?] = [10, 25, nil]

    var body: some View {
        Group {
            if let g = spiel { tisch(g) } else {
                Spielstart(titel: "Poker", text: "Texas Hold’em mit 1000 Spielchips für jeden. Echtes Geld gibt es hier nicht.", szene: "spiele", gegner: $gegner, hoechstens: 4,
                           laengen: ["10 Hände", "25 Hände", "Bis zum Schluss"], laenge: $laenge, stufe: $stufe, weiter: gemerkt == nil ? nil : { setze(gemerkt!) }) {
                    setze(Poker(namen: Array(Spielfarbe.namen.prefix(gegner + 1)), haende: Self.laengen[min(2, laenge)]))
                } mehr: { Toggle("Chancen anzeigen", isOn: $hilfe).tint(Farbe.slimely) }
            }
        }
        .background(Farbe.grund)
        .navigationTitle("Poker").navigationBarTitleDisplayMode(.inline)
        .toolbar { if spiel != nil, station == nil { Button("Neu", systemImage: "arrow.counterclockwise") { lauf += 1; denkt = false; gemerkt = spiel?.ende == nil ? spiel : nil; spiel = nil } } }
        .onAppear {
            if case let .poker(g)? = station?.spiel.start { if spiel == nil { setze(g) } else { setze(spiel!) }; return }
            gemerkt = Spielstand.lies(Poker.self, "poker")
            if UserDefaults.standard.bool(forKey: "spielprobe") { probe() } else if let g = spiel { setze(g) }
        }
        .onDisappear { lauf += 1; denkt = false }
        .environment(\.akzent, Color(ink: 0x7B1E3A))
    }

    private func tisch(_ g: Poker) -> some View {
        let gewinner = gewinner(g)
        return VStack(spacing: 14) {
            HStack(alignment: .top, spacing: 8) { ForEach(1..<g.spieler.count, id: \.self) { p in platz(g, p, gewinner) } }.padding(.horizontal, 12)
            VStack(spacing: 12) {
                Text(g.topf > 0 ? "Topf \(g.topf)" : " ").font(.saira(.title3, fett: true)).monospacedDigit().contentTransition(.numericText())
                HStack(spacing: 6) {
                    ForEach(0..<5, id: \.self) { i in
                        if i < g.tisch.count { Kartenbild(karte: g.tisch[i]).transition(.asymmetric(insertion: .offset(y: -60).combined(with: .opacity), removal: .opacity)) } else {
                            RoundedRectangle(cornerRadius: 8).strokeBorder(.white.opacity(0.35), lineWidth: 1).aspectRatio(0.71, contentMode: .fit)
                        }
                    }
                }
                .frame(maxWidth: 330)
                Text("Hand \(g.hand)" + (g.haende.map { " von \($0)" } ?? "") + ", Blinds \(g.blind / 2) und \(g.blind)").font(.saira(.footnote)).monospacedDigit().opacity(0.85)
            }
            .foregroundStyle(.white).padding(.vertical, 16).padding(.horizontal, 14).frame(maxWidth: .infinity)
            .background(Color(ink: 0x256B47), in: .rect(cornerRadius: 40)).overlay { RoundedRectangle(cornerRadius: 40).strokeBorder(Color(ink: 0x5A3A22), lineWidth: 6) }
            .padding(.horizontal, 12)
            Spielsatz(satz: satz(g), wer: g.phase == .bieten ? g.dran : gewinner.first ?? 1).padding(.horizontal, 20)
            Spacer(minLength: 0)
            ich(g, gewinner).padding(.horizontal, 20)
            knoepfe(g).padding(.horizontal, 16).padding(.bottom, 8)
        }
        .padding(.top, 8)
        .task(id: g.tisch.count * 100 + g.hand * 1000 + g.dran) {
            lage = nil
            if hilfe, g.phase == .bieten, g.dran == 0 { lage = await Self.schaetze(g) }
        }
    }

    private func gewinner(_ g: Poker) -> [Int] { if case let .aufgedeckt(l, _) = g.phase { l.map(\.wer) } else { [] } }
    private func zeigt(_ g: Poker, _ p: Int) -> Bool { if case let .aufgedeckt(_, offen) = g.phase { offen && g.imSpiel(p) } else { false } }

    private func platz(_ g: Poker, _ p: Int, _ gewinner: [Int]) -> some View {
        let s = g.spieler[p]
        return VStack(spacing: 4) {
            Spielschleim(farbe: Spielfarbe.zahlen[p], stimmung: gewinner.contains(p) ? .happy : s.raus ? .sulky : .calm).frame(width: 58)
            HStack(spacing: 4) {
                if s.karten.isEmpty || s.raus { Color.clear } else { Kartenbild(karte: zeigt(g, p) ? s.karten[0] : nil); Kartenbild(karte: zeigt(g, p) ? s.karten[1] : nil) }
            }
            .frame(width: 62, height: 42)
            HStack(spacing: 4) { Text(s.name).lineLimit(1); if g.geber == p { Image(systemName: "d.circle.fill").accessibilityLabel("Geber") } }.font(.saira(.footnote)).foregroundStyle(Farbe.leise)
            Text("\(s.chips)").font(.saira(.subheadline, fett: true)).monospacedDigit().contentTransition(.numericText())
            Text(s.karten.isEmpty ? "raus" : s.zuletzt.isEmpty ? " " : s.zuletzt).font(.saira(.footnote)).foregroundStyle(Farbe.leise).lineLimit(1).minimumScaleFactor(0.7)
        }
        .padding(.vertical, 6).frame(maxWidth: .infinity).background(Farbe.flaeche, in: .rect(cornerRadius: 14))
        .overlay { if g.phase == .bieten, g.dran == p || gewinner.contains(p) { RoundedRectangle(cornerRadius: 14).strokeBorder(Spielfarbe.von(p), lineWidth: 2.5) } }
        .opacity(s.raus || s.karten.isEmpty ? 0.5 : 1).accessibilityElement(children: .combine)
    }

    private func ich(_ g: Poker, _ gewinner: [Int]) -> some View {
        let s = g.spieler[0]
        return HStack(spacing: 14) {
            HStack(spacing: 6) { ForEach(s.karten, id: \.self) { Kartenbild(karte: $0) } }.frame(width: 118, height: 80).opacity(s.raus ? 0.4 : 1)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) { Text("\(s.chips) Chips").font(.saira(.title3, fett: true)).monospacedDigit().contentTransition(.numericText()); if g.geber == 0 { Image(systemName: "d.circle.fill").foregroundStyle(Farbe.leise).accessibilityLabel("Du bist Geber") } }
                if !s.karten.isEmpty { Text(g.tisch.isEmpty ? (s.karten[0].wert == s.karten[1].wert ? "Ein Paar auf der Hand" : "Du siehst nur deine zwei") : Pokerblatt.name(s.karten + g.tisch)).font(.saira(.subheadline)) }
                if hilfe, let l = lage {
                    Text("Gewinnt etwa \(Int((l.chance * 100).rounded())) von 100" + (l.noetig > 0 ? ", nötig sind \(Int((l.noetig * 100).rounded()))" : "")).font(.saira(.footnote)).foregroundStyle(Farbe.leise).monospacedDigit()
                }
            }
            Spacer(minLength: 0)
        }
        .animation(.snappy, value: s.chips)
    }

    private func satz(_ g: Poker) -> String {
        switch g.phase {
        case let .ende(w): return w == 0 ? "Du hast die meisten Chips. Gut gespielt." : "\(g.spieler[w].name) hat die meisten Chips. Noch mal?"
        case let .aufgedeckt(l, offen):
            let t = l.map { x in (x.wer == 0 ? "Du bekommst \(x.chips)" : "\(g.spieler[x.wer].name) bekommt \(x.chips)") + (x.blatt.isEmpty ? "" : ", \(x.blatt)") }.joined(separator: ". ")
            return offen ? t + "." : t + ", alle anderen sind raus."
        case .bieten:
            if g.dran == 0 { return g.zuZahlen == 0 ? "Du kannst schieben oder setzen." : "\(g.zuZahlen) zum Mitgehen. Im Topf liegen \(g.topf)." }
            return "\(g.spieler[g.dran].name) überlegt."
        }
    }

    @ViewBuilder private func knoepfe(_ g: Poker) -> some View {
        switch g.phase {
        case .ende: Button("Neue Partie") { gemerkt = nil; spiel = nil }.buttonStyle(HauptKnopf()).opacity(station == nil ? 1 : 0).disabled(station != nil)
        case .aufgedeckt: Button(g.spieler[0].chips == 0 ? "Bis zum Ende zuschauen" : "Nächste Hand") { mache(.weiter) }.buttonStyle(HauptKnopf())
        case .bieten:
            if g.dran != 0 || denkt { Color.clear.frame(height: 56) } else if erhoeht, let s = g.spanne {
                VStack(spacing: 10) {
                    HStack {
                        Text(Int(auf) >= s.upperBound ? "All-in, \(s.upperBound)" : "Auf \(Int(auf))").font(.saira(.title3, fett: true)).monospacedDigit().contentTransition(.numericText())
                        Spacer()
                        Button("Halber Topf") { auf = grenze(s, g.hoechster + g.topf / 2) }.font(.saira(.subheadline, fett: true)).frame(minHeight: 44)
                        Button("Topf") { auf = grenze(s, g.hoechster + g.topf) }.font(.saira(.subheadline, fett: true)).padding(.leading, 10).frame(minHeight: 44)
                    }
                    if s.lowerBound < s.upperBound { Slider(value: $auf, in: Double(s.lowerBound)...Double(s.upperBound), step: 5).tint(Farbe.text).accessibilityLabel("Einsatz") }
                    HStack(spacing: 10) {
                        Button("Zurück") { erhoeht = false }.font(.saira(.body, fett: true)).frame(maxWidth: .infinity, minHeight: 56).background(Farbe.flaeche, in: .capsule)
                        Button("Setzen") { mache(.erhoehe(min(s.upperBound, max(s.lowerBound, Int(auf))))) }.buttonStyle(HauptKnopf())
                    }
                }
            } else {
                HStack(spacing: 10) {
                    if g.zuZahlen > 0 { Button("Passen") { mache(.passen) }.font(.saira(.body, fett: true)).frame(maxWidth: .infinity, minHeight: 56).background(Farbe.flaeche, in: .capsule) }
                    if let s = g.spanne { Button(g.hoechster == 0 ? "Setzen" : "Erhöhen") { auf = Double(s.lowerBound); erhoeht = true }.font(.saira(.body, fett: true)).frame(maxWidth: .infinity, minHeight: 56).background(Farbe.flaeche, in: .capsule) }
                    Button(g.zuZahlen == 0 ? "Schieben" : "Mit \(g.zuZahlen)") { mache(.mitgehen) }.buttonStyle(HauptKnopf())
                }
            }
        }
    }
    private func grenze(_ s: ClosedRange<Int>, _ n: Int) -> Double { Double(min(s.upperBound, max(s.lowerBound, n / 5 * 5))) }

    // MARK: Ablauf

    private func setze(_ g: Poker) { lauf += 1; denkt = false; spiel = g; gemerkt = nil; erhoeht = false; weiter() }

    private func mache(_ t: Poker.Tat) {
        guard !denkt, var g = spiel else { return }
        if g.phase == .bieten, g.dran != 0 { return }
        guard g.tu(t) else { return }
        erhoeht = false
        uebernimm(g)
        weiter()
    }

    private func uebernimm(_ g: Poker) {
        withAnimation(.spring(duration: 0.4, bounce: 0.15)) { spiel = g }
        if station == nil { Spielstand.sichere(g.ende == nil ? g : nil, "poker") }
        if let e = g.ende, let station { station.ende(e == 0); return }
        if g.ende == 0 { modell.stand.spielGewonnen() }
    }

    private func weiter() {
        let l = lauf
        guard let g = spiel, g.phase == .bieten, g.dran != 0 else { return }
        denkt = true
        Task {
            while l == lauf, let g = spiel, g.phase == .bieten, g.dran != 0 {
                let n = station?.spiel.staerke ?? stufe
                async let t = Self.denke(g, n)
                try? await Task.sleep(for: .milliseconds(g.spieler[0].raus ? 350 : 800))
                let tat = await t
                guard l == lauf, spiel == g else { return }
                var h = g
                guard h.tu(tat) else { break }
                uebernimm(h)
            }
            if l == lauf { denkt = false }
        }
    }

    @concurrent nonisolated private static func denke(_ g: Poker, _ stufe: Int) async -> Poker.Tat { g.entscheidung(stufe: stufe) }
    @concurrent nonisolated private static func schaetze(_ g: Poker) async -> (chance: Double, noetig: Double) { g.lage(von: 0, proben: 1500) }

    private func probe() {
        for n in 1..<400 as Range<UInt64> {
            var g = Poker(namen: Array(Spielfarbe.namen.prefix(5)), haende: 25, saat: n), k = 0
            while k < 60, g.hand < 4, !(g.hand == 3 && g.tisch.count == 4 && g.dran == 0 && g.phase == .bieten && g.zuZahlen > 0) { g.tu(g.phase == .bieten && g.dran == 0 ? .mitgehen : g.entscheidung(stufe: 2)); k += 1 }
            if g.hand == 3, g.tisch.count == 4, g.dran == 0, g.phase == .bieten { spiel = g; return }
        }
    }
}
