import SmartlyCore
import SwiftUI

struct UebenAnsicht: View {
    enum Teil: String, CaseIterable { case spiele = "Spiele", strategien = "Strategien", quiz = "Quiz" }
    @Environment(AppModell.self) private var modell
    @AppStorage("spielenTeil") private var teil = Teil.spiele

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Picker("Bereich", selection: $teil) { ForEach(Teil.allCases, id: \.self) { Text($0.rawValue).tag($0) } }.pickerStyle(.segmented).padding(.horizontal, 24)
                    switch teil {
                    case .spiele: Spielebereich()
                    case .strategien: Strategiebereich()
                    case .quiz: quiz
                    }
                }
                .padding(.top, 8).padding(.bottom, 24)
            }
            .defaultScrollAnchor(Startwunsch.anker, for: .initialOffset)
            .background(Farbe.grund)
            .navigationTitle("Spielen")
            .mitZielen()
        }
    }

    private var quiz: some View {
        let n = modell.stand.faellig().count
        return VStack(spacing: 0) {
                    NavigationLink(value: Ziel.quiz) { Zeile(titel: "Quiz über alles", unten: "Bilder raten, schätzen, vier Antworten", slimely: "schule") }
                    Divider()
                    NavigationLink(value: Ziel.mythen) { Zeile(titel: "Mythos oder wahr", unten: "Wischen, dann kommt die Auflösung", slimely: "mythen") }
                    Divider()
                    NavigationLink(value: Ziel.sprungspiel) { Zeile(titel: "Sprungspiel", unten: "Von einem Thema zum anderen, mit möglichst wenigen Denksprüngen", slimely: "europa") }
                    Divider()
                    NavigationLink(value: Ziel.modelle) { Zeile(titel: "Zum Drehen", unten: "Autos, Flugzeuge, Panzer, Herz und mehr in 3D", slimely: "rennwagen") }
                    Divider()
                    NavigationLink(value: Ziel.partien) { Zeile(titel: "Schach nachspielen", unten: "Eröffnungen und die Opernpartie", slimely: "geschichte") }
                    Divider()
                    NavigationLink(value: Ziel.wochenquiz) { Zeile(titel: "Wochenquiz", unten: "Zehn Fragen, jede Woche neu", slimely: "rekorde") }
                    if n > 0 {
                        Divider()
                        NavigationLink(value: Ziel.wiederholen) { Zeile(titel: "Auffrischen", unten: n == 1 ? "1 Frage von früher" : "\(n) Fragen von früher", slimely: "s04") }
                    }
                }
                .padding(.horizontal, 24)
    }
}

struct WiederholenAnsicht: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell
    @State private var beantwortet = false
    @State private var aktuell: Wiederholung?

    private func naechste() {
        beantwortet = false
        aktuell = modell.stand.faellig().first { inhalte.aufgabe(lektion: $0.lektion, schritt: $0.schritt) != nil }
    }

    var body: some View {
        Group {
            if let w = aktuell, let s = inhalte.aufgabe(lektion: w.lektion, schritt: w.schritt) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        if let t = inhalte.thema(w.lektion) { Fragenbereich(thema: t) }
                        SchrittAnsicht(schritt: s) { r in
                            beantwortet = true
                            modell.stand.aufgabe(lektion: w.lektion, schritt: w.schritt, richtig: r)
                        }
                        .id(w)
                        if beantwortet {
                            if let t = inhalte.thema(w.lektion) { NavigationLink(value: Ziel.thema(t.id)) { Zeile(titel: t.titel, unten: "Nochmal nachlesen") } }
                            Button("Weiter") { naechste() }.buttonStyle(HauptKnopf())
                        }
                    }
                    .padding(24)
                }
            } else {
                VStack(spacing: 12) {
                    Slimely(name: "s04").frame(height: 160)
                    Text("Gerade nichts aufzufrischen").font(.saira(.title3, fett: true))
                    Text("Beantwortete Fragen tauchen hier wieder auf, bevor du sie vergisst.")
                        .foregroundStyle(Farbe.leise).multilineTextAlignment(.center)
                }
                .padding(32)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity).background(Farbe.grund)
        .navigationTitle("Auffrischen").navigationBarTitleDisplayMode(.inline)
        .onAppear { if !beantwortet { naechste() } }
    }
}

