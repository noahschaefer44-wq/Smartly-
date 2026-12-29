import SmartlyCore
import SwiftUI

/// Alle Lektionen, einmal gelesen. Eine kaputte Datei nimmt nur sich selbst mit.
enum Lehrbuch {
    static let alle: [Lehrstunde] = {
        guard let o = Bundle.main.url(forResource: "Content", withExtension: nil)?.appending(path: "lektionen"),
              let d = try? FileManager.default.contentsOfDirectory(at: o, includingPropertiesForKeys: nil) else { return [] }
        return d.filter { $0.pathExtension == "txt" }.sorted { $0.path < $1.path }.flatMap { (try? Lehrstunde.lies(String(contentsOf: $0, encoding: .utf8))) ?? [] }
    }()
    static func im(_ kasten: String) -> [Lehrstunde] { alle.filter { $0.kasten == kasten } }
    static func lektion(_ id: String) -> Lehrstunde? { id.hasPrefix("tag-") ? raetsel.first { $0.id == id } : alle.first { $0.id == id } }

    /// Für jeden Tag des Jahres eine Stellung mit genau einer Lösung, erzeugt mit tools/raetsel
    static let raetsel: [Lehrstunde] = (Bundle.main.url(forResource: "Content", withExtension: nil)?.appending(path: "raetsel/raetsel.txt"))
        .flatMap { try? Lehrstunde.lies(String(contentsOf: $0, encoding: .utf8)) } ?? []
    static func heute(_ d: Date = .now) -> Lehrstunde? {
        let tag = Calendar.current.dateComponents([.day], from: Date(timeIntervalSinceReferenceDate: 0), to: d).day ?? 0
        return raetsel.isEmpty ? nil : raetsel[abs(tag) % raetsel.count]
    }
    static func raetselkennung(_ d: Date = .now) -> String { { let c = Calendar.current.dateComponents([.year, .month, .day], from: d); return "raetsel:\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)" }() }
    /// So viele Tage hintereinander gelöst. Heute zählt mit, sobald es geschafft ist.
    static func raetselserie(_ fertig: Set<String>) -> Int {
        var d = Date.now, n = 0
        if !fertig.contains(raetselkennung(d)) { d = d.addingTimeInterval(-86_400) }
        while fertig.contains(raetselkennung(d)) { n += 1; d = d.addingTimeInterval(-86_400) }
        return n
    }
    static func farbe(_ l: Lehrstunde) -> UInt32 {
        let k = l.kasten == "raetsel" ? l.unten : l.kasten
        return Spielkasten.alle.first { $0.id == k }?.farbe ?? 0x3A4252
    }
}

/// Slimely erklärt am Brett, und du machst fast alles selbst: den Zug, der gleich kommt, und den Fehler samt Folgen.
/// Karten aus dem Playbook laufen genauso, sehen aber anders aus: oben die Geschichte in der Farbe des Decks, am Ende die gewonnene Karte.
struct LehrAnsicht: View {
    let id: String
    @Environment(\.inhalte) private var inhalte
    @Environment(\.dismiss) private var zurueck
    @Environment(\.accessibilityReduceMotion) private var ruhig
    @Environment(AppModell.self) private var modell
    @AppStorage("lektionVorlesen") private var vorlesen = false
    @State private var nr = 0
    @State private var geloest = false
    @State private var falsch = 0
    @State private var daneben: CGPoint?
    @State private var ordnung: [Int] = []
    @State private var probiert: Set<Int> = []
    @State private var folge: Lehrstunde.Folge?
    @State private var bild = 0
    @State private var aufgeloest = false

