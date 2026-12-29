import SmartlyCore
import SwiftUI

// Das Playbook: Decks mit Sammelkarten zu Psychologie, Denken, Reden und Strategie. Namen englisch, Texte deutsch.

extension Playbook {
    static let app: Playbook = (Bundle.main.url(forResource: "Content", withExtension: nil)?.appending(path: "playbook.txt"))
        .flatMap { try? Playbook(String(contentsOf: $0, encoding: .utf8)) } ?? Playbook()
    static func name(_ k: String) -> String { Lehrbuch.lektion(k)?.titel ?? k }
    static func tag(_ d: Date = .now) -> Int { Calendar.current.dateComponents([.day], from: Date(timeIntervalSinceReferenceDate: 0), to: d).day ?? 0 }
}

struct Sternreihe: View {
    let zahl: Int
    var gross = 14.0
    var farbe: Color = Color(ink: 0xE0A020)
    var leer: Color = Farbe.leise.opacity(0.7)
    var body: some View {
        HStack(spacing: gross * 0.16) {
            ForEach(0..<3, id: \.self) { i in Image(systemName: i < zahl ? "star.fill" : "star").font(.system(size: gross, weight: .semibold)).foregroundStyle(i < zahl ? farbe : leer) }
        }
        .accessibilityElement(children: .ignore).accessibilityLabel("\(zahl) von 3 Sternen")
    }
}

/// Eine Karte. Bis man sie gespielt hat, ist ihr Bild farblos.
struct Sammelkarte: View {
    let karte: Playbook.Karte, deck: Playbook.Deck, sterne: Int
    var breit = 160.0
    var body: some View {
        let da = sterne > 0, k = breit / 160
        VStack(spacing: 0) {
            Ding(code: karte.bild).padding(14 * k)
                .frame(maxWidth: .infinity).background(Color(hell: SlimeArt.mix(deck.farbe, 0xFFFFFF, 0.86), dunkel: SlimeArt.mix(deck.farbe, 0x000000, 0.62)))
                .saturation(da ? 1 : 0).opacity(da ? 1 : 0.45)
            VStack(spacing: 6 * k) {
                Text(Playbook.name(karte.id)).font(.custom("Saira-SemiBold", size: 16 * k, relativeTo: .body)).foregroundStyle(da ? .white : Farbe.text).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.75)
                    .frame(height: 40 * k)
                Sternreihe(zahl: sterne, gross: 14 * k, farbe: Color(ink: 0xFFD766), leer: da ? .white.opacity(0.75) : Farbe.leise.opacity(0.7))
            }
            .padding(.horizontal, 8 * k).padding(.top, 8 * k).padding(.bottom, 12 * k).frame(maxWidth: .infinity)
        }
        .background(da ? Color(ink: deck.farbe) : Farbe.flaeche)
        .clipShape(.rect(cornerRadius: 16 * k))
        .overlay { RoundedRectangle(cornerRadius: 16 * k).strokeBorder(da ? Color(ink: SlimeArt.mix(deck.farbe, 0x0A1230, 0.3)) : Farbe.linie, lineWidth: 2 * k) }
        .frame(width: breit)
        .accessibilityElement(children: .ignore).accessibilityLabel("\(Playbook.name(karte.id)), \(sterne) von 3 Sternen")
    }
}

/// Startseite des Playbooks: dein Rang, die Szene des Tages und die Decks
struct Playbookbereich: View {
    @Environment(AppModell.self) private var modell
    var body: some View {
        let f = modell.stand.lektionen, b = Playbook.app, s = b.sterne(f), rang = Playbook.rang(s)
        VStack(alignment: .leading, spacing: 28) {
            HStack(spacing: 14) {
                Wegslimely().frame(width: 124)
                VStack(alignment: .leading, spacing: 6) {
                    Text(rang.name).font(.saira(.title, fett: true))
                    ProgressView(value: Double(s - rang.ab), total: Double((rang.bis ?? s + 1) - rang.ab)).tint(Color(ink: 0xE0A020)).accessibilityHidden(true)
                    Text(rang.bis.map { "\(s) Sterne, noch \($0 - s) bis \(Playbook.rang($0).name)" } ?? "Alle \(s) Sterne gesammelt").font(.saira(.footnote)).foregroundStyle(Farbe.leise).monospacedDigit()
                }
            }
            .padding(.leading, 12).padding(.trailing, 24)
            Tagesszene().padding(.horizontal, 24)
            VStack(spacing: 14) { ForEach(b.decks) { d in NavigationLink(value: Ziel.deck(d.id)) { Deckzeile(deck: d) } } }.padding(.horizontal, 16)
        }
        .padding(.bottom, 24)
    }
}

