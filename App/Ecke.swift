import FoundationModels
import SmartlyCore
import SwiftUI

extension LokaleKI {
    static func ecke(_ g: Eckgespraech) async -> String? {
        guard bereit else { return nil }
        let s = LanguageModelSession(model: SystemLanguageModel(guardrails: .permissiveContentTransformations), instructions: g.anweisung)
        let a = try? await s.respond(to: g.eingabe, options: GenerationOptions(temperature: 0.5, maximumResponseTokens: Eckgespraech.maxAntwortToken))
        let t = a?.content.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return t.isEmpty || Debattentext.erfindetZahlen(t, erlaubt: g.anweisung + g.eingabe) ? nil : t
    }
}

/// Slimely sitzt klein in der Ecke jeder Seite. Antippen öffnet das Gespräch.
struct SlimelyEcke: View {
    let wissen: Seitenwissen
    var bereich: String?
    var titel: [String] = []
    @Environment(Hoerer.self) private var hoerer
    @State private var offen = UserDefaults.standard.bool(forKey: "ecke")

    var body: some View {
        Button { offen = true } label: {
            Bereichsslimely(bereich: bereich, titel: titel, leben: .wach).allowsHitTesting(false).padding(5).frame(width: 60, height: 60)
                .background(Farbe.grund, in: .circle).contentShape(.circle)
                .overlay { Circle().stroke(Farbe.linie, lineWidth: 1) }
                .shadow(color: .black.opacity(0.1), radius: 10, y: 3)
        }
        .accessibilityLabel("Mit Slimely über \(wissen.titel) reden")
        .padding(.trailing, 16).padding(.bottom, hoerer.titel == nil || !hoerer.zeigtLeiste ? 14 : 78)
        .sheet(isPresented: $offen) {
            EckAnsicht(wissen: wissen).presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
        }
    }
}

struct EckAnsicht: View {
    @State private var gespraech: Eckgespraech
    @State private var eingabe = ""
    @State private var denkt = false
    @State private var rede = Rede()
    @State private var offen = true
    @Environment(\.inhalte) private var inhalte
    @FocusState private var schreibt: Bool

    init(wissen: Seitenwissen) {
        let m = Eckmodus(rawValue: UserDefaults.standard.string(forKey: "eckmodus") ?? "") ?? .frage
        _gespraech = State(initialValue: .init(wissen: wissen, modus: m))
    }

    private var vorschlaege: [String] {
        gespraech.modus == .frage ? ["Was ist das Wichtigste daran?", "Was ist umstritten?", "Warum ist das bekannt?"]
            : ["Ich finde das gut", "Ich sehe das kritisch", "Überzeug mich vom Gegenteil"]
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Slimely(name: gespraech.modus == .frage ? "s00" : "reden").frame(width: 48, height: 48)
                Picker("Modus", selection: $gespraech.modus) { ForEach(Eckmodus.allCases, id: \.self) { Text($0.name).tag($0) } }.pickerStyle(.segmented)
            }
            .padding(.horizontal, 20).padding(.top, 24).padding(.bottom, 12)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(gespraech.modus == .frage ? "Frag mich etwas zu „\(gespraech.wissen.titel)“. Ich antworte aus dem, was auf der Seite steht."
                         : "Sag, wie du dazu stehst. Ich halte dagegen, auch bei schwierigen Themen.")
                        .foregroundStyle(Farbe.leise)
                    if gespraech.verlauf.isEmpty {
                        ForEach(vorschlaege, id: \.self) { v in
                            Button(v) { sende(v) }.font(.saira(.subheadline, fett: true)).padding(.horizontal, 14).frame(minHeight: 44).background(Farbe.flaeche, in: .capsule)
                        }
                    }
                    ForEach(gespraech.verlauf) { s in
                        Text(s.text).padding(14).foregroundStyle(s.vonMir ? Farbe.grund : Farbe.text)
                            .background(s.vonMir ? Farbe.text : Farbe.flaeche, in: .rect(cornerRadius: 18))
                            .frame(maxWidth: .infinity, alignment: s.vonMir ? .trailing : .leading)
                            .padding(s.vonMir ? .leading : .trailing, 36)
                    }
                    if denkt { ProgressView().accessibilityLabel("Slimely überlegt") }
                    if !LokaleKI.bereit {
                        Text("Die lokale KI ist gerade nicht verfügbar. Ich zeige dir die passenden Stellen im Wortlaut.").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 12)
            }
            .defaultScrollAnchor(gespraech.verlauf.isEmpty ? .top : .bottom)
            Redeleiste(platzhalter: gespraech.modus == .frage ? "Deine Frage" : "Deine Meinung", eingabe: $eingabe, gesperrt: denkt, rede: rede, fokus: $schreibt, senden: sende)
        }
        .font(.saira(.body)).foregroundStyle(Farbe.text).background(Farbe.grund)
        .onDisappear { offen = false; rede.beende() }
        .onAppear { rede.gesagt = { sende($0) } }
        .task { if let f = UserDefaults.standard.string(forKey: "eckfrage"), gespraech.verlauf.isEmpty { sende(f) } }
    }

    private func sende(_ t: String) {
        let s = t.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty, !denkt else { return }
        gespraech.sage(s)
        eingabe = ""
        denkt = true
        rede.ueberlegt()
        Task {
            let a = await LokaleKI.ecke(gespraech)
            let text = a ?? gespraech.ohneKI()
            gespraech.antwortet(text)
            denkt = false
            if offen { rede.antworte(text, aussprache: inhalte.aussprache) }
        }
    }
}
