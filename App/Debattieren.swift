import FoundationModels
import SmartlyCore
import SwiftUI

/// Lokale KI von Apple. Läuft auf dem iPhone, ohne Netz und ohne Kosten.
/// Sie formuliert nur, was vorbereitet ist. Klappt das nicht oder nennt sie fremde Zahlen, kommt der vorbereitete Text.
enum LokaleKI {
    static var bereit: Bool {
        let m = SystemLanguageModel.default
        return m.isAvailable && m.supportsLocale(Locale(identifier: "de_DE"))
    }

    static func antwort(_ runde: Debattenrunde, zug: Zug, hintergrund: [String] = []) async -> String {
        guard bereit else { return runde.rede(zug) }
        do {
            // Themen wie Krieg oder Kriminalität lösen sonst den Filter aus, obwohl nur geprüfter Text umformuliert wird.
            let anweisung = Debattentext.anweisung(runde.debatte, seite: runde.gegnerseite, haerte: runde.haerte)
            let sitzung = LanguageModelSession(
                model: SystemLanguageModel(guardrails: .permissiveContentTransformations),
                instructions: anweisung)
            let eingabe = Debattentext.eingabe(runde, zug: zug, hintergrund: hintergrund)
            let a = try await sitzung.respond(
                to: eingabe,
                options: GenerationOptions(temperature: 0.6, maximumResponseTokens: Debattentext.maxAntwortToken))
            let text = a.content.trimmingCharacters(in: .whitespacesAndNewlines)
            let schonGesagt = runde.verlauf.contains { $0.wer == .slimely && $0.text == text }
            return text.isEmpty || schonGesagt || Debattentext.erfindetZahlen(text, erlaubt: anweisung + eingabe) ? runde.rede(zug) : text
        } catch {
            return runde.rede(zug)
        }
    }
}

struct DebattenListe: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell

    var body: some View {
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
            .background(Farbe.grund)
            .navigationTitle("Debattieren").navigationBarTitleDisplayMode(.inline)
    }
}

struct DebattenStart: View {
    let id: String
    @Environment(\.inhalte) private var inhalte
    @State private var seite: Haltung? = Haltung(rawValue: UserDefaults.standard.string(forKey: "debattenseite") ?? "")
    @AppStorage("haerte") private var haerte = Haerte.normal

    var body: some View {
        if let d = inhalte.debatten.first(where: { $0.id == id }) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text(d.frage).font(.saira(.title, fett: true))
                    Text(d.worum)
                    Text("Such dir eine Seite aus. Slimely übernimmt die andere, egal was du wirklich denkst.").foregroundStyle(Farbe.leise)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("So hart hält Slimely dagegen").font(.saira(.subheadline)).foregroundStyle(Farbe.leise)
                        Picker("Härte", selection: $haerte) { ForEach(Haerte.allCases, id: \.self) { Text($0.name).tag($0) } }.pickerStyle(.segmented)
                    }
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
            .background(Farbe.grund)
            .navigationTitle("Debattieren").navigationBarTitleDisplayMode(.inline)
            .navigationDestination(item: $seite) { DebattenAnsicht(debatte: d, seite: $0, haerte: haerte) }
        }
    }
}

struct DebattenAnsicht: View {
    @Environment(AppModell.self) private var modell
    @Environment(\.inhalte) private var inhalte
    @Environment(\.archiv) private var archiv
    @State private var runde: Debattenrunde
    @State private var eingabe = ""
    @State private var denkt = false
    @State private var grundlage: [Int: Debatte.Argument] = [:]
    @State private var rede = Rede()
    /// Steigt bei jedem Neustart, damit eine späte Antwort nicht in der nächsten Debatte landet.
    @State private var durchgang = 0
    @FocusState private var schreibt: Bool

    init(debatte: Debatte, seite: Haltung, haerte: Haerte) {
        _runde = State(initialValue: Debattenrunde(debatte: debatte, ich: seite, haerte: haerte))
    }