private struct Deckzeile: View {
    let deck: Playbook.Deck
    @Environment(AppModell.self) private var modell
    var body: some View {
        let f = modell.stand.lektionen, s = Playbook.app.sterne(deck, f), boss = f.contains("deck:" + deck.id)
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text(deck.titel).font(.saira(.title2, fett: true)).fixedSize(horizontal: false, vertical: true)
                Text(deck.unten).font(.saira(.subheadline)).opacity(0.92)
                HStack(spacing: 5) {
                    Image(systemName: "star.fill").foregroundStyle(Color(ink: 0xFFD766))
                    Text("\(s)/\(deck.karten.count * 3)").monospacedDigit()
                    if boss { Text("Boss geschlagen").padding(.leading, 6) }
                }
                .font(.saira(.footnote, fett: true)).padding(.top, 6)
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 8)
            // Drei Karten als Fächer: was als Nächstes dran ist, liegt vorn.
            let vorn = deck.karten.filter { !f.contains($0.id) } + deck.karten.filter { f.contains($0.id) }
            ZStack {
                ForEach(Array(vorn.prefix(3).enumerated().reversed()), id: \.element.id) { i, k in
                    Ding(code: k.bild).padding(6).frame(width: 58, height: 76).background(Color(hell: 0xFFFDF7, dunkel: 0xE8E4DA), in: .rect(cornerRadius: 9))
                        .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(.black.opacity(0.22), lineWidth: 1) }
                        .rotationEffect(.degrees([0.0, 11, 22][i]), anchor: .bottom).offset(x: [-16.0, 2, 18][i], y: [0.0, 1, 5][i])
                }
            }
            .frame(width: 118, height: 96)
        }
        .foregroundStyle(.white).padding(.leading, 20).padding(.trailing, 14).padding(.vertical, 14)
        .background(Color(ink: deck.farbe), in: .rect(cornerRadius: 18))
        .accessibilityElement(children: .ignore).accessibilityAddTraits(.isButton).accessibilityLabel("\(deck.titel). \(deck.unten). \(s) von \(deck.karten.count * 3) Sternen\(boss ? ", Boss geschlagen" : "")")
    }
}

/// Jeden Tag eine Szene: Welcher Move ist das?
private struct Tagesszene: View {
    @Environment(AppModell.self) private var modell
    @State private var gewaehlt: String?
    private var kennung: String { "szene:" + Lehrbuch.raetselkennung().dropFirst(8) }
    var body: some View {
        if let q = Playbook.app.heute(Playbook.tag()) {
            let fertig = gewaehlt != nil || modell.stand.lektionen.contains(kennung)
            VStack(alignment: .leading, spacing: 12) {
                Text("Daily Mind Game").font(.saira(.title3, fett: true)).accessibilityAddTraits(.isHeader)
                Text(q.szene).fixedSize(horizontal: false, vertical: true)
                if fertig {
                    let r = gewaehlt == nil || gewaehlt == q.richtig
                    NavigationLink(value: Ziel.karte(q.richtig)) {
                        HStack(spacing: 12) {
                            if let k = Playbook.app.karte(q.richtig) { Ding(code: k.bild).frame(width: 52) }
                            VStack(alignment: .leading, spacing: 0) {
                                Text(r ? "Richtig, das ist" : "Fast. Das ist").font(.saira(.subheadline)).foregroundStyle(Farbe.leise)
                                Text(Playbook.name(q.richtig)).font(.saira(.title3, fett: true))
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Farbe.leise)
                        }
                        .padding(12).background(Farbe.flaeche, in: .rect(cornerRadius: 14))
                    }
                    .transition(.opacity)
                } else { Auswahl(frage: q, gewaehlt: nil) { waehle($0, q) } }
            }
            .sensoryFeedback(trigger: gewaehlt) { _, n in n == nil ? nil : n == q.richtig ? .success : .warning }
        }
    }
    private func waehle(_ k: String, _ q: Playbook.Frage) {
        withAnimation(.snappy) { gewaehlt = k }
        modell.stand.lektionFertig(kennung)
        if k == q.richtig { modell.stand.verdient(5) }
    }
}

