import SmartlyCore
import SwiftUI

struct LektionAnsicht: View {
    let vertiefung: Vertiefung
    let lektion: Lektion
    @Environment(AppModell.self) private var modell
    @Environment(\.dismiss) private var schliessen
    @State private var nr = 0
    @State private var geloest = false

    var body: some View {
        let schritt = lektion.schritte[nr]
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button { schliessen() } label: { Image(systemName: "xmark").frame(width: 44, height: 44) }
                    .accessibilityLabel("Lektion schließen")
                ProgressView(value: Double(nr + 1), total: Double(lektion.schritte.count)).tint(Farbe.slimely)
                    .accessibilityLabel("Schritt \(nr + 1) von \(lektion.schritte.count)")
                Spacer().frame(width: 28)
            }
            .padding(.horizontal, 12)
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    SchrittAnsicht(schritt: schritt) { richtig in
                        geloest = true
                        modell.stand.aufgabe(lektion: lektion.id, schritt: nr, richtig: richtig)
                    }
                    .id(nr)
                    if !schritt.istAufgabe || geloest { QuellenZeile(quellen: vertiefung.quellen(schritt.quellen)) }
                }
                .padding(24)
            }
            Button(nr + 1 == lektion.schritte.count ? "Fertig" : "Weiter") { weiter() }
                .buttonStyle(HauptKnopf())
                .disabled(schritt.istAufgabe && !geloest)
                .padding(.horizontal, 24).padding(.bottom, 8)
        }
        .background(Farbe.grund)
        .font(.saira(.body)).foregroundStyle(Farbe.text)
        .sensoryFeedback(.success, trigger: geloest) { _, neu in neu }
    }

    private func weiter() {
        if nr + 1 < lektion.schritte.count {
            nr += 1
            geloest = false
        } else {
            modell.stand.beendet(lektion: lektion.id)
            schliessen()
        }
    }
}

struct SchrittAnsicht: View {
    let schritt: Schritt
    @Environment(\.inhalte) private var inhalte
    let beantwortet: (Bool) -> Void

    init(schritt: Schritt, beantwortet: @escaping (Bool) -> Void) {
        self.schritt = schritt
        self.beantwortet = beantwortet
    }

    var body: some View {
        switch schritt.inhalt {
        case let .text(titel, text):
            ueberschrift(titel); Text(text).font(.saira(.title3))
        case let .modell(titel, text, winkel, teil):
            ueberschrift(titel)
            MotorAnsicht(start: winkel, startTeil: teil, namen: inhalte.motorTeile)
            Text(text)
        case let .karte(titel, text, faerbung, hervorheben):
            ueberschrift(titel)
            EuropaAnsicht(karte: inhalte.europa, faerbung: faerbung, hervorheben: Set(hervorheben))
            Text(text)
        case let .zeitstrahl(titel, ereignisse):
            ueberschrift(titel)
            ForEach(ereignisse, id: \.self) { e in
                HStack(alignment: .firstTextBaseline, spacing: 16) {
                    Text(e.jahr).font(.saira(.title3, fett: true)).monospacedDigit().frame(minWidth: 56, alignment: .leading)
                    Text(e.text)
                }
                .accessibilityElement(children: .combine)
                Divider()
            }
        case let .bild(titel, text, bild):
            ueberschrift(titel)
            if let ui = UIImage(named: bild) {
                Image(uiImage: ui).resizable().scaledToFit().clipShape(.rect(cornerRadius: 12)).accessibilityLabel(titel)
            }
            Text(text).font(.saira(.title3))
        case let .auswahl(frage, antworten, richtig, erklaerung):
            AuswahlAufgabe(frage: frage, antworten: antworten, richtig: richtig, erklaerung: erklaerung, fertig: beantwortet)
        case let .tippen(frage, land, erklaerung):
            TippAufgabe(frage: frage, land: land, erklaerung: erklaerung, karte: inhalte.europa, fertig: beantwortet)
        case let .reihenfolge(frage, richtig, erklaerung):
            ReihenfolgeAufgabe(frage: frage, richtig: richtig, erklaerung: erklaerung, fertig: beantwortet)
        }
    }