    var body: some View {
        if let l = Lehrbuch.lektion(id) {
            let s = l.schritte[min(nr, l.schritte.count - 1)], deck = Playbook.app.deck(karte: l.id), farbe = Color(ink: deck?.farbe ?? Lehrbuch.farbe(l))
            Group {
                if aufgeloest, let deck { Fallende(lektion: l, deck: deck) { modell.stand.lektionFertig(l.id); zurueck() } }
                else if deck != nil { fall(l, s, farbe) } else { stunde(l, s, farbe) }
            }
            .background(Farbe.grund)
            .safeAreaInset(edge: .bottom) { if !aufgeloest, zeigtKnoepfe(s) { knoepfe(l, s) } }
            .navigationTitle(aufgeloest ? "" : l.titel).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button { vorlesen.toggle(); vorlesen ? lies(s, l) : Hoerer.gemeinsam.stopp() } label: { Image(systemName: vorlesen ? "speaker.wave.2.fill" : "speaker.slash") }
                    .accessibilityLabel(vorlesen ? "Slimely liest vor" : "Vorlesen einschalten")
            }
            .environment(\.akzent, farbe)
            .sensoryFeedback(.success, trigger: geloest) { _, n in n }
            .sensoryFeedback(.warning, trigger: falsch) { a, b in b > a }
            .sensoryFeedback(.impact(weight: .light), trigger: nr)
            .onAppear {
                if l.kasten != "raetsel", deck == nil { modell.stand.besucht("l:" + l.id, l.titel) }
                if let n = UserDefaults.standard.string(forKey: "lehrschritt").flatMap(Int.init) { nr = min(n, l.schritte.count - 1) }
                if let n = UserDefaults.standard.string(forKey: "folge").flatMap(Int.init), let f = l.schritte[nr].folgen[n] { zeige(f) }
                if UserDefaults.standard.bool(forKey: "fallende") { aufgeloest = true }
                if vorlesen { lies(l.schritte[nr], l) }
            }
            .onDisappear { if vorlesen { Hoerer.gemeinsam.stopp() } }
        } else { ContentUnavailableView("Diese Lektion gibt es nicht", systemImage: "book") }
    }

    private func fortschritt(_ l: Lehrstunde, _ farbe: Color) -> some View {
        ProgressView(value: Double(nr + 1), total: Double(l.schritte.count)).tint(farbe).accessibilityLabel("Schritt \(nr + 1) von \(l.schritte.count)")
    }

    private func brett(_ l: Lehrstunde, _ s: Lehrstunde.Schritt) -> some View {
        var gezeigt = s
        if let f = folge {
            gezeigt.steine = f.bilder[min(bild, f.bilder.count - 1)]
            (gezeigt.marken, gezeigt.pfeile) = (f.marken, f.pfeile)
        }
        return Lehrbild(lektion: l, schritt: gezeigt, ziele: geloest ? ziele(s) : [], daneben: daneben, griff: folge == nil ? l.griff(nr) : nil, zug: { gehe(nr + 1, l) }) { tippe($0, l, s) }
            .animation(ruhig ? nil : .spring(duration: 0.75, bounce: 0.18), value: nr)
            .animation(ruhig ? nil : .spring(duration: 0.6, bounce: 0.15), value: bild)
            .animation(ruhig ? nil : .spring(duration: 0.6, bounce: 0.15), value: folge)
    }

    /// Lektion zu einem Spiel: Das Brett steht oben, Slimely redet darunter.
    private func stunde(_ l: Lehrstunde, _ s: Lehrstunde.Schritt, _ farbe: Color) -> some View {
        VStack(spacing: 0) {
            fortschritt(l, farbe).padding(.horizontal, 24).padding(.top, 8)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    brett(l, s).padding(.top, 16)
                    HStack(alignment: .top, spacing: 10) {
                        Spielschleim(farbe: SlimeTint.blue.color, stimmung: folge != nil ? .sulky : geloest ? .happy : .calm).frame(width: 60)
                        Text(folge?.satz ?? s.satz).font(.saira(.title3, fett: true)).frame(maxWidth: .infinity, alignment: .leading)
                            .id("\(nr)\(folge?.satz ?? "")").transition(.opacity).fixedSize(horizontal: false, vertical: true)
                    }
                    if folge == nil { aufgabe(s, l) }
                }
                .padding(.horizontal, 20).padding(.bottom, 20)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    /// Fall aus dem Leben: zuerst die Lage, dann das Bild, dann deine Entscheidung.
    private func fall(_ l: Lehrstunde, _ s: Lehrstunde.Schritt, _ farbe: Color) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 5) { ForEach(l.schritte.indices, id: \.self) { i in Capsule().fill(.white.opacity(i <= nr ? 1 : 0.35)).frame(height: 4) } }
                        .accessibilityElement(children: .ignore).accessibilityLabel("Schritt \(nr + 1) von \(l.schritte.count)")
                    if folge != nil { Label("Das passiert dann", systemImage: "arrow.turn.down.right").font(.saira(.subheadline, fett: true)) }
                    Text(folge?.satz ?? s.satz).font(.saira(.title2, fett: true)).fixedSize(horizontal: false, vertical: true)
                        .id("\(nr)\(folge?.satz ?? "")").transition(.opacity)
                }
                .foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24).padding(.top, 8).padding(.bottom, 44)
                .background(farbe.padding(.top, -600))
                brett(l, s).padding(.horizontal, 20).padding(.top, -28)
                if folge == nil { aufgabe(s, l).padding(.horizontal, 20).padding(.top, 18) }
            }
            .padding(.bottom, 20)
        }
        .toolbarBackground(farbe, for: .navigationBar).toolbarBackground(.visible, for: .navigationBar).toolbarColorScheme(.dark, for: .navigationBar)
    }

    private func ziele(_ s: Lehrstunde.Schritt) -> [Lehrstunde.Marke] { if case let .tippe(z, _, _) = s.aufgabe { z } else { [] } }

    @ViewBuilder private func aufgabe(_ s: Lehrstunde.Schritt, _ l: Lehrstunde) -> some View {
        switch s.aufgabe {
        case let .tippe(_, text, tipp):
            VStack(alignment: .leading, spacing: 6) {
                Label(geloest ? "Stimmt" : text, systemImage: geloest ? "checkmark" : "hand.tap").font(.saira(.body, fett: true)).foregroundStyle(geloest ? Farbe.richtig : Farbe.text)
                if falsch > 0, !geloest { Text(tipp).foregroundStyle(Farbe.leise).transition(.opacity) }
            }
            .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Farbe.flaeche, in: .rect(cornerRadius: 14))
        case let .wahl(frage, antworten):
            Antworten(frage: frage, antworten: antworten, ordnung: ordnung, falsch: probiert, geloest: geloest) { waehle($0, s) }
                .onAppear { mische(antworten.count) }.onChange(of: nr) { mische(antworten.count) }
        case nil: EmptyView()
        }
    }

    /// Solange eine Frage offen ist, gehört der Platz unten den Antworten.
    private func zeigtKnoepfe(_ s: Lehrstunde.Schritt) -> Bool { if folge != nil { return true }; if case .wahl = s.aufgabe { return geloest || falsch > 1 }; return true }

    private func mische(_ n: Int) { ordnung = Array(0..<n).shuffled() }

    private func knoepfe(_ l: Lehrstunde, _ s: Lehrstunde.Schritt) -> some View {
        let letzter = nr + 1 >= l.schritte.count
        return HStack(spacing: 12) {
            Button { gehe(nr - 1, l) } label: { Image(systemName: "chevron.left").font(.system(size: 18, weight: .semibold)).frame(width: 56, height: 56).background(Farbe.flaeche, in: .circle) }
                .disabled(nr == 0).opacity(nr == 0 ? 0.35 : 1).accessibilityLabel("Einen Schritt zurück")
            if folge != nil {
                Button("Noch mal anders") { withAnimation(.snappy) { folge = nil; bild = 0; daneben = nil } }.buttonStyle(HauptKnopf())
            } else if letzter {
                Button("Fertig") { fertig(l) }.buttonStyle(HauptKnopf())
            } else if let g = l.griff(nr) {
                Button { gehe(nr + 1, l) } label: {
                    Label(g.text, systemImage: g.von == nil ? "hand.tap.fill" : "hand.draw.fill").font(.saira(.body, fett: true)).lineLimit(1).minimumScaleFactor(0.75)
                        .padding(.horizontal, 14).frame(maxWidth: .infinity, minHeight: 56).background(Farbe.flaeche, in: .capsule)
                }
                .accessibilityHint("Macht den Zug für dich")
            } else if s.aufgabe != nil, !geloest, falsch < 2 {
                Text("Du bist dran").font(.saira(.body, fett: true)).foregroundStyle(Farbe.leise).frame(maxWidth: .infinity, minHeight: 56).background(Farbe.flaeche, in: .capsule)
            } else {
                Button(s.aufgabe != nil && !geloest ? "Zeig es mir" : "Weiter") {
                    if s.aufgabe != nil, !geloest { withAnimation { geloest = true } } else { gehe(nr + 1, l) }
                }
                .buttonStyle(HauptKnopf())
            }
        }
        .padding(.horizontal, 20).padding(.vertical, 8).background(Farbe.grund)
    }

    private func fertig(_ l: Lehrstunde) {
        if Playbook.app.deck(karte: l.id) != nil { withAnimation(.smooth(duration: 0.4)) { aufgeloest = true }; return }
        modell.stand.lektionFertig(l.kasten == "raetsel" ? Lehrbuch.raetselkennung() : l.id)
        zurueck()
    }

    private func gehe(_ n: Int, _ l: Lehrstunde) {
        guard l.schritte.indices.contains(n) else { return }
        withAnimation(.easeOut(duration: 0.25)) { nr = n; geloest = false; falsch = 0; probiert = []; daneben = nil; folge = nil; bild = 0 }
        if vorlesen { lies(l.schritte[n], l) }
    }

    private func lies(_ s: Lehrstunde.Schritt, _ l: Lehrstunde) {
        var t = [s.satz]
        switch s.aufgabe { case let .tippe(_, f, _): t.append(f); case let .wahl(f, _): t.append(f); case nil: break }
        Hoerer.gemeinsam.spiele(l.titel, t, aussprache: inhalte.aussprache, leiste: false)
    }

    /// Lässt den Fehler wirklich geschehen: erst dein Zug, dann die Antwort darauf.
    private func zeige(_ f: Lehrstunde.Folge) {
        withAnimation(.snappy) { folge = f; bild = 0 }
        if f.bilder.count > 1 {
            Task {
                try? await Task.sleep(for: .milliseconds(850))
                if folge == f { bild = 1 }
            }
        }
        if vorlesen { Hoerer.gemeinsam.spiele("", [f.satz], aussprache: inhalte.aussprache, leiste: false) }
    }

    private func waehle(_ i: Int, _ s: Lehrstunde.Schritt) {
        guard !geloest, folge == nil else { return }
        if i == 0 { withAnimation(.snappy) { geschafft() }; return }
        withAnimation(.snappy) { probiert.insert(i); falsch += 1 }
        if let f = s.folgen[i] { zeige(f) }
    }

    private func tippe(_ p: CGPoint, _ l: Lehrstunde, _ s: Lehrstunde.Schritt) {
        guard !geloest, folge == nil, case let .tippe(z, _, _) = s.aufgabe else { return }
        if l.trifft(p.x, p.y, z) { withAnimation(.snappy) { daneben = nil; geschafft() }; return }
        withAnimation(.snappy) { daneben = p; falsch += 1 }
        if let f = l.folge(nr, x: p.x, y: p.y) { zeige(f) }
    }

    private func geschafft() {
        geloest = true
        if falsch == 0 { modell.stand.verdient(3) }
    }
}

