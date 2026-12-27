import Charts
import SmartlyCore
import SwiftUI

struct WerkzeugBlock: View {
    let werkzeug: Werkzeug
    let thema: Thema
    @Environment(\.inhalte) private var inhalte

    var body: some View {
        switch werkzeug {
        case .zinseszins: Block(titel: "Selbst ausprobieren") { ZinsRechner() }
        case .rendite: Block(titel: "Rendite ausrechnen") { RenditeRechner() }
        case .roulette: Block(titel: "1.000 Runden auf Rot") { RouletteVersuch() }
        case .ziegen: Block(titel: "1.000 Mal spielen") { ZiegenVersuch() }
        case .schneeball: Block(titel: "Lass es wachsen") { SchneeballVersuch() }
        case .europakarte: Block(titel: "Wer ist dabei?") { EuropaMitWahl(karte: inhalte.europa) }
        case .schach:
            Block(titel: "Nachspielen") {
                ForEach(inhalte.partien.filter { $0.thema == thema.id }) { p in
                    Text(p.titel).font(.saira(.body, fett: true))
                    PartieAnsicht(partie: p)
                }
            }
        case .motor: EmptyView()
        }
    }
}

private struct Regler: View {
    let titel: String
    let anzeige: String
    @Binding var wert: Double
    let bereich: ClosedRange<Double>
    let schritt: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack { Text(titel); Spacer(); Text(anzeige).font(.saira(.body, fett: true)).monospacedDigit() }
            Slider(value: $wert, in: bereich, step: schritt).tint(Farbe.text).accessibilityLabel(titel).accessibilityValue(anzeige)
        }
    }
}

private func euro(_ x: Double) -> String { x.formatted(.currency(code: "EUR").precision(.fractionLength(0)).locale(Locale(identifier: "de_DE"))) }
private func prozent(_ x: Double) -> String { x.formatted(.number.precision(.fractionLength(1)).locale(Locale(identifier: "de_DE"))) + " %" }

private struct ZinsRechner: View {
    @State private var rate = 100.0
    @State private var zins = 5.0
    @State private var jahre = 30.0

    var body: some View {
        let werte = Rechner.zinseszins(start: 0, rate: rate, prozent: zins, jahre: Int(jahre))
        VStack(alignment: .leading, spacing: 16) {
            Text(euro(werte.last ?? 0)).font(.saira(.largeTitle, fett: true)).monospacedDigit()
            Text("Davon selbst eingezahlt: \(euro(rate * 12 * jahre))").foregroundStyle(Farbe.leise)
            Chart(Array(werte.enumerated()), id: \.offset) { jahr, w in
                AreaMark(x: .value("Jahr", jahr), y: .value("Guthaben", w)).foregroundStyle(Farbe.slimely)
                AreaMark(x: .value("Jahr", jahr), y: .value("Eingezahlt", rate * 12 * Double(jahr)), stacking: .unstacked).foregroundStyle(Farbe.text)
            }
            .frame(height: 180)
            .accessibilityLabel("Guthaben über \(Int(jahre)) Jahre, blau Zinsen, dunkel Einzahlungen")
            Regler(titel: "Jeden Monat", anzeige: euro(rate), wert: $rate, bereich: 25...1000, schritt: 25)
            Regler(titel: "Zins im Jahr", anzeige: prozent(zins), wert: $zins, bereich: 0...10, schritt: 0.5)
            Regler(titel: "Jahre", anzeige: "\(Int(jahre))", wert: $jahre, bereich: 1...50, schritt: 1)
            Text("Rechenbeispiel ohne Steuern, Kosten und Inflation. Echte Renditen schwanken.").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
        }
    }
}

private struct RenditeRechner: View {
    @State private var preis = 300_000.0
    @State private var miete = 900.0
    @State private var neben = 10.0
    @State private var kosten = 150.0

