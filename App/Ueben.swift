import SmartlyCore
import SwiftUI

struct UebenAnsicht: View {
    @Environment(AppModell.self) private var modell

    var body: some View {
        let n = modell.stand.faellig().count
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    NavigationLink(value: Ziel.quiz) { Zeile(titel: "Quiz über alles", unten: "Endlos Fragen aus jedem Bereich", slimely: "s01") }
                    Divider()
                    NavigationLink(value: Ziel.mythen) { Zeile(titel: "Mythos oder wahr", unten: "Wischen, dann kommt die Auflösung", slimely: "s02") }
                    Divider()
                    NavigationLink(value: Ziel.debatten) { Zeile(titel: "Debattieren", unten: "Such dir eine Seite aus, Slimely nimmt die andere", slimely: "reden") }
                    Divider()
                    NavigationLink(value: Ziel.sprungspiel) { Zeile(titel: "Sprungspiel", unten: "Von einem Thema zum anderen, mit möglichst wenigen Denksprüngen", slimely: "weltall") }
                    Divider()
                    NavigationLink(value: Ziel.schach) { Zeile(titel: "Schach gegen Slimely", unten: "Drei Stufen, mit Zugvorschlag und Zurücknehmen", slimely: "s03") }
                    Divider()
                    NavigationLink(value: Ziel.modelle) { Zeile(titel: "Zum Drehen", unten: "Autos, Flugzeuge, Panzer, Herz und mehr in 3D", slimely: "s01") }
                    Divider()
                    NavigationLink(value: Ziel.partien) { Zeile(titel: "Schach nachspielen", unten: "Eröffnungen und die Opernpartie", slimely: "s03") }
                    Divider()
                    NavigationLink(value: Ziel.katalog("strategien")) { Zeile(titel: "Strategien", unten: "Catan, Monopoly, Schach, Debatte und mehr", slimely: "s03") }
                    Divider()
                    NavigationLink(value: Ziel.wochenquiz) { Zeile(titel: "Wochenquiz", unten: "Zehn Fragen, jede Woche neu", slimely: "s00") }
                    if n > 0 {
                        Divider()
                        NavigationLink(value: Ziel.wiederholen) { Zeile(titel: "Auffrischen", unten: n == 1 ? "1 Frage von früher" : "\(n) Fragen von früher", slimely: "s04") }
                    }
                }
                .padding(.horizontal, 24)
            }
            .background(.white)
            .navigationTitle("Spielen")
            .mitZielen()
        }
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
        .frame(maxWidth: .infinity, maxHeight: .infinity).background(.white)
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
        .background(.white)
        .navigationTitle("Wochenquiz").navigationBarTitleDisplayMode(.inline)
        .onAppear { if fragen.isEmpty { fragen = inhalte.wochenquiz(.now, fertig: modell.stand.fertig) } }
    }
}

/// Endloses Quiz: abwechselnd eine eigene Frage und eine aus dem großen Verzeichnis
struct Allesquiz: View {
    private struct Runde { let schritt: Schritt, ziel: Ziel, titel: String, thema: String? }
    @Environment(\.inhalte) private var inhalte
    @Environment(\.archiv) private var archiv
    @Environment(AppModell.self) private var modell
    @AppStorage("quizRekord") private var rekord = 0
    @State private var runde: Runde?
    @State private var nr = 0
    @State private var richtig = 0
    @State private var reihe = 0
    @State private var beantwortet = false
    @State private var gesehen: Set<String> = []

    var body: some View {
        ScrollView {
            if let r = runde {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Text(nr == 0 ? "Frage 1" : "\(richtig) von \(nr) richtig")
                        Spacer()
                        Text(reihe > 1 ? "\(reihe) in Folge" : rekord > 1 ? "Rekord: \(rekord) in Folge" : "")
                    }
                    .font(.saira(.subheadline)).monospacedDigit().foregroundStyle(Farbe.leise)
                    SchrittAnsicht(schritt: r.schritt) { gut in
                        guard !beantwortet else { return }
                        beantwortet = true
                        nr += 1
                        richtig += gut ? 1 : 0
                        reihe = gut ? reihe + 1 : 0
                        rekord = max(rekord, reihe)
                        if let t = r.thema { modell.stand.thema(t, richtig: gut) }
                    }
                    .id(r.titel)
                    if beantwortet { NavigationLink(value: r.ziel) { Zeile(titel: r.titel, unten: "Nachlesen") } }
                }
                .padding(24)
            }
        }
        .background(.white)
        .navigationTitle("Quiz über alles").navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            if beantwortet { Button("Nächste Frage") { neu() }.buttonStyle(HauptKnopf()).padding(.horizontal, 24).padding(.bottom, 8) }
        }
        .onAppear { if runde == nil { neu() } }
    }

    private func neu() {
        beantwortet = false
        var z = SystemRandomNumberGenerator()
        for _ in 0..<20 {
            let r: Runde
            if nr % 2 == 1, let f = archiv?.frage(zufall: &z) { r = .init(schritt: f.schritt, ziel: .artikel(f.seite.nr), titel: f.seite.titel, thema: nil) }
            else if let t = inhalte.themen.randomElement() { r = .init(schritt: t.aufgabe, ziel: .thema(t.id), titel: t.titel, thema: t.id) }
            else { return }
            if gesehen.insert(r.titel).inserted { runde = r; return }
        }
        gesehen = []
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
        .background(.white)
        .navigationTitle("Sprungspiel").navigationBarTitleDisplayMode(.inline)
        .onAppear { if spiel == nil { neu() } }
    }

    private func springe(_ id: String) {
        spiel?.springe(zu: id, netz: inhalte.netz)
        if spiel?.geschafft == true { modell.stand.spielGewonnen() }
    }
}