/// Antworten zum Antippen. Was schon falsch war, bleibt durchgestrichen stehen.
struct Antworten: View {
    let frage: String, antworten: [String], ordnung: [Int]
    var falsch: Set<Int> = []
    var geloest = false
    let waehle: (Int) -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(frage).font(.saira(.body, fett: true)).fixedSize(horizontal: false, vertical: true)
            ForEach(ordnung.count == antworten.count ? ordnung : Array(antworten.indices), id: \.self) { i in
                Button { waehle(i) } label: {
                    HStack {
                        Text(antworten[i]).multilineTextAlignment(.leading).strikethrough(falsch.contains(i)).foregroundStyle(falsch.contains(i) ? Farbe.leise : Farbe.text)
                        Spacer(minLength: 8)
                        if geloest, i == 0 { Image(systemName: "checkmark").foregroundStyle(Farbe.richtig).accessibilityLabel("richtig") }
                        if falsch.contains(i) { Image(systemName: "xmark").foregroundStyle(Farbe.falsch).accessibilityLabel("falsch") }
                    }
                    .padding(.horizontal, 14).padding(.vertical, 10).frame(minHeight: 50).background(Farbe.flaeche, in: .rect(cornerRadius: 14))
                }
                .disabled(geloest || falsch.contains(i))
            }
        }
    }
}