/// Vier Namen im Raster
private struct Auswahl: View {
    let frage: Playbook.Frage, gewaehlt: String?
    let waehle: (String) -> Void
    var body: some View {
        LazyVGrid(columns: [.init(.flexible(), spacing: 10), .init(.flexible())], spacing: 10) {
            ForEach(frage.auswahl, id: \.self) { k in
                let auf = gewaehlt != nil, gut = k == frage.richtig
                Button { waehle(k) } label: {
                    HStack(spacing: 6) {
                        Text(Playbook.name(k)).font(.saira(.callout, fett: true)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.75)
                        if auf, gut { Image(systemName: "checkmark").accessibilityLabel("richtig") } else if auf, k == gewaehlt { Image(systemName: "xmark").accessibilityLabel("falsch") }
                    }
                    .foregroundStyle(auf && (gut || k == gewaehlt) ? .white : Farbe.text).padding(.horizontal, 8).frame(maxWidth: .infinity, minHeight: 58)
                    .background(auf && gut ? Color(ink: 0x1F7A4D) : auf && k == gewaehlt ? Color(ink: 0xB33A2E) : Farbe.flaeche, in: .rect(cornerRadius: 14))
                }
                .disabled(auf)
            }
        }
    }
}

struct DeckAnsicht: View {
    let id: String
    @Environment(AppModell.self) private var modell
    var body: some View {
        if let d = Playbook.app.deck(id) {
            let f = modell.stand.lektionen, geschlagen = f.contains("deck:" + d.id)
            ScrollView {
                VStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 2) {
                        Slimely(name: d.szene).frame(height: 124).frame(maxWidth: .infinity)
                        Text(d.titel).font(.saira(.largeTitle, fett: true)).accessibilityAddTraits(.isHeader)
                        Text(d.unten).font(.saira(.title3))
                        HStack(spacing: 6) { Image(systemName: "star.fill").foregroundStyle(Color(ink: 0xFFD766)); Text("\(Playbook.app.sterne(d, f)) von \(d.karten.count * 3)").monospacedDigit() }.font(.saira(.body, fett: true)).padding(.top, 6)
                            .accessibilityElement(children: .combine).accessibilityLabel("\(Playbook.app.sterne(d, f)) von \(d.karten.count * 3) Sternen")
                    }
                    .foregroundStyle(.white).padding(24).frame(maxWidth: .infinity, alignment: .leading).background(Color(ink: d.farbe).padding(.top, -600))
                    LazyVGrid(columns: [.init(.adaptive(minimum: 150), spacing: 16)], spacing: 16) {
                        ForEach(d.karten) { k in NavigationLink(value: Ziel.karte(k.id)) { Sammelkarte(karte: k, deck: d, sterne: Playbook.sterne(k.id, f)) } }
                    }
                    .padding(20)
                    NavigationLink(value: Ziel.deckboss(d.id)) {
                        HStack(spacing: 14) {
                            Gegnerbild(station: "deck:" + d.id, farbe: Self.bossfarbe(d), besiegt: geschlagen).frame(width: 120)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Boss Fight").font(.saira(.title2, fett: true))
                                Text(geschlagen ? "Geschlagen. Revanche?" : "Erkenn sechs Moves, bevor deine drei Herzen weg sind.").font(.saira(.subheadline)).foregroundStyle(Farbe.leise)
                            }
                            .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                        }
                        .padding(16).background(Farbe.flaeche, in: .rect(cornerRadius: 18))
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.bottom, 28)
            }
            .background(Farbe.grund).navigationTitle("").navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color(ink: d.farbe), for: .navigationBar).toolbarBackground(.visible, for: .navigationBar).toolbarColorScheme(.dark, for: .navigationBar)
        } else { ContentUnavailableView("Dieses Deck gibt es nicht", systemImage: "rectangle.stack") }
    }
    static func bossfarbe(_ d: Playbook.Deck) -> UInt32 { SlimeSzene.ton(d.farbe) }
}

/// Eine Karte mit ihren drei Sternen
struct KartenseiteAnsicht: View {
    let id: String
    @Environment(AppModell.self) private var modell
    @Environment(\.accessibilityReduceMotion) private var ruhig
    @State private var gezeigt: Int?
    @State private var dreh = 0.0

