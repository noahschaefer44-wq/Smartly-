import AVFoundation
import SmartlyCore
import SwiftUI

struct MitredenListe: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell

    var body: some View {
        let gruppen = Dictionary(grouping: inhalte.schnellkurse, by: \.gruppe)
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                Text("Ein paar Minuten, dann kennst du die Sätze, die Wörter und die Fallen.").foregroundStyle(Farbe.leise)
                ForEach(gruppen.keys.sorted(), id: \.self) { g in
                    Block(titel: g) {
                        VStack(spacing: 0) {
                            ForEach(gruppen[g]!.sorted { $0.titel < $1.titel }) { k in
                                NavigationLink(value: Ziel.schnellkurs(k.id)) { Zeile(titel: k.titel, unten: k.worum, bereich: k.bereich, szene: k.szene, fertig: modell.stand.kurse.contains(k.id)) }
                                Divider()
                            }
                        }
                    }
                }
            }
            .padding(24)
        }
        .background(Farbe.grund)
        .navigationTitle("Mitreden")
    }
}

struct SchnellkursAnsicht: View {
    let id: String
    @Environment(\.inhalte) private var inhalte
    @Environment(\.archiv) private var archiv
    @Environment(AppModell.self) private var modell
    @AppStorage("kursdauer") private var dauer = Schnellkurs.Dauer.mittel
    @State private var karten: [Schnellkurs.Karte] = []
    @State private var nr = 0
    @State private var offen = false
    @State private var beantwortet = false
    @State private var stimme = Vorsager()

    private var farbe: Color { Farbe.bereich(inhalte.schnellkurse.first { $0.id == id }?.bereich) }