/// Durchgespielt: Die Karte kommt mit Farbe und ihrem ersten Stern ins Deck.
private struct Fallende: View {
    let lektion: Lehrstunde, deck: Playbook.Deck
    let weiter: () -> Void
    @Environment(AppModell.self) private var modell
    @Environment(\.accessibilityReduceMotion) private var ruhig
    @State private var da = false
    var body: some View {
        VStack(spacing: 10) {
            Spacer(minLength: 0)
            if let k = Playbook.app.karte(lektion.id) {
                let alt = Playbook.sterne(k.id, modell.stand.lektionen), neu = Playbook.sterne(k.id, modell.stand.lektionen.union([k.id]))
                Sammelkarte(karte: k, deck: deck, sterne: da || ruhig ? neu : alt, breit: 232)
                    .overlay { RoundedRectangle(cornerRadius: 23).strokeBorder(.white, lineWidth: 4) }
                    .rotation3DEffect(.degrees(da || ruhig ? 0 : 180), axis: (x: 0, y: 1, z: 0), perspective: 0.5).scaleEffect(da || ruhig ? 1 : 0.8)
            }
            Text(lektion.unten).font(.saira(.title3, fett: true)).multilineTextAlignment(.center).padding(.top, 18)
            Spacer(minLength: 0)
            Button(action: weiter) { Text("Karte einsammeln").font(.saira(.body, fett: true)).foregroundStyle(Color(ink: deck.farbe)).frame(maxWidth: .infinity, minHeight: 56).background(.white, in: .capsule) }
        }
        .foregroundStyle(.white).padding(24).frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(ink: deck.farbe).ignoresSafeArea())
        .toolbarBackground(.hidden, for: .navigationBar).toolbarColorScheme(.dark, for: .navigationBar)
        .onAppear { withAnimation(.spring(duration: 0.8, bounce: 0.3).delay(0.2)) { da = true } }
        .sensoryFeedback(.success, trigger: da)
    }
}

