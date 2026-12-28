import SmartlyCore
import SwiftUI

struct HeuteAnsicht: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell
    @Environment(\.archiv) private var archiv
    @State private var pfad: [Ziel] = Startwunsch.pfad

    var body: some View {
        let thema = inhalte.themaDesTages(.now, interessen: modell.stand.interessen), serie = modell.stand.serie()
        NavigationStack(path: $pfad) {
            ScrollView {
                VStack(alignment: .leading, spacing: 40) {
                    VStack(alignment: .leading, spacing: 20) {
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Smartly").font(.saira(.largeTitle, fett: true)).accessibilityAddTraits(.isHeader)
                                Strich().stroke(Farbe.slimely, style: .init(lineWidth: 3, lineCap: .round))
                                    .frame(width: 118, height: 9).accessibilityHidden(true)
                            }
                            Spacer()
                            NavigationLink(value: Ziel.verlauf) { Image(systemName: "clock").font(.title3).frame(width: 44, height: 44) }.accessibilityLabel("Verlauf")
                            NavigationLink(value: Ziel.ich) { Image(systemName: "person.crop.circle").font(.title3).frame(width: 44, height: 44) }.accessibilityLabel("Ich und Einstellungen")
                        }
                        if serie > 1 { Text("\(serie) Tage in Folge, Level \(modell.stand.level)").font(.saira(.subheadline)).foregroundStyle(Farbe.leise) }
                        NavigationLink(value: Ziel.thema(thema.id)) {
                            Tagesthema(thema: thema, bereich: inhalte.bereich(von: thema.id))
                        }
                    }
                    Jahrestage()
                    VStack(spacing: 0) {
                        NavigationLink(value: Ziel.mitreden) { Zeile(titel: "Mitreden", unten: "Wein, Uhren, Oper: in Minuten die richtigen Sätze", slimely: "genuss") }
                        Divider()
                        NavigationLink(value: Ziel.quiz) { Zeile(titel: "Quiz über alles", unten: "Bilder raten, schätzen, vier Antworten", slimely: "schule") }
                    }
                    ForEach(inhalte.kataloge.filter(\.hatPoster)) { k in Posterreihe(katalog: k) }
                    Block(titel: "Treiben lassen") {
                        VStack(spacing: 0) {
                            if let id = modell.stand.letztes, id != thema.id, let t = inhalte.thema(id) {
                                NavigationLink(value: Ziel.thema(id)) { Zeile(titel: t.titel, unten: "Zuletzt gelesen", bereich: inhalte.bereich(von: id)?.id) }
                                Divider()
                            }
                            if let archiv {
                                Button {
                                    // Die bekannteren Seiten kommen häufiger dran.
                                    if let k = (0..<6).compactMap({ _ in archiv.koepfe.randomElement() }).max(by: { $0.rang < $1.rang }) { pfad.append(.artikel(k.nr)) }
                                } label: { Zeile(titel: "Irgendwohin", unten: "Eine von \(Zahlen.schreibe(Double(archiv.koepfe.count))) Seiten", slimely: "weltall") }
                                Divider()
                                NavigationLink(value: Ziel.zeitmaschine(1989)) { Zeile(titel: "Zeitmaschine", unten: "Ein Jahr wählen und sehen, was war", slimely: "geschichte") }
                                Divider()
                            }
                            Button {
                                if let t = inhalte.themen.randomElement() { pfad.append(.thema(t.id)) }
                            } label: { Zeile(titel: "Zufallsthema", unten: "Eins von \(inhalte.themen.count) aus den Kursen", slimely: "spiele") }
                        }
                    }
                }
                .padding(24)
            }
            .defaultScrollAnchor(Startwunsch.anker, for: .initialOffset)
            .background(Farbe.grund)
            .mitZielen()
        }
    }
}