    private func ueberschrift(_ t: String) -> some View {
        Text(t).font(.saira(.title, fett: true)).accessibilityAddTraits(.isHeader)
    }
}

private struct Ergebnis: View {
    let richtig: Bool
    let text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(richtig ? "Stimmt" : "Nicht ganz", systemImage: richtig ? "checkmark" : "xmark")
                .font(.saira(.body, fett: true)).foregroundStyle(richtig ? Farbe.richtig : Farbe.falsch)
            Text(text)
        }
    }
}

private struct AuswahlAufgabe: View {
    let frage: String
    let antworten: [String]
    let richtig: Int
    let erklaerung: String
    let fertig: (Bool) -> Void
    @State private var ordnung: [Int] = []
    @State private var gewaehlt: Int?

    var body: some View {
        Text(frage).font(.saira(.title2, fett: true))
        ForEach(ordnung, id: \.self) { i in
            Button {
                gewaehlt = i
                fertig(i == richtig)
            } label: {
                HStack {
                    Text(antworten[i]).multilineTextAlignment(.leading)
                    Spacer()
                    if gewaehlt != nil, i == richtig { Image(systemName: "checkmark").foregroundStyle(Farbe.richtig).accessibilityLabel("richtig") }
                    if gewaehlt == i, i != richtig { Image(systemName: "xmark").foregroundStyle(Farbe.falsch).accessibilityLabel("falsch") }
                }
                .padding(16).frame(minHeight: 56)
                .background(Farbe.flaeche, in: .rect(cornerRadius: 14))
            }
            .disabled(gewaehlt != nil)
        }
        if let g = gewaehlt { Ergebnis(richtig: g == richtig, text: erklaerung) }
        else if ordnung.isEmpty { Color.clear.frame(height: 1).onAppear { ordnung = Array(antworten.indices).shuffled() } }
    }
}

private struct TippAufgabe: View {
    let frage: String
    let land: String
    let erklaerung: String
    let karte: Europakarte
    let fertig: (Bool) -> Void
    @State private var antwort: Bool?

    var body: some View {
        Text(frage).font(.saira(.title2, fett: true))
        EuropaAnsicht(karte: karte, faerbung: .keine, hervorheben: antwort == nil ? [] : [land], zeigtNamen: antwort != nil) { x, y in
            guard antwort == nil else { return }
            let r = karte.trifft(land, x: x, y: y)
            antwort = r
            fertig(r)
        }
        if let a = antwort { Ergebnis(richtig: a, text: erklaerung) }
    }
}

private struct ReihenfolgeAufgabe: View {
    let frage: String
    let richtig: [String]
    let erklaerung: String
    let fertig: (Bool) -> Void
    @State private var offen: [String] = []
    @State private var gelegt: [String] = []

    private var vorbei: Bool { gelegt.count == richtig.count }

    var body: some View {
        Text(frage).font(.saira(.title2, fett: true))
        Text("Tipp sie der Reihe nach an.").foregroundStyle(Farbe.leise)
        ForEach(Array(gelegt.enumerated()), id: \.element) { n, t in
            HStack {
                Text("\(n + 1)").font(.saira(.body, fett: true)).frame(width: 28)
                Text(t)
                Spacer()
                if vorbei {
                    Image(systemName: richtig[n] == t ? "checkmark" : "xmark")
                        .foregroundStyle(richtig[n] == t ? Farbe.richtig : Farbe.falsch)
                }
            }
            .frame(minHeight: 44)
        }
        ForEach(offen, id: \.self) { t in
            Button {
                offen.removeAll { $0 == t }
                gelegt.append(t)
                if vorbei { fertig(gelegt == richtig) }
            } label: {
                Text(t).frame(maxWidth: .infinity, minHeight: 56).background(Farbe.flaeche, in: .rect(cornerRadius: 14))
            }
        }
        if !vorbei, !gelegt.isEmpty {
            Button("Letztes zurück") { offen.append(gelegt.removeLast()) }.frame(minHeight: 44).foregroundStyle(Farbe.leise)
        }
        if vorbei { Ergebnis(richtig: gelegt == richtig, text: erklaerung) }
        Color.clear.frame(height: 0).onAppear { if offen.isEmpty, gelegt.isEmpty { offen = richtig.shuffled() } }
    }
}