    var body: some View {
        if let d = Playbook.app.deck(karte: id), let k = Playbook.app.karte(id), let l = Lehrbuch.lektion(id) {
            let f = modell.stand.lektionen, s = Playbook.sterne(id, f), naechster = Playbook.naechster(id, f), farbe = Color(ink: d.farbe)
            ScrollView {
                VStack(spacing: 22) {
                    Sammelkarte(karte: k, deck: d, sterne: gezeigt ?? s, breit: 216)
                        .rotation3DEffect(.degrees(dreh), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
                        .padding(.top, 12)
                    Text(l.unten).font(.saira(.title3, fett: true)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 12)
                    VStack(spacing: 0) {
                        stufe(.play, "Play", "Erleb es selbst, \(l.minuten) min", "play.fill", f)
                        Divider()
                        stufe(.spot, "Spot it", "Erkenn den Move in vier Szenen", "eye.fill", f)
                        Divider()
                        stufe(.real, "Real Life", k.mission, "figure.walk", f)
                    }
                }
                .padding(.horizontal, 24).padding(.bottom, 24)
            }
            .background(Farbe.grund).navigationTitle(d.titel).navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) { haupt(naechster, f).padding(.horizontal, 20).padding(.vertical, 8).background(Farbe.grund) }
            .environment(\.akzent, farbe)
            .sensoryFeedback(.success, trigger: gezeigt) { a, b in (b ?? 0) > (a ?? 99) }
            .onAppear {
                modell.stand.besucht("p:" + id, l.titel)
                if gezeigt == nil { gezeigt = s } else if gezeigt != s { feiere(s) }
            }
        } else { ContentUnavailableView("Diese Karte gibt es nicht", systemImage: "rectangle.portrait") }
    }

    /// Neuer Stern: Die Karte dreht sich einmal und kommt mit Farbe zurück.
    private func feiere(_ s: Int) {
        Task {
            try? await Task.sleep(for: .milliseconds(400))
            if ruhig { gezeigt = s; return }
            withAnimation(.easeIn(duration: 0.25)) { dreh = 90 }
            try? await Task.sleep(for: .milliseconds(250))
            gezeigt = s
            dreh = -90
            withAnimation(.spring(duration: 0.6, bounce: 0.4)) { dreh = 0 }
        }
    }

    @ViewBuilder private func haupt(_ n: Playbook.Stern?, _ f: Set<String>) -> some View {
        switch n {
        case .play: NavigationLink(value: Ziel.lektion(id)) { knopf("Play") }
        case .spot: NavigationLink(value: Ziel.spot(id)) { knopf("Spot it") }
        case .real: Button { modell.stand.lektionFertig(Playbook.Stern.real.kennung(id)); feiere(Playbook.sterne(id, modell.stand.lektionen)) } label: { knopf("Hab ich gemacht") }
        case nil: if let d = Playbook.app.deck(karte: id), let w = d.karten.first(where: { Playbook.sterne($0.id, f) < 3 }) { NavigationLink(value: Ziel.karte(w.id)) { knopf("Weiter: \(Playbook.name(w.id))") } }
        }
    }
    private func knopf(_ t: String) -> some View {
        Text(t).font(.saira(.body, fett: true)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.8).padding(.horizontal, 16).frame(maxWidth: .infinity, minHeight: 56)
            .background(Color(ink: Playbook.app.deck(karte: id)?.farbe ?? 0x3A4252), in: .capsule)
    }

    @ViewBuilder private func stufe(_ s: Playbook.Stern, _ titel: String, _ unten: String, _ bild: String, _ f: Set<String>) -> some View {
        let da = f.contains(s.kennung(id))
        let zeile = HStack(spacing: 14) {
            Image(systemName: bild).font(.system(size: 17, weight: .semibold)).frame(width: 28)
            VStack(alignment: .leading, spacing: 1) {
                Text(titel).font(.saira(.body, fett: true))
                Text(unten).font(.saira(.subheadline)).foregroundStyle(Farbe.leise).fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Image(systemName: da ? "star.fill" : "star").font(.system(size: 22, weight: .semibold)).foregroundStyle(da ? Color(ink: 0xE0A020) : Farbe.leise.opacity(0.6)).accessibilityLabel(da ? "Stern geholt" : "Stern fehlt")
        }
        .padding(.vertical, 14).contentShape(.rect)
        switch s {
        case .play: NavigationLink(value: Ziel.lektion(id)) { zeile }
        case .spot: NavigationLink(value: Ziel.spot(id)) { zeile }
        case .real: zeile.accessibilityElement(children: .combine)
        }
    }
}

/// Vier Szenen, höchstens ein Fehler, dann gibt es den zweiten Stern.
struct SpotAnsicht: View {
    let id: String
    @Environment(AppModell.self) private var modell
    @Environment(\.dismiss) private var zurueck
    @State private var fragen: [Playbook.Frage] = []
    @State private var nr = 0
    @State private var richtig: [Bool] = []
    @State private var gewaehlt: String?