    var body: some View {
        let r = Rechner.rendite(preis: preis, kaltmiete: miete, nebenkostenProzent: neben, kostenImMonat: kosten)
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 32) {
                VStack(alignment: .leading) { Text("Brutto").foregroundStyle(Farbe.leise); Text(prozent(r.brutto)).font(.saira(.title, fett: true)) }
                VStack(alignment: .leading) { Text("Netto").foregroundStyle(Farbe.leise); Text(prozent(r.netto)).font(.saira(.title, fett: true)) }
            }
            .monospacedDigit()
            Regler(titel: "Kaufpreis", anzeige: euro(preis), wert: $preis, bereich: 50_000...1_000_000, schritt: 10_000)
            Regler(titel: "Kaltmiete im Monat", anzeige: euro(miete), wert: $miete, bereich: 200...4_000, schritt: 50)
            Regler(titel: "Kaufnebenkosten", anzeige: prozent(neben), wert: $neben, bereich: 0...15, schritt: 0.5)
            Regler(titel: "Verwaltung und Instandhaltung", anzeige: euro(kosten), wert: $kosten, bereich: 0...600, schritt: 10)
            Text("Ohne Kreditzinsen, Leerstand und Steuern.").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
        }
    }
}

private struct RouletteVersuch: View {
    @State private var verlauf: [Int] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let ende = verlauf.last {
                Text(ende >= 0 ? "+\(ende) Euro" : "\(ende) Euro").font(.saira(.title, fett: true)).monospacedDigit()
                Chart(Array(verlauf.enumerated()).filter { $0.offset % 10 == 0 }, id: \.offset) { runde, stand in
                    LineMark(x: .value("Runde", runde), y: .value("Kontostand", stand)).foregroundStyle(Farbe.slimely)
                }
                .frame(height: 180).accessibilityLabel("Kontostand über 1.000 Runden, am Ende \(ende) Euro")
            }
            Text("Jede Runde ein Euro auf Rot. Im Schnitt fehlen am Ende rund 27 Euro, mit viel Streuung.")
            Button(verlauf.isEmpty ? "Starten" : "Nochmal") {
                var z = SystemRandomNumberGenerator()
                verlauf = Rechner.roulette(runden: 1_000, zufall: &z)
            }
            .buttonStyle(HauptKnopf())
        }
    }
}

private struct ZiegenVersuch: View {
    @State private var ergebnis: (wechseln: Int, bleiben: Int)?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let e = ergebnis {
                Regal(titel: "Wechseln gewinnt", wert: e.wechseln, farbe: Farbe.slimely)
                Regal(titel: "Bleiben gewinnt", wert: e.bleiben, farbe: Farbe.text)
            }
            Button(ergebnis == nil ? "Starten" : "Nochmal") {
                var z = SystemRandomNumberGenerator()
                ergebnis = Rechner.ziegen(runden: 1_000, zufall: &z)
            }
            .buttonStyle(HauptKnopf())
        }
    }

    private struct Regal: View {
        let titel: String
        let wert: Int
        let farbe: Color
        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                HStack { Text(titel); Spacer(); Text("\(wert) Mal").monospacedDigit() }
                ProgressView(value: Double(wert), total: 1_000).tint(farbe)
            }
            .accessibilityElement(children: .combine)
        }
    }
}

private struct SchneeballVersuch: View {
    @State private var wirbt = 6.0
    @State private var runden = 5.0

    var body: some View {
        let n = Rechner.schneeball(wirbt: Int(wirbt), runden: Int(runden)).last ?? 0
        VStack(alignment: .leading, spacing: 16) {
            Text("\(n.formatted(.number.locale(Locale(identifier: "de_DE")))) neue Leute nötig").font(.saira(.title2, fett: true)).monospacedDigit()
            Text(n > 8_300_000_000 ? "Mehr, als es Menschen auf der Welt gibt." : n > 83_000_000 ? "Mehr, als in Deutschland leben." : "Noch geht es auf. Schieb weiter.")
            Regler(titel: "Jeder wirbt", anzeige: "\(Int(wirbt))", wert: $wirbt, bereich: 2...10, schritt: 1)
            Regler(titel: "Runde", anzeige: "\(Int(runden))", wert: $runden, bereich: 1...15, schritt: 1)
        }
    }
}