    var body: some View {
        ScrollViewReader { leser in
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(runde.debatte.frage).font(.saira(.title2, fett: true)).accessibilityAddTraits(.isHeader)
                Text("Du bist \(runde.ich == .pro ? "dafür" : "dagegen"). Tipp aufs Mikrofon und red los, oder schreib.").foregroundStyle(Farbe.leise)
                ForEach(runde.verlauf) { b in blase(b) }
                if denkt { ProgressView().accessibilityLabel("Slimely überlegt") }
                if runde.beendet { auswertung.id("auswertung") }
            }
            .padding(20)
        }
        .defaultScrollAnchor(runde.verlauf.isEmpty ? .top : .bottom)
        .onChange(of: runde.beendet) { _, b in
            guard b else { return }
            Task { try? await Task.sleep(for: .milliseconds(150)); leser.scrollTo("auswertung", anchor: .top) }
        }
        }
        .background(Farbe.grund)
        .navigationTitle(runde.ich.name).navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !runde.beendet {
                Menu("Tipp", systemImage: "lightbulb") {
                    ForEach(runde.tipps) { t in Button(t.punkt) { rede.beende(); eingabe = t.text; schreibt = true } }
                    if runde.tipps.isEmpty { Text("Du hast alles angesprochen") }
                }
                Button("Beenden") { schluss() }.disabled(runde.verlauf.isEmpty)
            }
        }
        .safeAreaInset(edge: .bottom) {
            if !runde.beendet {
                Redeleiste(platzhalter: "Dein Argument", eingabe: $eingabe, gesperrt: denkt, rede: rede, fokus: $schreibt, senden: senden)
            }
        }
        .onAppear { rede.gesagt = { senden($0) } }
        .onDisappear { rede.beende() }
        .task { await probe() }
    }

    @ViewBuilder private func blase(_ b: Beitrag) -> some View {
        if b.wer == .ich {
            Text(b.text).padding(14).foregroundStyle(Farbe.grund).background(Farbe.text, in: .rect(cornerRadius: 18))
                .frame(maxWidth: .infinity, alignment: .trailing).padding(.leading, 48)
        } else {
            HStack(alignment: .top, spacing: 8) {
                Slimely(name: "reden").frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 6) {
                    Text(b.text)
                    if let a = grundlage[b.id], !b.text.contains(a.text) {
                        DisclosureGroup("Worauf das beruht") { Text(a.text).frame(maxWidth: .infinity, alignment: .leading) }
                            .font(.saira(.footnote)).tint(Farbe.leise)
                    }
                }
                .padding(14).background(Farbe.flaeche, in: .rect(cornerRadius: 18))
            }
            .padding(.trailing, 24)
        }
    }

    private var auswertung: some View {
        let a = runde.auswertung
        return VStack(alignment: .leading, spacing: 16) {
            Text("So lief es").font(.saira(.title2, fett: true)).accessibilityAddTraits(.isHeader)
            ForEach(a.punkte, id: \.self) { p in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Image(systemName: p.gut ? "checkmark" : "arrow.up.right").foregroundStyle(p.gut ? Farbe.richtig : Farbe.leise).frame(width: 20)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(p.titel).font(.saira(.body, fett: true))
                        Text(p.text).foregroundStyle(Farbe.leise)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let s = a.staerkster {
                Text("Dein stärkster Beitrag").font(.saira(.body, fett: true))
                Text(s).padding(.leading, 16).overlay(alignment: .leading) { Rectangle().fill(Farbe.slimely).frame(width: 2) }
            }
            Text("Fürs nächste Mal").font(.saira(.body, fett: true))
            Text(a.tipp)
            if !a.gefehlt.isEmpty {
                Text("Das hättest du noch bringen können").font(.saira(.body, fett: true))
                ForEach(a.gefehlt) { Text("\($0.punkt): \($0.text)").foregroundStyle(Farbe.leise) }
            }
            if !runde.debatte.fakten.isEmpty {
                Text("Fakten zum Nachlesen").font(.saira(.body, fett: true))
                ForEach(runde.debatte.fakten, id: \.self) { Text($0) }
            }
            QuellenZeile(quellen: runde.debatte.quellen)
            Button("Seiten tauschen") { neu(runde.ich.andere) }.buttonStyle(HauptKnopf())
            Button("Noch mal von dieser Seite") { neu(runde.ich) }.frame(maxWidth: .infinity, minHeight: 44).foregroundStyle(Farbe.text)
        }
        .padding(.top, 8)
    }

    private func neu(_ seite: Haltung) {
        durchgang += 1
        denkt = false
        runde = Debattenrunde(debatte: runde.debatte, ich: seite, haerte: runde.haerte)
        grundlage = [:]
    }

    private func schluss() {
        durchgang += 1
        rede.beende()
        denkt = false
        runde.beende()
        if runde.benutzt.count > 1 { modell.stand.debatteFertig(runde.debatte.id) }
    }

    private func senden(_ t: String) {
        guard !denkt, !runde.beendet else { return }
        runde.sage(t)
        guard let zug = runde.naechsterZug() else { schluss(); return }
        denkt = true
        rede.ueberlegt()
        let d = durchgang
        Task {
            let r = runde
            let h = await Task.detached { [archiv] in r.hintergrund(archiv) }.value
            let text = await LokaleKI.antwort(runde, zug: zug, hintergrund: h)
            guard d == durchgang else { return }
            if case let .argument(a) = zug { grundlage[runde.verlauf.count] = a }
            runde.antwortet(text, zug: zug)
            denkt = false
            rede.antworte(text, aussprache: inhalte.aussprache)
        }
    }

    /// Für Bildschirmfotos: `-debattentext "Satz|Satz" -debattenschluss YES`
    private func probe() async {
        guard let t = UserDefaults.standard.string(forKey: "debattentext"), runde.verlauf.isEmpty else { return }
        for s in t.split(separator: "|") {
            senden(String(s))
            while denkt { try? await Task.sleep(for: .milliseconds(100)) }
        }
        if UserDefaults.standard.bool(forKey: "debattenschluss") { schluss() }
    }
}