/// Aufmacher: Foto zum Thema, Slimely sitzt auf der unteren Kante.
private struct Tagesthema: View {
    let thema: Thema
    let bereich: Bereich?
    @Environment(\.archiv) private var archiv
    @Environment(AppModell.self) private var modell
    @State private var bild: Artikelbild?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Farbe.bereich(bereich?.id)
                .overlay { if let bild { Archivbild(bild: bild).aspectRatio(contentMode: .fill) } }
                .frame(height: 260).clipShape(.rect(cornerRadius: 20))
                .overlay(alignment: .bottomTrailing) {
                    Bereichsslimely(bereich: bereich?.id, titel: [thema.titel], leben: .wach).allowsHitTesting(false).frame(width: 148).offset(x: -6, y: 18)
                }
            if let bereich { Text(bereich.titel).font(.saira(.subheadline, fett: true)).foregroundStyle(Farbe.leise).padding(.top, 20) }
            Text(thema.titel).font(.saira(.title, fett: true)).accessibilityAddTraits(.isHeader)
            Text(thema.unbekannt ?? thema.kurz).font(.saira(.body)).foregroundStyle(Farbe.leise).padding(.top, 4)
            Text("Lesen").font(.saira(.body, fett: true)).foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 52).background(Farbe.bereich(bereich?.id), in: .capsule).padding(.top, 20)
        }
        .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
        .task(id: archiv == nil) {
            guard let archiv, let k = archiv.kopf(titel: thema.wiki) else { return }
            let alle = await Task.detached { archiv.artikel(k.nr)?.bilder ?? [] }.value
            // Ein Foto im Querformat füllt den Aufmacher, ein Schriftzug nicht.
            func foto(_ b: Artikelbild) -> Bool { let d = b.datei.lowercased(); return !d.contains(".svg") && !d.contains("logo") && !d.hasSuffix(".png") }
            bild = alle.first { foto($0) && $0.breite >= $0.hoehe } ?? alle.first(where: foto)
        }
    }
}

/// Was an diesem Tag früher passiert ist: das Ereignis groß, Geburtstage darunter
private struct Jahrestage: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(\.archiv) private var archiv

    var body: some View {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        let alle = inhalte.jahrestage[String(format: "%02d-%02d", c.month ?? 1, c.day ?? 1)] ?? []
        if !alle.isEmpty {
            Block(titel: "Heute vor") {
                VStack(spacing: 0) {
                    ForEach(alle.prefix(4), id: \.self) { j in
                        if let k = archiv?.kopf(titel: j.titel) { NavigationLink(value: Ziel.artikel(k.nr)) { zeile(j, k, c.year ?? j.jahr) } } else { zeile(j, nil, c.year ?? j.jahr) }
                        Divider()
                    }
                }
            }
        }
    }

    private func zeile(_ j: Jahrestag, _ k: Seitenkopf?, _ heute: Int) -> some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 0) {
                Text("\(heute - j.jahr)").font(.saira(.title2, fett: true)).monospacedDigit()
                Text("Jahren").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
            }
            .frame(width: 62, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(j.art.map { "\(j.titel) \($0)" } ?? j.titel).font(.saira(.body, fett: true))
                Text(j.satz).font(.saira(.footnote)).foregroundStyle(Farbe.leise)
            }
            Spacer(minLength: 0)
            if let k { Vorschau(kopf: k, seite: 52) }
        }
        .multilineTextAlignment(.leading).padding(.vertical, 10).contentShape(.rect).accessibilityElement(children: .combine)
    }
}

/// Jeden Tag andere Poster, zum Wischen
private struct Posterreihe: View {
    let katalog: Katalog
    @Environment(\.inhalte) private var inhalte

    private var heute: [Katalog.Eintrag] {
        let e = katalog.eintraege, tag = Int(Date.now.timeIntervalSinceReferenceDate / 86_400)
        return e.isEmpty ? [] : (0..<min(12, e.count)).map { e[(tag * 7 + $0) % e.count] }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(katalog.titel).font(.saira(.title2, fett: true)).accessibilityAddTraits(.isHeader)
                Spacer()
                NavigationLink(value: Ziel.katalog(katalog.id)) { Text("Alle \(katalog.eintraege.count)").foregroundStyle(Farbe.leise).frame(minWidth: 44, minHeight: 44, alignment: .trailing) }
                    .accessibilityLabel("Alle \(katalog.titel)")
            }
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: 12) {
                    ForEach(heute) { e in
                        NavigationLink(value: Ziel.eintrag(katalog.id, e.id)) {
                            VStack(alignment: .leading, spacing: 8) {
                                Poster(titel: e.titel, url: inhalte.poster(zu: e.wiki)).accessibilityHidden(true).frame(width: 128, height: 192)
                                Text(e.titel).font(.saira(.footnote, fett: true)).lineLimit(2, reservesSpace: true).multilineTextAlignment(.leading)
                            }
                            .frame(width: 128, alignment: .leading)
                        }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollIndicators(.hidden).scrollTargetBehavior(.viewAligned).scrollClipDisabled()
        }
    }
}