/// Das Brett einer Lektion mit allen Steinen. Bewegt wird über die Kennung der Steine.
struct Lehrbild: View {
    let lektion: Lehrstunde
    let schritt: Lehrstunde.Schritt
    var ziele: [Lehrstunde.Marke] = []
    var daneben: CGPoint?
    /// Was man als Nächstes selbst bewegt oder antippt
    var griff: Lehrstunde.Griff?
    var zug: () -> Void = {}
    var tippe: (CGPoint) -> Void = { _ in }
    @GestureState private var gezogen = CGSize.zero
    @Environment(\.accessibilityReduceMotion) private var ruhig

    var body: some View {
        GeometryReader { r in
            let k = r.size.width / 100
            ZStack(alignment: .topLeading) {
                grund
                ForEach(schritt.marken.filter { $0.b == 0 }, id: \.self) { m in feldmarke(m, k).transition(.opacity) }
                ForEach(schritt.steine) { s in
                    let faehrt = griff?.von?.feld == s.id
                    Steinbild(stein: s, k: k).scaleEffect(faehrt && gezogen != .zero ? 1.12 : 1).offset(faehrt ? gezogen : .zero)
                        .position(x: s.x * k, y: s.y * k).zIndex(faehrt && gezogen != .zero ? 20 : ebene(s))
                        .transition(.scale(scale: 0.4).combined(with: .opacity))
                }
                ForEach(schritt.marken.filter { $0.b > 0 }, id: \.self) { m in
                    RoundedRectangle(cornerRadius: 3 * k).stroke(farbe(m.farbe), lineWidth: 1.1 * k).frame(width: (m.b + 3.4) * k, height: (m.h + 3.4) * k).position(x: m.x * k, y: m.y * k).zIndex(8).transition(.opacity)
                }
                ForEach(schritt.pfeile, id: \.self) { p in
                    Pfeilform(von: CGPoint(x: p.vonX * k, y: p.vonY * k), nach: CGPoint(x: p.nachX * k, y: p.nachY * k), kopf: 3.6 * k)
                        .stroke(farbe(p.farbe), style: .init(lineWidth: 1.3 * k, lineCap: .round, lineJoin: .round)).zIndex(9).transition(.opacity).allowsHitTesting(false)
                }
                ForEach(ziele, id: \.self) { m in
                    Circle().stroke(Farbe.richtig, lineWidth: 1.1 * k).frame(width: 13 * k, height: 13 * k).position(x: m.x * k, y: m.y * k).zIndex(10).transition(.scale.combined(with: .opacity))
                }
                if let g = griff { Griffring(griff: g, k: k, ruhig: ruhig).zIndex(12).allowsHitTesting(false) }
                if let d = daneben {
                    Image(systemName: "xmark").font(.system(size: 6 * k, weight: .bold)).foregroundStyle(Farbe.falsch).position(x: d.x * k, y: d.y * k).zIndex(11)
                }
            }
            .contentShape(.rect)
            .onTapGesture { p in
                let q = CGPoint(x: p.x / k, y: p.y / k)
                if let g = griff { if nah(q, g.nach) || g.von.map({ nah(q, $0) }) ?? false { zug() } } else { tippe(q) }
            }
            .gesture(DragGesture(minimumDistance: 6).updating($gezogen) { w, z, _ in if let v = griff?.von, nah(CGPoint(x: w.startLocation.x / k, y: w.startLocation.y / k), v) { z = w.translation } }
                .onEnded { w in
                    guard let g = griff, let v = g.von, nah(CGPoint(x: w.startLocation.x / k, y: w.startLocation.y / k), v), nah(CGPoint(x: w.location.x / k, y: w.location.y / k), g.nach) else { return }
                    zug()
                }, isEnabled: griff?.von != nil)
        }
        .aspectRatio(100 / lektion.brett.hoehe, contentMode: .fit)
        .clipShape(.rect(cornerRadius: 14))
        .accessibilityElement(children: .ignore).accessibilityLabel(beschreibung)
        .accessibilityActions { ForEach(ziele.isEmpty ? tippziele : [], id: \.self) { z in Button("Auf \(z.feld) tippen") { tippe(CGPoint(x: z.x, y: z.y)) } } }
    }

