import FoundationModels
import SmartlyCore
import SwiftUI

/// Lokale KI von Apple. Läuft auf dem iPhone, ohne Netz und ohne Kosten.
/// Sie formuliert nur das vorbereitete Argument. Klappt das nicht, kommt das Argument im Original.
enum LokaleKI {
    static var bereit: Bool {
        let m = SystemLanguageModel.default
        return m.isAvailable && m.supportsLocale(Locale(identifier: "de_DE"))
    }

    static func antwort(_ runde: Debattenrunde, argument: Debatte.Argument) async -> String {
        guard bereit else { return runde.ohneKI(argument) }
        do {
            // Themen wie Krieg oder Kriminalität lösen sonst den Filter aus, obwohl nur geprüfter Text umformuliert wird.
            let sitzung = LanguageModelSession(
                model: SystemLanguageModel(guardrails: .permissiveContentTransformations),
                instructions: Debattentext.anweisung(runde.debatte, seite: runde.gegnerseite))
            let a = try await sitzung.respond(
                to: Debattentext.eingabe(runde, argument: argument),
                options: GenerationOptions(temperature: 0.6, maximumResponseTokens: Debattentext.maxAntwortToken))
            let text = a.content.trimmingCharacters(in: .whitespacesAndNewlines)
            return text.isEmpty ? runde.ohneKI(argument) : text
        } catch {
            return runde.ohneKI(argument)
        }
    }
}

struct DebattenListe: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(inhalte.debatten) { d in
                        NavigationLink(value: Ziel.debatte(d.id)) {
                            Zeile(titel: d.frage, unten: inhalte.bereich(von: d.thema)?.titel, slimely: inhalte.bereich(von: d.thema)?.slimely,
                                  fertig: modell.stand.debattiert.contains(d.id))
                        }
                        Divider()
                    }
                }
                .padding(.horizontal, 24)
            }
            .background(.white)
            .navigationTitle("Debatten")
            .mitZielen()
        }
    }
}

struct DebattenStart: View {
    let id: String
    @Environment(\.inhalte) private var inhalte
    @State private var seite: Haltung?

    var body: some View {
        if let d = inhalte.debatten.first(where: { $0.id == id }) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text(d.frage).font(.saira(.title, fett: true))
                    Text(d.worum)
                    Text("Such dir eine Seite aus. Slimely übernimmt die andere, egal was du wirklich denkst.").foregroundStyle(Farbe.leise)
                    ForEach(Haltung.allCases, id: \.self) { s in Button(s.name) { seite = s }.buttonStyle(HauptKnopf()) }
                    if !LokaleKI.bereit {
                        Text("Die lokale KI ist gerade nicht verfügbar. Du bekommst die vorbereiteten Gegenargumente im Original.")
                            .font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                    }
                    if let t = inhalte.thema(d.thema) { NavigationLink(value: Ziel.thema(t.id)) { Zeile(titel: "Erst nachlesen: \(t.titel)") } }
                    Text("Stand: \(d.stand)").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                    QuellenZeile(quellen: d.quellen)
                }
                .padding(24)
            }
            .background(.white)
            .navigationTitle("Debattieren").navigationBarTitleDisplayMode(.inline)
            .navigationDestination(item: $seite) { DebattenAnsicht(debatte: d, seite: $0) }
        }
    }
}

struct DebattenAnsicht: View {
    @Environment(AppModell.self) private var modell
    @State private var runde: Debattenrunde
    @State private var eingabe = ""
    @State private var denkt = false
    @State private var grundlage: [Int: Debatte.Argument] = [:]
    @FocusState private var schreibt: Bool

    init(debatte: Debatte, seite: Haltung) {
        _runde = State(initialValue: Debattenrunde(debatte: debatte, ich: seite))
    }

    private var bereit: Bool { !denkt && !eingabe.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                Text("Du bist \(runde.ich == .pro ? "dafür" : "dagegen"). Fang an.").foregroundStyle(Farbe.leise)
                ForEach(runde.verlauf) { b in blase(b) }
                if denkt { ProgressView().accessibilityLabel("Slimely überlegt") }
                if runde.zuEnde { auswertung }
            }
            .padding(20)
        }
        .defaultScrollAnchor(.bottom)
        .background(.white)
        .navigationTitle(runde.debatte.frage).navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Menu("Tipp", systemImage: "lightbulb") {
                ForEach(runde.tipps) { t in Button(t.punkt) { eingabe = t.text; schreibt = true } }
                if runde.tipps.isEmpty { Text("Du hast alles angesprochen") }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if !runde.zuEnde {
                HStack(alignment: .bottom, spacing: 8) {
                    TextField("Dein Argument", text: $eingabe, axis: .vertical).lineLimit(1...5).focused($schreibt)
                        .padding(12).frame(minHeight: 48).background(Farbe.flaeche, in: .rect(cornerRadius: 24))
                    Button { senden() } label: {
                        Image(systemName: "arrow.up").frame(width: 48, height: 48).foregroundStyle(.white)
                            .background(Farbe.text.opacity(bereit ? 1 : 0.35), in: .circle)
                    }
                    .disabled(!bereit).accessibilityLabel("Senden")
                }
                .padding(12).background(.white)
            }
        }
    }

    @ViewBuilder private func blase(_ b: Beitrag) -> some View {
        if b.wer == .ich {
            Text(b.text).padding(14).foregroundStyle(.white).background(Farbe.text, in: .rect(cornerRadius: 18))
                .frame(maxWidth: .infinity, alignment: .trailing).padding(.leading, 48)
        } else {
            HStack(alignment: .top, spacing: 8) {
                Slimely(name: "reden").frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 6) {
                    Text(b.text)
                    if let a = grundlage[b.id], b.text != runde.ohneKI(a) {
                        DisclosureGroup("Worauf das beruht") { Text(runde.ohneKI(a)).frame(maxWidth: .infinity, alignment: .leading) }
                            .font(.saira(.footnote)).tint(Farbe.leise)
                    }
                }
                .padding(14).background(Farbe.flaeche, in: .rect(cornerRadius: 18))
            }
            .padding(.trailing, 24)
        }
    }

    private var auswertung: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Das war Slimelys letztes Argument").font(.saira(.title3, fett: true))
            if !runde.tipps.isEmpty {
                Text("Das hättest du noch bringen können:")
                ForEach(runde.tipps) { Text("\($0.punkt): \($0.text)").foregroundStyle(Farbe.leise) }
            }
            if !runde.debatte.fakten.isEmpty {
                Text("Fakten zum Nachlesen").font(.saira(.body, fett: true))
                ForEach(runde.debatte.fakten, id: \.self) { Text($0) }
            }
            QuellenZeile(quellen: runde.debatte.quellen)
            Button("Seiten tauschen") {
                runde = Debattenrunde(debatte: runde.debatte, ich: runde.ich.andere)
                grundlage = [:]
            }
            .buttonStyle(HauptKnopf())
        }
    }

    private func senden() {
        guard bereit else { return }
        runde.sage(eingabe.trimmingCharacters(in: .whitespacesAndNewlines))
        eingabe = ""
        guard let argument = runde.naechstes() else { return }
        denkt = true
        Task {
            let text = await LokaleKI.antwort(runde, argument: argument)
            grundlage[runde.verlauf.count] = argument
            runde.antwortet(text, mit: argument)
            denkt = false
            if runde.zuEnde { modell.stand.debatteFertig(runde.debatte.id) }
        }
    }
}