    var body: some View {
        let d = Playbook.app.deck(karte: id), gut = richtig.count { $0 }
        ZStack {
            Farbe.grund
            if nr < fragen.count {
                Szenenbild(frage: fragen[nr], gewaehlt: gewaehlt) { waehle($0) } kopf: {
                    HStack(spacing: 8) {
                        ForEach(fragen.indices, id: \.self) { i in Capsule().fill(i < richtig.count ? (richtig[i] ? Farbe.richtig : Farbe.falsch) : Farbe.linie).frame(height: 6) }
                    }
                    .accessibilityElement(children: .ignore).accessibilityLabel("Szene \(nr + 1) von \(fragen.count)")
                } weiter: { withAnimation(.snappy) { nr += 1; gewaehlt = nil } }
                .id(nr)
            } else if !fragen.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Spacer(minLength: 0)
                    Spielschleim(farbe: modell.stand.schleim.color, stimmung: gut >= 3 ? .happy : .calm).frame(maxWidth: .infinity).frame(height: 180)
                    Text("\(gut) von \(fragen.count) erkannt").font(.saira(.largeTitle, fett: true)).padding(.top, 20)
                    Text(gut >= 3 ? "Der zweite Stern gehört dir." : "Drei brauchst du für den Stern. Gleich noch mal?").foregroundStyle(Farbe.leise)
                    Spacer(minLength: 0)
                    Button(gut >= 3 ? "Stern holen" : "Noch mal") { if gut >= 3 { modell.stand.lektionFertig(Playbook.Stern.spot.kennung(id)); zurueck() } else { neu() } }.buttonStyle(HauptKnopf())
                }
                .padding(24).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity).background(Farbe.grund)
        .navigationTitle("Spot it").navigationBarTitleDisplayMode(.inline)
        .environment(\.akzent, Color(ink: d?.farbe ?? 0x3A4252))
        .onAppear { if fragen.isEmpty { neu() } }
    }
    private func neu() { var z = SystemRandomNumberGenerator(); fragen = Playbook.app.spot(id, zufall: &z); (nr, richtig, gewaehlt) = (0, [], nil) }
    private func waehle(_ k: String) { withAnimation(.snappy) { gewaehlt = k; richtig.append(k == fragen[nr].richtig) } }
}

/// Eine Szene mit vier Antworten. Nach der Antwort kommt der Kurztext der Karte.
private struct Szenenbild<Kopf: View>: View {
    let frage: Playbook.Frage, gewaehlt: String?
    let waehle: (String) -> Void
    @ViewBuilder let kopf: Kopf
    let weiter: () -> Void
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                kopf
                Text(frage.szene).font(.saira(.title2, fett: true)).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, minHeight: 130, alignment: .leading)
                Text("Welcher Move ist das?").foregroundStyle(Farbe.leise)
                Auswahl(frage: frage, gewaehlt: gewaehlt, waehle: waehle)
                if gewaehlt != nil, let k = Playbook.app.karte(frage.richtig) {
                    HStack(spacing: 14) {
                        Ding(code: k.bild).frame(width: 64)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(Playbook.name(k.id)).font(.saira(.body, fett: true))
                            Text(Lehrbuch.lektion(k.id)?.unten ?? "").font(.saira(.subheadline)).foregroundStyle(Farbe.leise).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .transition(.opacity)
                }
            }
            .padding(24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) { if gewaehlt != nil { Button("Weiter", action: weiter).buttonStyle(HauptKnopf()).padding(.horizontal, 20).padding(.vertical, 8).background(Farbe.grund) } }
        .sensoryFeedback(trigger: gewaehlt) { _, n in n == nil ? nil : n == frage.richtig ? .success : .warning }
    }
}

/// Bosskampf am Ende eines Decks: Jeder erkannte Move ist ein Treffer, jeder Fehler kostet ein Herz.
struct BosskampfAnsicht: View {
    let id: String
    @Environment(AppModell.self) private var modell
    @Environment(\.dismiss) private var zurueck
    @Environment(\.accessibilityReduceMotion) private var ruhig
    @State private var fragen: [Playbook.Frage] = []
    @State private var nr = 0
    @State private var treffer = 0
    @State private var herzen = Playbook.herzen
    @State private var gewaehlt: String?
    @State private var stoss = 0
    @State private var beute: Kleidung?
    @State private var vorbei = false