    private func nah(_ p: CGPoint, _ m: Lehrstunde.Marke) -> Bool { abs(p.x - m.x) < max(9, m.b / 2 + 3) && abs(p.y - m.y) < max(9, m.h / 2 + 3) }

    private var tippziele: [Lehrstunde.Marke] { if case let .tippe(z, _, _) = schritt.aufgabe { z } else { [] } }
    private var beschreibung: String {
        let t = schritt.steine.map(\.text).filter { !$0.isEmpty }
        return "Bild zur Lektion" + (t.isEmpty ? "" : ": " + t.joined(separator: ", "))
    }

    @ViewBuilder private var grund: some View {
        switch lektion.brett {
        case .schach, .dame: Brettgrund(art: .felder)
        case .muehle: Brettgrund(art: .muehle)
        case .vier: Brettgrund(art: .vier)
        case .immo: Brettgrund(art: .immo)
        case .siedler:
            let s = Siedler(namen: ["A", "B"], ziel: 10, saat: lektion.insel)
            Inselgrund(land: s.land, haefen: s.haefen)
        case .karte: Brettgrund(art: .karte(lektion.gelaende))
        case .tafel: if lektion.gelaende.isEmpty { Brettgrund(art: .tafel) } else { Brettgrund(art: .karte(lektion.gelaende)) }
        }
    }

