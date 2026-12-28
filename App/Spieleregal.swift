import SmartlyCore
import SwiftUI

/// Jedes Spiel eine Schachtel. Darin sind die Lektionen und, wo es geht, die Partie gegen Slimely.
struct Spieleregal: View {
    @Environment(AppModell.self) private var modell
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Text("Mach eine Schachtel auf. Ich erkläre dir das Spiel am Brett, danach treten wir gegeneinander an.").foregroundStyle(Farbe.leise)
                brettreihe("Zum Spielen und Lernen", Spielkasten.alle.filter { $0.spiel != nil })
                brettreihe("Strategien", Spielkasten.alle.filter { $0.spiel == nil })
            }
            .padding(24)
        }
        .background(Farbe.grund)
        .navigationTitle("Spieleregal")
    }

    private func brettreihe(_ titel: String, _ l: [Spielkasten]) -> some View {
        Block(titel: titel) {
            LazyVGrid(columns: [.init(.flexible(), spacing: 14), .init(.flexible())], spacing: 14) {
                ForEach(l) { k in
                    let alle = Lehrbuch.im(k.id), fertig = alle.count { modell.stand.lektionen.contains($0.id) }
                    NavigationLink(value: Ziel.kasten(k.id)) { Schachtel(kasten: k, fertig: fertig, von: alle.count) }
                }
            }
        }
    }
}

/// Die Schachteln nebeneinander, oben auf der Seite „Spielen“
struct Regalbrett: View {
    @Environment(AppModell.self) private var modell
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            NavigationLink(value: Ziel.regal) {
                HStack { Text("Spieleregal").font(.saira(.title2, fett: true)); Spacer(); Text("Alle").foregroundStyle(Farbe.leise); Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Farbe.leise) }.frame(minHeight: 44)
            }
            .padding(.horizontal, 24)
            ScrollView(.horizontal) {
                LazyHStack(spacing: 14) {
                    ForEach(Spielkasten.alle) { k in
                        let alle = Lehrbuch.im(k.id)
                        NavigationLink(value: Ziel.kasten(k.id)) { Schachtel(kasten: k, fertig: alle.count { modell.stand.lektionen.contains($0.id) }, von: alle.count).frame(width: 164) }
                    }
                }
                .padding(.horizontal, 24)
            }
            .scrollIndicators(.hidden).frame(height: 188)
        }
        .padding(.bottom, 12)
    }
}

/// Deckel einer Spieleschachtel mit sichtbarer Seitenkante
struct Schachtel: View {
    let kasten: Spielkasten
    let fertig: Int, von: Int
    var body: some View {
        let dunkel = Color(ink: SlimeArt.mix(kasten.farbe, 0x0A1230, 0.35))
        VStack(alignment: .leading, spacing: 0) {
            Slimely(name: kasten.szene).frame(height: 84).frame(maxWidth: .infinity)
            Spacer(minLength: 6)
            Text(kasten.titel).font(.saira(.title3, fett: true)).lineLimit(1).minimumScaleFactor(0.7)
            Text(fertig == von && von > 0 ? "Alles gelernt" : "\(fertig) von \(von) gelernt").font(.saira(.footnote)).opacity(0.92).monospacedDigit()
        }
        .foregroundStyle(.white).padding(14).frame(maxWidth: .infinity, alignment: .leading).frame(height: 176)
        .background(Color(ink: kasten.farbe), in: .rect(cornerRadius: 8))
        .padding(.bottom, 9).background(dunkel, in: .rect(cornerRadius: 9))
        .accessibilityElement(children: .ignore).accessibilityLabel("\(kasten.titel). \(kasten.unten). \(fertig) von \(von) Lektionen gelernt")
    }
}

struct KastenAnsicht: View {
    let id: String
    @Environment(AppModell.self) private var modell

    var body: some View {
        if let k = Spielkasten.alle.first(where: { $0.id == id }) {
            let l = Lehrbuch.im(k.id), naechste = l.first { !modell.stand.lektionen.contains($0.id) }
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 4) {
                        Slimely(name: k.szene).frame(height: 128).frame(maxWidth: .infinity)
                        Text(k.titel).font(.saira(.largeTitle, fett: true)).accessibilityAddTraits(.isHeader)
                        Text(k.unten).opacity(0.92)
                    }
                    .foregroundStyle(.white).padding(20).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(ink: k.farbe), in: .rect(cornerRadius: 20)).padding(.top, 4)
                    if let s = k.spiel {
                        NavigationLink(value: Ziel.spiel(s)) {
                            Text("Spielen").font(.saira(.body, fett: true)).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 56).background(Color(ink: k.farbe), in: .capsule)
                        }
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Lernen").font(.saira(.title2, fett: true)).padding(.bottom, 8).accessibilityAddTraits(.isHeader)
                        ForEach(l) { x in
                            let fertig = modell.stand.lektionen.contains(x.id)
                            NavigationLink(value: Ziel.lektion(x.id)) {
                                HStack(spacing: 14) {
                                    Lehrbild(lektion: x, schritt: x.vorschau).frame(width: 92).clipShape(.rect(cornerRadius: 8)).allowsHitTesting(false).accessibilityHidden(true)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(x.titel).font(.saira(.body, fett: true))
                                        Text(x.unten).font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                                        Text(x.id == naechste?.id ? "Als Nächstes, \(x.minuten) min" : "\(x.minuten) min").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                                    }
                                    .multilineTextAlignment(.leading)
                                    Spacer(minLength: 0)
                                    Image(systemName: fertig ? "checkmark.circle.fill" : "chevron.right").font(fertig ? .body : .footnote).foregroundStyle(fertig ? Farbe.richtig : Farbe.leise)
                                        .accessibilityLabel(fertig ? "geschafft" : "")
                                }
                                .padding(.vertical, 10).contentShape(.rect)
                            }
                            Divider()
                        }
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 24)
            }
            .background(Farbe.grund)
            .navigationTitle(k.titel).navigationBarTitleDisplayMode(.inline)
            .farbseite(Color(ink: k.farbe), k.titel)
        } else { ContentUnavailableView("Diese Schachtel gibt es nicht", systemImage: "shippingbox") }
    }
}

struct SpielAnsicht: View {
    let spiel: Spielkasten.Spiel
    var body: some View {
        switch spiel {
        case .schach: SchachAnsicht()
        case .dame: Brettpartie(regeln: .dame)
        case .muehle: Brettpartie(regeln: .muehle)
        case .vier: Brettpartie(regeln: .vier)
        case .schleimhausen: SchleimhausenAnsicht()
        case .neuland: NeulandAnsicht()
        case .poker: PokerAnsicht()
        }
    }
}