struct Wochenquiz: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell
    @State private var fragen: [Thema] = []
    @State private var nr = 0
    @State private var richtig: [Bool] = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if nr < fragen.count {
                    ProgressView(value: Double(nr), total: Double(fragen.count)).tint(Farbe.slimely)
                        .accessibilityLabel("Frage \(nr + 1) von \(fragen.count)")
                    Fragenbereich(thema: fragen[nr])
                    SchrittAnsicht(schritt: fragen[nr].aufgabe) { r in
                        richtig.append(r)
                        modell.stand.thema(fragen[nr].id, richtig: r)
                    }
                    .id(nr)
                    if richtig.count > nr { Button(nr + 1 == fragen.count ? "Auswerten" : "Weiter") { nr += 1 }.buttonStyle(HauptKnopf()) }
                } else if !fragen.isEmpty {
                    Text("\(richtig.filter { $0 }.count) von \(fragen.count) richtig").font(.saira(.title, fett: true))
                    Slimely(name: "s01").frame(maxWidth: .infinity).frame(height: 160)
                    VStack(spacing: 0) {
                        ForEach(Array(fragen.enumerated()), id: \.element.id) { i, t in
                            NavigationLink(value: Ziel.thema(t.id)) { Zeile(titel: t.titel, unten: richtig[i] ? "gewusst" : "lohnt sich nachzulesen") }
                            Divider()
                        }
                    }
                }
            }
            .padding(24)
        }
        .background(Farbe.grund)
        .navigationTitle("Wochenquiz").navigationBarTitleDisplayMode(.inline)
        .onAppear { if fragen.isEmpty { fragen = inhalte.wochenquiz(.now, fertig: modell.stand.fertig) } }
    }
}

/// Zu welchem Bereich eine Frage gehört. Der Titel der Seite bliebe zu nah an der Lösung.
struct Fragenbereich: View {
    let thema: Thema
    @Environment(\.inhalte) private var inhalte
    var body: some View {
        if let b = inhalte.bereich(von: thema.id) {
            HStack(spacing: 8) {
                Bereichsslimely(bereich: b.id, titel: [inhalte.kurs(von: thema.id)?.titel ?? ""]).frame(width: 56)
                Text(b.titel).font(.saira(.subheadline, fett: true)).foregroundStyle(Farbe.leise)
            }
            .accessibilityElement(children: .combine)
        }
    }
}

/// Endloses Quiz: Bilder raten, schätzen und vier Antworten im Wechsel
struct Allesquiz: View {
    private enum Art { case auswahl(Schritt), bild(Seitenkopf, Schritt), schaetzen(Schaetzfrage) }
    private struct Runde { let art: Art, ziel: Ziel, titel: String, thema: String? }
    @Environment(\.inhalte) private var inhalte
    @Environment(\.archiv) private var archiv
    @Environment(AppModell.self) private var modell
    @AppStorage("quizRekord") private var rekord = 0
    @State private var runde: Runde?
    @State private var nr = 0
    @State private var punkte = 0
    @State private var richtig = 0
    @State private var reihe = 0
    @State private var ergebnis: Bool?
    @State private var gesehen: Set<String> = []