    var body: some View {
        if let d = Playbook.app.deck(id) {
            ZStack {
                Farbe.grund
                if vorbei { ende(d) } else if nr < fragen.count {
                    Szenenbild(frage: fragen[nr], gewaehlt: gewaehlt) { waehle($0) } kopf: { kopf(d) } weiter: { weiter() }.id(nr)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity).background(Farbe.grund)
            .navigationTitle("Boss Fight").navigationBarTitleDisplayMode(.inline)
            .environment(\.akzent, Color(ink: d.farbe))
            .onAppear { if fragen.isEmpty { neu() } }
            .fullScreenCover(item: $beute, onDismiss: { zurueck() }) { Beute(stueck: $0, farbe: d.farbe) }
        }
    }

    private func kopf(_ d: Playbook.Deck) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Gegnerbild(station: "deck:" + id, farbe: DeckAnsicht.bossfarbe(d)).frame(width: 118)
                .phaseAnimator([0.0, 1, 0], trigger: ruhig ? 0 : stoss) { v, p in v.offset(x: p * 14).rotationEffect(.degrees(p * 9), anchor: .bottom) } animation: { _ in .spring(duration: 0.22, bounce: 0.5) }
            VStack(alignment: .leading, spacing: 10) {
                GeometryReader { r in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Farbe.linie)
                        Capsule().fill(Color(ink: 0xE2574A)).frame(width: r.size.width * Double(Playbook.treffer - treffer) / Double(Playbook.treffer))
                    }
                }
                .frame(height: 12).animation(.spring(duration: 0.5), value: treffer)
                .accessibilityElement().accessibilityLabel("Der Boss hält noch \(Playbook.treffer - treffer) Treffer aus")
                HStack(spacing: 6) { ForEach(0..<Playbook.herzen, id: \.self) { i in Image(systemName: i < herzen ? "heart.fill" : "heart").font(.system(size: 20, weight: .semibold)).foregroundStyle(i < herzen ? Color(ink: 0xE2574A) : Farbe.leise).contentTransition(.symbolEffect(.replace)) } }
                    .accessibilityElement(children: .ignore).accessibilityLabel("Du hast noch \(herzen) Herzen")
            }
        }
    }

    private func neu() { var z = SystemRandomNumberGenerator(); fragen = Playbook.app.boss(id, zufall: &z); (nr, treffer, herzen, gewaehlt, vorbei) = (0, 0, Playbook.herzen, nil, false) }
    private func waehle(_ k: String) {
        withAnimation(.snappy) { gewaehlt = k; if k == fragen[nr].richtig { treffer += 1; stoss += 1 } else { herzen -= 1 } }
    }
    private func weiter() { withAnimation(.snappy) { if treffer >= Playbook.treffer || herzen == 0 || nr + 1 >= fragen.count { vorbei = true } else { nr += 1; gewaehlt = nil } } }

    private func ende(_ d: Playbook.Deck) -> some View {
        let sieg = treffer >= Playbook.treffer, schon = modell.stand.lektionen.contains("deck:" + id)
        return VStack(alignment: .leading, spacing: 8) {
            Spacer(minLength: 0)
            Gegnerbild(station: "deck:" + id, farbe: DeckAnsicht.bossfarbe(d), besiegt: sieg).frame(maxWidth: .infinity).frame(height: 230)
            Text(sieg ? "Besiegt" : "Diesmal war er schneller").font(.saira(.largeTitle, fett: true)).padding(.top, 20)
            Text(sieg ? "Du hast jeden Move aus \(d.titel) durchschaut, auf den es ankam." : "\(treffer) von \(Playbook.treffer) Treffern. Schau dir die Karten noch mal an oder versuch es gleich wieder.").foregroundStyle(Farbe.leise)
            Spacer(minLength: 0)
            Button(sieg ? (schon ? "Fertig" : "Beute abholen") : "Noch mal") { if sieg { gewonnen(schon) } else { neu() } }.buttonStyle(HauptKnopf())
            if !sieg { Button("Zurück zum Deck") { zurueck() }.font(.saira(.body, fett: true)).frame(maxWidth: .infinity, minHeight: 44) }
        }
        .padding(24)
    }
    private func gewonnen(_ schon: Bool) {
        guard !schon, let b = Kleidung.alle.first(where: { $0.station == "deck:" + id }) else { zurueck(); return }
        modell.stand.lektionFertig("deck:" + id)
        modell.stand.zieheAn(b)
        beute = b
    }
}
