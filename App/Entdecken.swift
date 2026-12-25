import SmartlyCore
import SwiftUI

struct HeuteAnsicht: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell
    @State private var pfad: [Ziel] = Startwunsch.pfad

    var body: some View {
        let thema = inhalte.themaDesTages(.now)
        NavigationStack(path: $pfad) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Smartly").font(.saira(.largeTitle, fett: true)).accessibilityAddTraits(.isHeader)
                        Strich().stroke(Farbe.slimely, style: .init(lineWidth: 3, lineCap: .round))
                            .frame(width: 118, height: 9).accessibilityHidden(true)
                    }
                    Button { pfad.append(.thema(thema.id)) } label: {
                        VStack(alignment: .leading, spacing: 16) {
                            Slimely(name: inhalte.bereich(von: thema.id)?.slimely ?? "s00")
                                .scaleEffect(modell.stand.slimelyGroesse / 1.6)
                                .frame(maxWidth: .infinity).frame(height: 200)
                            Text(thema.titel).font(.saira(.title, fett: true))
                            Text(thema.unbekannt ?? thema.kurz).font(.saira(.title3))
                        }
                        .multilineTextAlignment(.leading).contentShape(.rect)
                    }
                    Button("Lesen") { pfad.append(.thema(thema.id)) }.buttonStyle(HauptKnopf())
                    VStack(spacing: 0) {
                        if let id = modell.stand.letztes, id != thema.id, let t = inhalte.thema(id) {
                            NavigationLink(value: Ziel.thema(id)) { Zeile(titel: t.titel, unten: "Zuletzt gelesen", slimely: inhalte.bereich(von: id)?.slimely) }
                            Divider()
                        }
                        Button {
                            if let t = inhalte.themen.randomElement() { pfad.append(.thema(t.id)) }
                        } label: { Zeile(titel: "Zufallsthema", unten: "Eins von \(inhalte.themen.count)", slimely: "s01") }
                        ForEach(inhalte.kataloge.filter(\.hatPoster)) { k in
                            Divider()
                            NavigationLink(value: Ziel.katalog(k.id)) { Zeile(titel: k.titel, unten: "\(k.eintraege.count) zum Entdecken", slimely: k.slimely) }
                        }
                    }
                    let serie = modell.stand.serie()
                    if serie > 0 {
                        Text(serie == 1 ? "Heute schon etwas gelesen" : "\(serie) Tage in Folge dabei")
                            .font(.saira(.subheadline)).foregroundStyle(Farbe.leise)
                    }
                }
                .padding(24)
            }
            .background(.white)
            .mitZielen()
        }
    }
}

struct EntdeckenAnsicht: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell
    @State private var suche = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                if suche.trimmingCharacters(in: .whitespaces).isEmpty {
                    LazyVGrid(columns: [.init(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                        ForEach(inhalte.bereiche) { b in
                            NavigationLink(value: Ziel.bereich(b.id)) {
                                VStack(spacing: 4) {
                                    Slimely(name: b.slimely).frame(height: 76)
                                    Text(b.titel).font(.saira(.subheadline, fett: true)).multilineTextAlignment(.center)
                                    Text("\(b.kurse.flatMap(\.themen).count + inhalte.kataloge(in: b.id).flatMap(\.eintraege).count) Themen").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                                }
                                .padding(12).frame(maxWidth: .infinity, minHeight: 168, maxHeight: .infinity)
                                .background(Farbe.flaeche, in: .rect(cornerRadius: 18))
                            }
                        }
                    }
                    .padding(16)
                } else {
                    let treffer = inhalte.suche(suche)
                    LazyVStack(spacing: 0) {
                        ForEach(treffer) { t in ThemenZeile(thema: t, zeigtKurs: true) }
                        let funde = inhalte.sucheEintraege(suche)
                        ForEach(funde) { f in
                            NavigationLink(value: Ziel.eintrag(f.katalog.id, f.eintrag.id)) {
                                Zeile(titel: f.eintrag.titel, unten: f.katalog.titel, slimely: f.katalog.slimely)
                            }
                            Divider()
                        }
                        if treffer.isEmpty, funde.isEmpty { ContentUnavailableView.search(text: suche) }
                    }
                    .padding(.horizontal, 24)
                }
            }
            .background(.white)
            .navigationTitle("Entdecken")
            .searchable(text: $suche, prompt: "Thema suchen")
            .mitZielen()
        }
    }
}

struct ThemenZeile: View {
    let thema: Thema
    var zeigtKurs = false
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell

    var body: some View {
        NavigationLink(value: Ziel.thema(thema.id)) {
            Zeile(titel: thema.titel,
                  unten: zeigtKurs ? inhalte.kurs(von: thema.id)?.titel : thema.frage,
                  slimely: zeigtKurs ? inhalte.bereich(von: thema.id)?.slimely : nil,
                  fertig: modell.stand.fertig.contains(thema.id))
        }
        Divider()
    }
}

struct BereichAnsicht: View {
    let id: String
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell

    var body: some View {
        if let b = inhalte.bereiche.first(where: { $0.id == id }) {
            ScrollView {
                VStack(spacing: 0) {
                    Slimely(name: b.slimely).frame(height: 140).padding(.bottom, 8)
                    ForEach(b.kurse) { k in
                        let geschafft = modell.stand.geschafft(k.themen)
                        NavigationLink(value: Ziel.kurs(k.id)) {
                            VStack(alignment: .leading, spacing: 0) {
                                Zeile(titel: k.titel, unten: "\(geschafft) von \(k.themen.count) Themen", fertig: geschafft == k.themen.count)
                                ProgressView(value: Double(geschafft), total: Double(k.themen.count)).tint(Farbe.slimely)
                                    .accessibilityHidden(true)
                            }
                        }
                    }
                    let kataloge = inhalte.kataloge(in: id)
                    if !kataloge.isEmpty {
                        Block(titel: "Nachschlagen") {
                            VStack(spacing: 0) {
                                ForEach(kataloge) { k in
                                    NavigationLink(value: Ziel.katalog(k.id)) { Zeile(titel: k.titel, unten: "\(k.eintraege.count) Einträge") }
                                    Divider()
                                }
                            }
                        }
                        .padding(.top, 32)
                    }
                }
                .padding(.horizontal, 24)
            }
            .background(.white)
            .navigationTitle(b.titel)
        }
    }
}

struct KursAnsicht: View {
    let id: String
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell

    var body: some View {
        if let k = inhalte.bereiche.flatMap(\.kurse).first(where: { $0.id == id }) {
            ScrollView {
                VStack(spacing: 0) { ForEach(k.themen) { ThemenZeile(thema: $0) } }.padding(.horizontal, 24)
            }
            .background(.white)
            .navigationTitle(k.titel)
            .safeAreaInset(edge: .bottom) {
                if let t = k.themen.first(where: { !modell.stand.fertig.contains($0.id) }) {
                    NavigationLink(value: Ziel.thema(t.id)) { Text(modell.stand.geschafft(k.themen) == 0 ? "Kurs starten" : "Weiter mit \(t.titel)") }
                        .buttonStyle(HauptKnopf()).padding(.horizontal, 24).padding(.bottom, 8)
                }
            }
        }
    }
}