struct EntdeckenAnsicht: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell
    @Environment(\.archiv) private var archiv
    @State private var suche = ""
    @State private var pfad: [Ziel] = []
    @State private var funde: [Seitenkopf] = []

    var body: some View {
        NavigationStack(path: $pfad) {
            ScrollView {
                if suche.trimmingCharacters(in: .whitespaces).isEmpty {
                    let sortiert = inhalte.bereiche.sorted { $0.titel.localizedStandardCompare($1.titel) == .orderedAscending }
                    Reihum(anzahl: sortiert.count) { dran, runde in
                    LazyVGrid(columns: [.init(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                        ForEach(Array(sortiert.enumerated()), id: \.element.id) { i, b in
                            NavigationLink(value: Ziel.bereich(b.id)) {
                                VStack(spacing: 6) {
                                    Bereichsslimely(bereich: b.id, leben: .ruhig, anstoss: i == dran ? runde : 0).frame(height: 104)
                                    Text(b.titel).font(.saira(.subheadline, fett: true)).multilineTextAlignment(.center)
                                    Text(Zahlen.schreibe(Double(b.kurse.flatMap(\.themen).count + inhalte.kataloge(in: b.id).flatMap(\.eintraege).count + (archiv?.anzahl(in: b.id) ?? 0))) + " Seiten").monospacedDigit().font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                                }
                                .padding(12).frame(maxWidth: .infinity, minHeight: 168, maxHeight: .infinity)
                                .background(Farbe.flaeche, in: .rect(cornerRadius: 18))
                            }
                        }
                    }
                    }
                    .padding(16)
                } else {
                    let treffer = inhalte.suche(suche)
                    LazyVStack(spacing: 0) {
                        ForEach(treffer.prefix(5)) { t in ThemenZeile(thema: t, zeigtKurs: true) }
                        let eintraege = inhalte.sucheEintraege(suche)
                        ForEach(eintraege.prefix(5)) { f in
                            NavigationLink(value: Ziel.eintrag(f.katalog.id, f.eintrag.id)) {
                                Zeile(titel: f.eintrag.titel, unten: f.katalog.titel, bereich: f.katalog.bereich)
                            }
                            Divider()
                        }
                        ForEach(funde) { SeitenZeile(kopf: $0) }
                        if treffer.isEmpty, eintraege.isEmpty, funde.isEmpty { ContentUnavailableView.search(text: suche) }
                    }
                    .padding(.horizontal, 24)
                }
            }
            .background(Farbe.grund)
            .navigationTitle("Entdecken")
            .toolbar { NavigationLink(value: Ziel.verlauf) { Label("Verlauf", systemImage: "clock") } }
            .searchable(text: $suche, prompt: "In \(Zahlen.schreibe(Double((archiv?.koepfe.count ?? 0) + inhalte.themen.count))) Seiten suchen")
            .task(id: suche) { funde = archiv?.suche(suche) ?? [] }
            .task(id: archiv == nil) { if let archiv, pfad.isEmpty { pfad = Startwunsch.spaeter(archiv) } }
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
                  bereich: zeigtKurs ? inhalte.bereich(von: thema.id)?.id : nil,
                  fertig: modell.stand.fertig.contains(thema.id))
        }
        Divider()
    }
}