private struct EuropaMitWahl: View {
    let karte: Europakarte
    @State private var faerbung = Faerbung.eu

    var body: some View {
        Picker("Einfärben", selection: $faerbung) {
            Text("EU").tag(Faerbung.eu); Text("Euro").tag(Faerbung.euro)
            Text("Schengen").tag(Faerbung.schengen); Text("Kandidat").tag(Faerbung.kandidat)
        }
        .pickerStyle(.segmented)
        EuropaAnsicht(karte: karte, faerbung: faerbung, hervorheben: [])
    }
}

struct PartienListe: View {
    @Environment(\.inhalte) private var inhalte
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 40) {
                ForEach(inhalte.partien) { p in Block(titel: p.titel) { PartieAnsicht(partie: p) } }
            }
            .padding(24)
        }
        .background(Farbe.grund)
        .navigationTitle("Schach nachspielen").navigationBarTitleDisplayMode(.inline)
    }
}

struct PartieAnsicht: View {
    let partie: Partie
    @State private var nr = 0

    var body: some View {
        let brett = Brett(partie, bis: nr)
        VStack(alignment: .leading, spacing: 12) {
            Grid(horizontalSpacing: 0, verticalSpacing: 0) {
                ForEach(0..<8, id: \.self) { r in
                    GridRow {
                        ForEach(0..<8, id: \.self) { s in feld(brett, r * 8 + s, dunkel: (r + s) % 2 == 1) }
                    }
                }
            }
            .clipShape(.rect(cornerRadius: 8))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(nr == 0 ? "Schachbrett, Grundstellung" : "Schachbrett nach \(zugname)")
            HStack {
                Button { nr -= 1 } label: { Image(systemName: "chevron.left").frame(width: 48, height: 48).background(Farbe.flaeche, in: .circle) }
                    .disabled(nr == 0).accessibilityLabel("Zug zurück")
                Text(nr == 0 ? "Grundstellung" : zugname).font(.saira(.body, fett: true)).frame(maxWidth: .infinity)
                Button { nr += 1 } label: { Image(systemName: "chevron.right").frame(width: 48, height: 48).foregroundStyle(Farbe.grund).background(Farbe.text, in: .circle) }
                    .disabled(nr == partie.zuege.count).accessibilityLabel("Nächster Zug")
            }
            if nr > 0, let h = partie.zuege[nr - 1].hinweis { Text(h) }
        }
    }

    private var zugname: String { "\((nr + 1) / 2).\(nr % 2 == 1 ? "" : "..") \(partie.zuege[nr - 1].name)" }

    private func feld(_ b: Brett, _ i: Int, dunkel: Bool) -> some View {
        let markiert = b.letzter.map { $0.von == i || $0.nach == i } ?? false
        return ZStack {
            Rectangle().fill(markiert ? Farbe.slimely.opacity(0.55) : dunkel ? Color(white: 0.72) : Farbe.flaeche)
            if let f = b.felder[i], let n = Array("pnbrqk").firstIndex(of: Character(f.lowercased())) { Schachfigur(figur: Int8(n + 1) * (f.isUppercase ? 1 : -1)) }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

struct Schachfigur: View {
    let figur: Int8
    static let namen = ["", "Bauer", "Springer", "Läufer", "Turm", "Dame", "König"]
    var body: some View {
        // Der Zusatz U+FE0E verhindert, dass iOS den Bauern als Emoji zeichnet.
        Text(["", "♟", "♞", "♝", "♜", "♛", "♚"][Int(abs(figur))] + "\u{FE0E}").font(.system(size: 34)).minimumScaleFactor(0.4)
            .foregroundStyle(figur > 0 ? .white : Farbe.text)
            .shadow(color: figur > 0 ? .black.opacity(0.9) : .clear, radius: 0.8)
    }
}