    var body: some View {
        ScrollView {
            if let r = runde {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Frage \(ergebnis == nil ? nr + 1 : nr)")
                            Text(reihe > 1 ? "\(reihe) in Folge" : rekord > 1 ? "Rekord: \(rekord) in Folge" : "")
                        }
                        Spacer()
                        Bereichsslimely(bereich: bereich(r.ziel), titel: rubrik(r.ziel), leben: .wach, anstoss: richtig, traurig: ergebnis == false).frame(width: 104)
                        Spacer()
                        Text("\(punkte) Punkte").contentTransition(.numericText())
                    }
                    .font(.saira(.subheadline)).monospacedDigit().foregroundStyle(Farbe.leise)
                    if let b = r.thema.flatMap({ inhalte.bereich(von: $0) }) { Text(b.titel).font(.saira(.subheadline, fett: true)).foregroundStyle(Farbe.leise) }
                    Group {
                        switch r.art {
                        case let .auswahl(s): SchrittAnsicht(schritt: s) { fertig($0, $0 ? 10 : 0) }
                        case let .bild(k, s):
                            Farbe.flaeche.aspectRatio(1.3, contentMode: .fit).overlay { Vorschaubild(kopf: k) }.clipShape(.rect(cornerRadius: 18))
                                .accessibilityElement().accessibilityLabel("Bild zur Frage")
                            SchrittAnsicht(schritt: s) { fertig($0, $0 ? 10 : 0) }
                        case let .schaetzen(f): SchaetzAnsicht(frage: f) { fertig($0 >= 5, $0) }
                        }
                    }
                    .id(r.titel)
                    if ergebnis != nil { NavigationLink(value: r.ziel) { Zeile(titel: r.titel, unten: "Nachlesen") } }
                }
                .padding(24)
            }
        }
        .background(Farbe.grund)
        .navigationTitle("Quiz über alles").navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            if ergebnis != nil { Button("Nächste Frage") { neu() }.buttonStyle(HauptKnopf()).padding(.horizontal, 24).padding(.bottom, 8) }
        }
        .sensoryFeedback(trigger: ergebnis) { _, e in e == true ? .success : nil }
        .onAppear { if runde == nil { neu() } }
        .task(id: archiv == nil) { if archiv != nil, let a = UserDefaults.standard.string(forKey: "quizart") { nr = a == "bild" ? 1 : 3; neu() } }
    }

    private func bereich(_ z: Ziel) -> String? {
        switch z {
        case let .thema(id): inhalte.bereich(von: id)?.id
        case let .artikel(n): archiv?.bereich(von: n)
        default: nil
        }
    }

    private func rubrik(_ z: Ziel) -> [String] {
        if case let .artikel(n) = z, let archiv { [archiv.rubriken[archiv.koepfe[n].rubrik].titel] } else { [] }
    }

    private func fertig(_ gut: Bool, _ p: Int) {
        guard ergebnis == nil else { return }
        withAnimation(.snappy) { ergebnis = gut; punkte += p }
        nr += 1
        if gut { richtig += 1 }
        reihe = gut ? reihe + 1 : 0
        rekord = max(rekord, reihe)
        // Eigene Themen zählen ihre Punkte selbst.
        if let t = runde?.thema { modell.stand.thema(t, richtig: gut) } else { modell.stand.verdient(p) }
    }

    private func neu() {
        ergebnis = nil
        var z = SystemRandomNumberGenerator()
        for _ in 0..<20 {
            guard let r = ziehe(&z) else { return }
            if gesehen.insert(r.titel).inserted { runde = r; return }
        }
        gesehen = []
    }

    private func ziehe(_ z: inout SystemRandomNumberGenerator) -> Runde? {
        switch nr % 4 {
        case 1: if let f = archiv?.bilderfrage(zufall: &z) { return .init(art: .bild(f.seite, f.schritt), ziel: .artikel(f.seite.nr), titel: f.seite.titel, thema: nil) }
        case 2: if let f = archiv?.frage(zufall: &z) { return .init(art: .auswahl(f.schritt), ziel: .artikel(f.seite.nr), titel: f.seite.titel, thema: nil) }
        case 3: if let f = archiv?.schaetzfrage(zufall: &z) { return .init(art: .schaetzen(f), ziel: .artikel(f.nr), titel: f.titel, thema: nil) }
        default: break
        }
        return inhalte.themen.randomElement(using: &z).map { .init(art: .auswahl($0.aufgabe), ziel: .thema($0.id), titel: $0.titel, thema: $0.id) }
    }
}