struct TopListe: View {
    let bereich: String
    @AppStorage("listenart") private var listenart = Listenart.zeilen
    @Environment(\.inhalte) private var inhalte
    @Environment(\.archiv) private var archiv
    var body: some View {
        ScrollView {
            Seitenliste(koepfe: archiv?.topseiten(in: bereich, inhalte) ?? []).padding(24)
        }
        .background(Farbe.grund)
        .navigationTitle("Top-Seiten").navigationBarTitleDisplayMode(.inline)
        .toolbar { ListenartKnopf(art: $listenart) }
    }
}

/// Alle drehbaren Modelle nach Bereichen
struct ModellListe: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(\.archiv) private var archiv
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 32) {
                if let archiv {
                    let k = inhalte.modelle.values.compactMap { $0.seite.flatMap(archiv.kopf(titel:)) }
                    ForEach(inhalte.bereiche) { b in
                        let hier = k.filter { archiv.bereich(von: $0.nr) == b.id }.sorted { $0.titel < $1.titel }
                        if !hier.isEmpty { Block(titel: b.titel) { VStack(spacing: 0) { ForEach(hier) { SeitenZeile(kopf: $0) } } } }
                    }
                }
            }
            .padding(24)
        }
        .background(Farbe.grund)
        .navigationTitle("Zum Drehen").navigationBarTitleDisplayMode(.inline)
    }
}

struct BereichAnsicht: View {
    let id: String
    @Environment(\.archiv) private var archiv
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell

    var body: some View {
        if let b = inhalte.bereiche.first(where: { $0.id == id }) {
            let kataloge = inhalte.kataloge(in: id)
            ScrollView {
                VStack(spacing: 36) {
                    Farbkopf(titel: b.titel, farbe: Farbe.bereich(id), bereich: id)
                    if let archiv {
                        let n = archiv.topseiten(in: id, inhalte).count
                        if n > 0 { NavigationLink(value: Ziel.top(id)) { Zeile(titel: "Top-Seiten", unten: "\(n) ausführlich recherchiert, mit Hintergründen und Streitpunkten") } }
                    }
                    if !kataloge.isEmpty {
                        Block(titel: "Selbst geschrieben") {
                            VStack(spacing: 0) {
                                ForEach(kataloge) { k in
                                    NavigationLink(value: Ziel.katalog(k.id)) { Zeile(titel: k.titel, unten: k.gruppen.prefix(3).map(\.titel).joined(separator: ", ")) }
                                    Divider()
                                }
                            }
                        }
                    }
                    karten
                    ArchivImBereich(bereich: id)
                    if !b.kurse.isEmpty { Block(titel: "Kurse") { kurse(b) } }
                }
                .padding(.horizontal, 24).padding(.bottom, 24)
            }
            .background(Farbe.grund)
            .navigationTitle(b.titel).navigationBarTitleDisplayMode(.inline)
            .farbseite(Farbe.bereich(id), b.titel)
        }
    }

    @ViewBuilder private var karten: some View {
        let routen = inhalte.routen.filter { $0.bereich == id }
        if !routen.isEmpty || id == "deutschland" {
            Block(titel: "Auf der Karte") {
                VStack(spacing: 0) {
                    if !routen.isEmpty { NavigationLink(value: Ziel.routen(id)) { Zeile(titel: "Routen", unten: routen.prefix(2).map(\.titel).joined(separator: ", ")) } }
                    if id == "deutschland" { NavigationLink(value: Ziel.deutschland) { Zeile(titel: "Deutschland", unten: "Bundesländer und Regierungsbezirke") } }
                }
            }
        }
    }

    private func kurse(_ b: Bereich) -> some View {
        VStack(spacing: 0) {
            ForEach(b.kurse) { k in
                let geschafft = modell.stand.geschafft(k.themen)
                NavigationLink(value: Ziel.kurs(k.id)) {
                    VStack(alignment: .leading, spacing: 0) {
                        Zeile(titel: k.titel, unten: "\(geschafft) von \(k.themen.count) Themen", fertig: geschafft == k.themen.count)
                        ProgressView(value: Double(geschafft), total: Double(k.themen.count)).tint(Farbe.slimely).accessibilityHidden(true)
                    }
                }
            }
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
            .background(Farbe.grund)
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
