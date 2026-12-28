import SmartlyCore
import SwiftUI

extension Lernstand { var schleim: SlimeLook { SlimeLook(color: schleimfarbe.color, gear: hut == nil || [.glasses, .bow].contains(schleimsache) ? schleimsache : .none, tragt: tracht) } }

/// Slimely selbst, in deiner Farbe und mit deiner Sache aus dem Schrank. Antippen: Er winkt und lacht.
struct LebenderSlimely: View {
    @Environment(AppModell.self) private var modell
    @Environment(\.accessibilityReduceMotion) private var ruhig
    var stimmung = SlimeMood.calm
    /// Titel der Seite, über die gerade geredet wird. Dann spielt er die passende Szene.
    var thema: String?
    var bereich: String?
    var beimAntippen: () -> Void = {}
    @State private var tat: Date?
    @State private var tipp = 0

    var body: some View {
        let look = modell.stand.schleim
        let szene = SlimeSzene.fuer(bereich: bereich, titel: thema.map { [$0] } ?? [])
        TimelineView(.animation(minimumInterval: 1 / 30, paused: ruhig)) { t in
            Canvas { g, size in
                var m = SlimeSzene.Moment(farbe: look.color)
                m.sache = szene == nil ? look.gear : .none
                if szene?.koerperfrei ?? true { m.tragt = look.tragt }
                m.stimmung = szene == nil ? stimmung : .calm
                if !ruhig { m.zeit = t.date.timeIntervalSinceReferenceDate; m.aktion = tat.map { t.date.timeIntervalSince($0) } }
                g.buehne(SlimeSzene.buehne(szene ?? SlimeSzene["frei"], m), size)
            }
        }
        .modifier(Anfassen(an: true) { tipp += 1; tat = .now; beimAntippen() })
        .sensoryFeedback(.impact(flexibility: .soft), trigger: tipp)
        .accessibilityElement().accessibilityLabel("Slimely")
    }
}

struct SlimelyAnsicht: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell
    @State private var pfad: [Ziel] = Startwunsch.slimelypfad
    @State private var satz: String?

    private static let saetze = ["Schön, dass du da bist.", "Das kitzelt ein bisschen.", "Worüber wollen wir reden?", "Du machst das gut.", "Ich hab heute schon viel gelesen.", "Lass dir Zeit.", "Magst du mir etwas erklären?", "Ich höre gern zu."]

    var body: some View {
        let s = modell.stand, zuletzt = s.verlauf.first?.titel
        NavigationStack(path: $pfad) {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    VStack(spacing: 12) {
                        Text(satz ?? zuletzt.map { "Du warst gerade bei „\($0)“. Magst du mir davon erzählen?" } ?? Self.saetze[0]).font(.saira(.body)).foregroundStyle(Farbe.leise).multilineTextAlignment(.center).contentTransition(.opacity)
                        LebenderSlimely(thema: zuletzt) { withAnimation { satz = Self.saetze.filter { $0 != satz }.randomElement() } }
                            .frame(maxWidth: .infinity).frame(height: 190 * s.slimelyGroesse / 1.15)
                        VStack(spacing: 6) {
                            HStack {
                                Text("Level \(s.level)").font(.saira(.title3, fett: true))
                                Spacer()
                                Text("noch \(Lernstand.punkte(bis: s.level + 1) - s.punkte) Punkte").font(.saira(.subheadline)).monospacedDigit().foregroundStyle(Farbe.leise)
                            }
                            ProgressView(value: s.levelAnteil).tint(Farbe.slimely).accessibilityLabel("Fortschritt bis Level \(s.level + 1)")
                            let serie = s.serie()
                            Text(serie == 0 ? "Lies heute etwas, dann beginnt deine Serie." : serie == 1 ? "1 Tag dabei" : "\(serie) Tage in Folge").font(.saira(.subheadline)).foregroundStyle(Farbe.leise)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    VStack(spacing: 0) {
                        NavigationLink(value: Ziel.gespraech) { Zeile(titel: "Reden", unten: "Über jedes Thema, per Stimme oder getippt", slimely: "sprache") }
                        Divider()
                        NavigationLink(value: Ziel.debatten) { Zeile(titel: "Debattieren", unten: "Such dir eine Seite aus, ich nehme die andere", slimely: "politik") }
                        Divider()
                        NavigationLink(value: Ziel.mitreden) { Zeile(titel: "Mitreden", unten: "\(inhalte.schnellkurse.count) Schnellkurse, ab zwei Minuten", slimely: "genuss") }
                    }
                    Schrank()
                    Color.clear.frame(height: 20)
                }
                .padding(24)
            }
            .defaultScrollAnchor(Startwunsch.anker, for: .initialOffset)
            .background(Farbe.grund)
            .navigationTitle("Slimely").navigationBarTitleDisplayMode(.inline)
            .mitZielen()
        }
    }
}

/// Farben und Sachen, die mit den Leveln dazukommen
private struct Schrank: View {
    @Environment(AppModell.self) private var modell
    var body: some View {
        @Bindable var m = modell
        let l = modell.stand.level
        Block(titel: "Schrank") {
            reihe("Farbe", SlimeTint.allCases, gewaehlt: m.stand.schleimfarbe, l, name: \.name, level: \.level, look: { SlimeLook(color: $0.color, gear: .none) }) { m.stand.schleimfarbe = $0 }
            reihe("Sachen", SlimeGear.allCases, gewaehlt: m.stand.schleimsache, l, name: \.name, level: \.level, look: { SlimeLook(color: m.stand.schleimfarbe.color, gear: $0) }) { m.stand.schleimsache = $0; if ![.none, .glasses, .bow].contains($0) { m.stand.hut = nil } }
            NavigationLink(value: Ziel.schrank) { Zeile(titel: "Pokale und gewonnene Sachen", unten: "\(Kleidung.alle.count { m.stand.hat($0) }) von \(Kleidung.alle.count), von den Endgegnern in „Spielen“", slimely: "rekorde") }
        }
    }