/// Regler zum Schätzen. Je näher dran, desto mehr Punkte.
struct SchaetzAnsicht: View {
    let frage: Schaetzfrage
    let fertig: (Int) -> Void
    @State private var tipp: Double
    @State private var offen = false

    init(frage: Schaetzfrage, fertig: @escaping (Int) -> Void) {
        self.frage = frage
        self.fertig = fertig
        _tipp = State(initialValue: (frage.von + frage.bis) / 2)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 4) {
                Text(frage.liste).font(.saira(.subheadline)).foregroundStyle(Farbe.leise)
                Text(frage.titel).font(.saira(.title2, fett: true))
                Text("Was schätzt du?")
            }
            Text(frage.text(frage.gerundet(tipp))).font(.saira(.largeTitle, fett: true)).monospacedDigit().contentTransition(.numericText())
            Slider(value: $tipp, in: frage.von...max(frage.bis, frage.von + 0.001)).tint(Farbe.slimely).disabled(offen)
                .accessibilityLabel("Schätzung").accessibilityValue(frage.text(frage.gerundet(tipp)))
            if offen {
                let p = frage.punkte(frage.gerundet(tipp))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Es sind \(frage.text(frage.wert)).").font(.saira(.title3, fett: true))
                    Text(p == 10 ? "Fast genau. 10 Punkte." : p >= 5 ? "Nah dran. \(p) Punkte." : p > 0 ? "Ein Stück daneben. \(p) Punkte." : "Weit daneben, aber jetzt weißt du es.").foregroundStyle(Farbe.leise)
                }
            } else {
                Button("Festlegen") { withAnimation { offen = true }; fertig(frage.punkte(frage.gerundet(tipp))) }.buttonStyle(HauptKnopf())
            }
        }
    }
}

struct SprungspielAnsicht: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell
    @State private var spiel: Sprungspiel?

    private func name(_ id: String) -> String { inhalte.thema(id)?.titel ?? id }
    private func neu() {
        var z = SystemRandomNumberGenerator()
        spiel = Sprungspiel.neu(inhalte, zufall: &z)
    }

    var body: some View {
        ScrollView {
            if let s = spiel, let hier = s.weg.last {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Komm von \(name(s.start)) zu \(name(s.ziel))").font(.saira(.title2, fett: true))
                    Text("Der kürzeste Weg braucht \(s.bester) Sprünge. Du hast \(s.spruenge) gemacht.").foregroundStyle(Farbe.leise)
                    if s.weg.count > 1 { Text(s.weg.map(name).joined(separator: " › ")).font(.saira(.footnote)).foregroundStyle(Farbe.leise) }
                    if s.geschafft {
                        Slimely(name: "s01").frame(maxWidth: .infinity).frame(height: 160)
                        Text(s.spruenge == s.bester ? "Kürzer geht es nicht." : "Angekommen in \(s.spruenge) Sprüngen.").font(.saira(.title3, fett: true))
                        Button("Neue Runde") { neu() }.buttonStyle(HauptKnopf())
                    } else {
                        Text(name(hier)).font(.saira(.title3, fett: true))
                        VStack(spacing: 0) {
                            ForEach(inhalte.netz.nachbarn(hier), id: \.id) { n in
                                Button { springe(n.id) } label: { Zeile(titel: name(n.id), unten: n.satz, slimely: inhalte.bereich(von: n.id)?.slimely) }
                                Divider()
                            }
                        }
                        HStack {
                            Button("Einen zurück") { spiel?.zurueck() }.disabled(s.weg.count < 2)
                            Spacer()
                            Button("Andere Aufgabe") { neu() }
                        }
                        .frame(minHeight: 44).foregroundStyle(Farbe.leise)
                    }
                }
                .padding(24)
            }
        }
        .background(Farbe.grund)
        .navigationTitle("Sprungspiel").navigationBarTitleDisplayMode(.inline)
        .onAppear { if spiel == nil { neu() } }
    }

    private func springe(_ id: String) {
        spiel?.springe(zu: id, netz: inhalte.netz)
        if spiel?.geschafft == true { modell.stand.spielGewonnen() }
    }
}