    var body: some View {
        if let k = inhalte.schnellkurse.first(where: { $0.id == id }) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if karten.isEmpty { start(k) } else if nr < karten.count { karte(k, karten[nr]) } else { ende(k) }
                }
                .padding(24)
            }
            .background(Farbe.grund)
            .navigationTitle(k.titel).navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) { knopf(k).padding(.horizontal, 24).padding(.bottom, 8) }
            .environment(\.akzent, farbe)
            .onAppear {
                modell.stand.besucht("m:" + k.id, k.titel)
                if UserDefaults.standard.bool(forKey: "kursstart") { beginne(k); nr = 3 }
            }
            .onDisappear { stimme.still() }
        }
    }

    private func start(_ k: Schnellkurs) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            Bereichsslimely(bereich: k.bereich, titel: [k.szene ?? k.titel], leben: .wach).frame(maxWidth: .infinity).frame(height: 190)
            Text(k.titel).font(.saira(.largeTitle, fett: true)).accessibilityAddTraits(.isHeader)
            Text(k.worum).font(.saira(.title3))
            VStack(alignment: .leading, spacing: 8) {
                Text("Wie viel Zeit hast du?").font(.saira(.subheadline)).foregroundStyle(Farbe.leise)
                Picker("Dauer", selection: $dauer) { ForEach(Schnellkurs.Dauer.allCases, id: \.self) { Text($0.name).tag($0) } }.pickerStyle(.segmented)
            }
        }
    }

    @ViewBuilder private func karte(_ k: Schnellkurs, _ x: Schnellkurs.Karte) -> some View {
        ProgressView(value: Double(nr), total: Double(karten.count)).tint(farbe).accessibilityLabel("Karte \(nr + 1) von \(karten.count)")
        switch x {
        case let .satz(s):
            oben("Das kannst du sagen")
            Text("„\(s.satz)“").font(.saira(.title, fett: true))
            Text(s.dahinter).font(.saira(.title3))
        case let .wort(w):
            oben("Dieses Wort sitzt")
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(w.wort).font(.saira(.largeTitle, fett: true))
                    Text(w.laut).font(.saira(.title3)).foregroundStyle(Farbe.leise)
                }
                Spacer()
                Button { stimme.sag(w.wort, w.sprache) } label: { Image(systemName: "speaker.wave.2.fill").font(.title3).frame(width: 56, height: 56).background(Farbe.flaeche, in: .circle) }
                    .accessibilityLabel("Aussprache anhören")
            }
            Text(w.heisst).font(.saira(.title3))
        case let .frage(f): aufdecken("Wenn dich jemand fragt", f)
        case let .patzer(f): aufdecken("Daran merkt man Ahnungslose", f)
        case let .test(s): SchrittAnsicht(schritt: s) { gut in beantwortet = true; if gut { modell.stand.verdient(5) } }.id(nr)
        }
    }

    private func oben(_ t: String) -> some View { Text(t).font(.saira(.subheadline)).foregroundStyle(Farbe.leise) }

    @ViewBuilder private func aufdecken(_ t: String, _ f: Schnellkurs.Frage) -> some View {
        oben(t)
        Text(f.frage).font(.saira(.title, fett: true))
        if offen { Text(f.antwort).font(.saira(.title3)).transition(.opacity) }
        else { Button("Antwort zeigen") { withAnimation { offen = true } }.font(.saira(.body, fett: true)).padding(.horizontal, 18).frame(minHeight: 48).background(Farbe.flaeche, in: .capsule) }
    }

    private func ende(_ k: Schnellkurs) -> some View {
        VStack(alignment: .leading, spacing: 24) {
            LebenderSlimely(stimmung: .happy).frame(maxWidth: .infinity).frame(height: 160)
            Text("Das nimmst du mit").font(.saira(.title, fett: true))
            ForEach(k.saetze.prefix(3), id: \.self) { Text("„\($0.satz)“").font(.saira(.title3)) }
            let mehr = k.mehr.compactMap { archiv?.kopf(titel: $0) }
            if !mehr.isEmpty { Block(titel: "Weiterlesen") { VStack(spacing: 0) { ForEach(mehr) { SeitenZeile(kopf: $0) } } } }
        }
    }

    @ViewBuilder private func knopf(_ k: Schnellkurs) -> some View {
        if karten.isEmpty { Button("Los geht's") { beginne(k) }.buttonStyle(HauptKnopf()) }
        else if nr < karten.count {
            HStack(spacing: 12) {
                if nr > 0 { Button { nr -= 1; offen = false; beantwortet = false } label: { Image(systemName: "chevron.left").frame(width: 56, height: 56).background(Farbe.flaeche, in: .circle) }.accessibilityLabel("Zurück") }
                Button("Weiter") {
                    nr += 1; offen = false; beantwortet = false
                    if nr == karten.count { modell.stand.kursFertig(k.id) }
                }
                .buttonStyle(HauptKnopf()).disabled(istTest && !beantwortet)
            }
        } else { Button("Noch mal, andere Fragen") { beginne(k) }.buttonStyle(HauptKnopf()) }
    }
    private var istTest: Bool { if nr < karten.count, case .test = karten[nr] { true } else { false } }

    private func beginne(_ k: Schnellkurs) {
        var z = SystemRandomNumberGenerator()
        karten = k.karten(dauer, zufall: &z)
        nr = 0; offen = false; beantwortet = false
    }
}

/// Spricht Fremdwörter mit der Stimme der jeweiligen Sprache.
@MainActor final class Vorsager {
    private let s = AVSpeechSynthesizer()
    func sag(_ t: String, _ sprache: String) {
        s.stopSpeaking(at: .immediate)
        let u = AVSpeechUtterance(string: t)
        u.voice = AVSpeechSynthesisVoice(language: sprache) ?? AVSpeechSynthesisVoice(language: "de-DE")
        u.rate = AVSpeechUtteranceDefaultSpeechRate * 0.85
        Task { await Tonsitzung.stelle(.vorlesen); s.speak(u) }
    }
    func still() { s.stopSpeaking(at: .immediate) }
}