    private func reihe<T: Hashable>(_ titel: String, _ alle: [T], gewaehlt: T, _ l: Int, name: KeyPath<T, String>, level: KeyPath<T, Int>, look: @escaping (T) -> SlimeLook, waehle: @escaping (T) -> Void) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(alle, id: \.self) { t in
                    let offen = l >= t[keyPath: level]
                    Button { waehle(t) } label: {
                        VStack(spacing: 4) {
                            SlimeStill(look: look(t)).frame(width: 84, height: 74).opacity(offen ? 1 : 0.3)
                            Text(offen ? t[keyPath: name] : "Level \(t[keyPath: level])").font(.saira(.footnote, fett: t == gewaehlt)).foregroundStyle(offen ? Farbe.text : Farbe.leise)
                        }
                        .padding(10).background(t == gewaehlt ? Farbe.flaeche : .clear, in: .rect(cornerRadius: 14))
                    }
                    .disabled(!offen).accessibilityAddTraits(t == gewaehlt ? .isSelected : [])
                }
            }
        }
        .scrollIndicators(.hidden).scrollClipDisabled().accessibilityLabel(titel)
    }
}

/// Freies Gespräch: Slimely sucht sich zu jedem Satz selbst die passende Seite.
struct GespraechAnsicht: View {
    private struct Satz: Identifiable { let id: Int, vonMir: Bool, text: String, seite: Seitenkopf? }
    @Environment(\.inhalte) private var inhalte
    @Environment(\.archiv) private var archiv
    @Environment(AppModell.self) private var modell
    @State private var saetze: [Satz] = []
    @State private var gespraech: Eckgespraech?
    @State private var seite: Seitenkopf?
    @State private var eingabe = ""
    @State private var denkt = false
    @State private var rede = Rede()
    @State private var offen = true
    @FocusState private var schreibt: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                LebenderSlimely(thema: seite?.titel, bereich: seite.flatMap { archiv?.bereich(von: $0.nr) }).frame(maxWidth: .infinity).frame(height: saetze.isEmpty ? 200 : 130)
                if saetze.isEmpty {
                    Text("Nenn mir einfach ein Thema, einen Menschen oder ein Ding. Ich suche mir die passende Seite dazu.").foregroundStyle(Farbe.leise)
                    ForEach(["Erzähl mir etwas über Rolex", "Warum ist die Titanic gesunken?", "Was macht der Porsche 911 anders?"], id: \.self) { v in
                        Button(v) { sende(v) }.font(.saira(.subheadline, fett: true)).padding(.horizontal, 14).frame(minHeight: 44).background(Farbe.flaeche, in: .capsule)
                    }
                }
                ForEach(saetze) { s in
                    VStack(alignment: s.vonMir ? .trailing : .leading, spacing: 4) {
                        Text(s.text).padding(14).foregroundStyle(s.vonMir ? Farbe.grund : Farbe.text).background(s.vonMir ? Farbe.text : Farbe.flaeche, in: .rect(cornerRadius: 18))
                        if let k = s.seite {
                            NavigationLink(value: Ziel.artikel(k.nr)) { Label(k.titel, systemImage: "book").font(.saira(.footnote)).foregroundStyle(Farbe.leise).frame(minHeight: 44) }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: s.vonMir ? .trailing : .leading).padding(s.vonMir ? .leading : .trailing, 36)
                }
                if denkt { ProgressView().accessibilityLabel("Slimely überlegt") }
            }
            .padding(20)
        }
        .defaultScrollAnchor(saetze.isEmpty ? .top : .bottom)
        .background(Farbe.grund)
        .navigationTitle("Reden").navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .safeAreaInset(edge: .bottom) { Redeleiste(platzhalter: "Worüber willst du reden?", eingabe: $eingabe, gesperrt: denkt || archiv == nil, rede: rede, fokus: $schreibt, senden: sende) }
        .onAppear { offen = true; rede.gesagt = { sende($0) } }
        .onDisappear { offen = false; rede.beende() }
        .task(id: archiv == nil) { if let t = UserDefaults.standard.string(forKey: "gespraechstext"), archiv != nil, saetze.isEmpty { sende(t) } }
    }

    private func sende(_ t: String) {
        let t = t.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, !denkt, let archiv else { return }
        eingabe = ""
        saetze.append(.init(id: saetze.count, vonMir: true, text: t, seite: nil))
        denkt = true
        rede.ueberlegt()
        Task {
            // Neues Thema genannt? Dann die Seite wechseln, sonst beim alten bleiben.
            if let k = archiv.thema(in: t), k.nr != seite?.nr, let a = await Task.detached(operation: { archiv.artikel(k.nr) }).value {
                seite = k
                gespraech = Eckgespraech(wissen: .init(kopf: k, artikel: a, inhalte: inhalte, archiv: archiv))
            }
            var antwort = "Dazu finde ich gerade keine Seite. Nenn mir den Namen, ein Ding oder ein Ereignis, dann geht es."
            if var g = gespraech {
                g.sage(t)
                antwort = await LokaleKI.ecke(g) ?? g.ohneKI()
                g.antwortet(antwort)
                gespraech = g
            }
            saetze.append(.init(id: saetze.count, vonMir: false, text: antwort, seite: gespraech == nil ? nil : seite))
            denkt = false
            if offen { rede.antworte(antwort, aussprache: inhalte.aussprache) }
        }
    }
}