    private func farbe(_ n: String) -> Color { Color(ink: Lehrstunde.farben[n] ?? 0xF2C14B) }

    /// Große Kästen nach hinten, Figuren und Schrift nach vorn
    private func ebene(_ s: Lehrstunde.Stein) -> Double {
        switch s.art { case .kasten: 2 - s.b * s.h / 10_000; case .slime: 6; case .wort: 7; case .strasse: 3; case .nebel: 6; default: 4 }
    }

    @ViewBuilder private func feldmarke(_ m: Lehrstunde.Marke, _ k: Double) -> some View {
        let c = farbe(m.farbe)
        switch lektion.brett {
        case .schach, .dame: Rectangle().fill(c.opacity(0.72)).frame(width: 12.5 * k, height: 12.5 * k).position(x: m.x * k, y: m.y * k)
        case .immo:
            let r = Immobilien.rahmen(Int(m.feld) ?? 0)
            RoundedRectangle(cornerRadius: k).fill(c.opacity(0.6)).overlay { RoundedRectangle(cornerRadius: k).strokeBorder(c, lineWidth: 0.8 * k) }
                .frame(width: r.b * k, height: r.h * k).position(x: m.x * k, y: m.y * k)
        case .siedler where m.feld.hasPrefix("h"):
            Sechseck().stroke(c, lineWidth: 1.5 * k).frame(width: Siedler.kante * 1.55 * k, height: Siedler.kante * 1.8 * k).position(x: m.x * k, y: m.y * k)
        default: Circle().fill(c.opacity(0.7)).frame(width: 13 * k, height: 13 * k).position(x: m.x * k, y: m.y * k)
        }
    }
}

/// Pulsierender Rahmen dort, wo der nächste Handgriff hingeht. Bei Zügen führt eine gepunktete Linie vom Stein aus hin.
private struct Griffring: View {
    let griff: Lehrstunde.Griff, k: Double, ruhig: Bool
    var body: some View {
        let m = griff.nach, b = max(12, m.b + 4) * k, h = max(12, m.h + 4) * k
        ZStack(alignment: .topLeading) {
            if let v = griff.von {
                Path { p in p.move(to: CGPoint(x: v.x * k, y: v.y * k)); p.addLine(to: CGPoint(x: m.x * k, y: m.y * k)) }
                    .stroke(Farbe.slimely, style: .init(lineWidth: 1.2 * k, lineCap: .round, dash: [0.1, 3 * k]))
            }
            RoundedRectangle(cornerRadius: min(b, h) * 0.45).strokeBorder(Farbe.slimely, lineWidth: 1.3 * k).background(Farbe.slimely.opacity(0.16), in: .rect(cornerRadius: min(b, h) * 0.45))
                .frame(width: b, height: h)
                .phaseAnimator(ruhig ? [false] : [false, true]) { v, an in v.scaleEffect(an ? 1.09 : 0.97) } animation: { _ in .easeInOut(duration: 0.8) }
                .position(x: m.x * k, y: m.y * k)
        }
        .accessibilityHidden(true)
    }
}

struct Sechseck: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.addLines([CGPoint(x: r.midX, y: r.minY), CGPoint(x: r.maxX, y: r.minY + r.height / 4), CGPoint(x: r.maxX, y: r.maxY - r.height / 4),
                    CGPoint(x: r.midX, y: r.maxY), CGPoint(x: r.minX, y: r.maxY - r.height / 4), CGPoint(x: r.minX, y: r.minY + r.height / 4)])
        p.closeSubpath()
        return p
    }
}

struct Pfeilform: Shape {
    let von: CGPoint, nach: CGPoint, kopf: Double
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: von)
        p.addLine(to: nach)
        let w = atan2(nach.y - von.y, nach.x - von.x)
        for d in [2.6, -2.6] {
            p.move(to: nach)
            p.addLine(to: CGPoint(x: nach.x + cos(w + d) * kopf, y: nach.y + sin(w + d) * kopf))
        }
        return p
    }
}

private struct Steinbild: View {
    let stein: Lehrstunde.Stein
    let k: Double
    private var ton: UInt32 { Lehrstunde.farben[stein.farbe] ?? 0x9AA0A8 }

    var body: some View {
        let b = stein.b * k, h = stein.h * k
        switch stein.art {
        case let .schach(f): Schachfigur(figur: f).frame(width: 12 * k, height: 12 * k).scaleEffect(1.25)
        case .scheibe, .dame: Spielstein(farbe: ton).frame(width: b)
        case .koenigin: Spielstein(farbe: ton, dame: true).frame(width: b)
        case .kasten: schrift(4.2).frame(width: b, height: h).background(Color(ink: ton), in: .rect(cornerRadius: min(2.4 * k, h / 3)))
        case .kreis: schrift(4).frame(width: b, height: h).background(Color(ink: ton), in: .ellipse)
        case .truppe:
            schrift(3.4).frame(width: b, height: h).background(Color(ink: ton), in: .rect(cornerRadius: 0.8 * k))
                .overlay { RoundedRectangle(cornerRadius: 0.8 * k).strokeBorder(.black.opacity(0.35), lineWidth: 0.5 * k) }.rotationEffect(.degrees(stein.dreh))
        case .slime:
            Spielschleim(farbe: ton).frame(width: b * 1.05)
                .overlay(alignment: .bottom) { if !stein.text.isEmpty { Text(stein.text).font(.custom("Saira-SemiBold", fixedSize: 3.9 * k)).foregroundStyle(Farbe.text).fixedSize().offset(y: 5.4 * k) } }
        case .wort:
            Text(stein.text).font(.custom("Saira-SemiBold", fixedSize: stein.h * k)).foregroundStyle(stein.farbe == "schwarz" ? Farbe.text : Color(ink: ton)).multilineTextAlignment(.center)
                .lineLimit(2).minimumScaleFactor(0.6).frame(width: max(10, b))
        case let .spielkarte(c): Kartenbild(karte: c).frame(width: b)
        case .rueckseite: Kartenbild(karte: nil).frame(width: b)
        case let .wuerfel(n): Wuerfelbild(augen: n, farbe: Color(ink: ton), punkt: Spielfarbe.schrift(auf: ton)).frame(width: b)
        case let .haus(n): Hausbild(anzahl: n, farbe: ton).frame(width: 7.4 * k)
        case .siedlung: Siedlungsbild(farbe: ton, stadt: false).frame(width: 6 * k, height: 6 * k)
        case .stadt: Siedlungsbild(farbe: ton, stadt: true).frame(width: 9 * k, height: 7.4 * k)
        case .strasse: Capsule().fill(Color(ink: ton)).overlay { Capsule().strokeBorder(.white, lineWidth: 0.35 * k) }.frame(width: Siedler.kante * 0.76 * k, height: 2.3 * k).rotationEffect(.degrees(stein.dreh))
        case .nebel: Image(systemName: "cloud.fog.fill").font(.system(size: 9 * k)).foregroundStyle(Color(ink: 0x3E424B)).shadow(color: .white.opacity(0.7), radius: 1)
        }
    }

    private func schrift(_ g: Double) -> some View {
        Text(stein.text).font(.custom("Saira-SemiBold", fixedSize: g * k)).foregroundStyle(Spielfarbe.schrift(auf: ton)).multilineTextAlignment(.center)
            .lineLimit(3).minimumScaleFactor(0.5).padding(.horizontal, 0.8 * k)
    }
}
