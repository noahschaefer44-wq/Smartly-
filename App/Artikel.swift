import SmartlyCore
import SwiftUI

/// Seite aus dem großen Verzeichnis: Text und Bilder von Wikipedia, dazu, wenn es ihn gibt, der eigene Text.
struct ArtikelAnsicht: View {
    let nr: Int
    @Environment(\.inhalte) private var inhalte
    @Environment(\.archiv) private var archiv
    @Environment(AppModell.self) private var modell
    @AppStorage("stufe") private var stufe = Stufe.mittel
    @State private var artikel: Artikel?
    @State private var vollbild: Int?

    var body: some View {
        if let archiv, archiv.koepfe.indices.contains(nr) {
            let k = archiv.koepfe[nr]
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 20) {
                    kopfzeile(k, archiv)
                    if let a = artikel {
                        if !Startwunsch.nurText, let m = inhalte.modell(seite: k.titel) { AutoAnsicht(namen: [m]) }
                        if !Startwunsch.nurText, let p = inhalte.poster(zu: a.wiki) { Poster(titel: k.titel, url: p).frame(maxWidth: 220).frame(maxWidth: .infinity) }
                        // Neben dem Poster ist ein einzelner Schriftzug überflüssig.
                        if !Startwunsch.nurText, !a.bilder.isEmpty, inhalte.poster(zu: a.wiki) == nil || a.bilder.count > 1 { Galerie(bilder: a.bilder, vollbild: $vollbild) }
                        StufenWahl()
                        if let t = inhalte.top[k.titel] {
                            TopText(seite: t, auto: archiv.bereich(von: nr) == "autos")
                            eigenes(archiv)
                            Text("Aus der Wikipedia").font(.saira(.title2, fett: true)).padding(.top, 12).accessibilityAddTraits(.isHeader)
                        } else { eigenes(archiv) }
                        ArtikelText(artikel: a, stufe: stufe, vollbild: $vollbild)
                        if !a.steckbrief.isEmpty { steckbrief(a) }
                        if !a.auffaellig.isEmpty, stufe != .profi { Block(titel: "Weiter hinten im Artikel") { Text(a.auffaellig) }.padding(.top, 12) }
                        if stufe != .einstieg { begriffe(a, archiv) }
                        werkzeuge(k, a)
                        verwandt(a, archiv)
                        herkunft(a, archiv)
                    } else {
                        ProgressView().frame(maxWidth: .infinity, minHeight: 200)
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 90)
            }
            .background(.white)
            .navigationTitle(k.titel).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    HoerKnopf(titel: k.titel) { hoertext(k) }
                    let m = "w:" + k.titel
                    let gemerkt = modell.stand.gemerkt.contains(m)
                    Button(gemerkt ? "Nicht mehr merken" : "Merken", systemImage: gemerkt ? "bookmark.fill" : "bookmark") { modell.stand.merke(m) }
                }
            }
            .overlay(alignment: .bottomTrailing) { if let a = artikel { SlimelyEcke(wissen: .init(kopf: k, artikel: a, inhalte: inhalte, archiv: archiv)) } }
            .task(id: nr) { artikel = await Task.detached { archiv.artikel(nr) }.value }
            .fullScreenCover(item: $vollbild) { n in if let a = artikel { Vollbild(bilder: a.bilder, start: n) } }
        }
    }

    private func kopfzeile(_ k: Seitenkopf, _ archiv: Archiv) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            let r = archiv.rubriken[k.rubrik]
            Text([inhalte.bereiche.first { $0.id == r.bereich }?.titel, r.titel].compactMap { $0 }.joined(separator: " › "))
                .font(.saira(.footnote)).foregroundStyle(Farbe.leise)
            Text(k.titel).font(.saira(.largeTitle, fett: true)).accessibilityAddTraits(.isHeader)
            if !k.unten.isEmpty { Text(k.unten).foregroundStyle(Farbe.leise) }
        }
        .padding(.top, 8)
    }

    /// Verweis auf den selbst geschriebenen Text zum selben Thema
    @ViewBuilder private func eigenes(_ archiv: Archiv) -> some View {
        if let e = archiv.eigenes(zu: nr) {
            if e.hasPrefix("t:"), let t = inhalte.thema(String(e.dropFirst(2))) {
                kurzfassung(t.kurz, t.unbekannt, .thema(t.id))
            } else if e.hasPrefix("k:") {
                let z = e.dropFirst(2).split(separator: "/").map(String.init)
                if z.count == 2, let f = inhalte.eintrag(z[0], z[1]) { kurzfassung(f.eintrag.text, f.eintrag.profi, .eintrag(z[0], z[1])) }
            }
        }
    }

    private func kurzfassung(_ kurz: String, _ mehr: String?, _ ziel: Ziel) -> some View {
        NavigationLink(value: ziel) {
            HStack(alignment: .top, spacing: 12) {
                Slimely(name: "s00").frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 6) {
                    Text(kurz).font(.saira(.title3))
                    if let mehr { Text(mehr).foregroundStyle(Farbe.leise).lineLimit(4) }
                    Text("Eigene Seite mit mehr dazu").font(.saira(.footnote, fett: true))
                }
                .multilineTextAlignment(.leading)
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading).background(Farbe.flaeche, in: .rect(cornerRadius: 18))
        }
    }

    private func steckbrief(_ a: Artikel) -> some View {
        Block(titel: "Steckbrief") {
            Tabelle(punkte: a.steckbrief.prefix(stufe == .einstieg ? 6 : 40).compactMap { $0.count == 2 ? Punkt(titel: $0[0], text: $0[1], thema: nil) : nil })
        }
        .padding(.top, 12)
    }

    /// Kurze Erklärung zu Begriffen, die im Text vorkommen und eine eigene Seite haben
    @ViewBuilder private func begriffe(_ a: Artikel, _ archiv: Archiv) -> some View {
        let b = a.verwandt.map { archiv.koepfe[$0] }.filter { $0.unten.count > 8 }.prefix(6)
        if b.count > 1 {
            Block(titel: "Begriffe aus dem Text") {
                VStack(spacing: 0) {
                    ForEach(b) { k in
                        NavigationLink(value: Ziel.artikel(k.nr)) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(k.titel).font(.saira(.body, fett: true))
                                Text(k.unten).foregroundStyle(Farbe.leise)
                            }
                            .multilineTextAlignment(.leading).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).padding(.vertical, 7).contentShape(.rect)
                        }
                        Divider()
                    }
                }
            }
            .padding(.top, 12)
        }
    }

    @ViewBuilder private func werkzeuge(_ k: Seitenkopf, _ a: Artikel) -> some View {
        VStack(spacing: 0) {
            if a.steckbrief.count > 3 {
                NavigationLink(value: Ziel.vergleich(k.nr, nil)) { Zeile(titel: "Vergleichen", unten: "Zwei Seiten nebeneinander, mit echten Maßen") }
                Divider()
            }
            if let j = k.jahr {
                NavigationLink(value: Ziel.zeitmaschine(j)) { Zeile(titel: "Was noch im Jahr \(Jahreszahl.text(j))?", unten: "Mit der Zeitmaschine nachsehen") }
                Divider()
            }
        }
    }

    @ViewBuilder private func verwandt(_ a: Artikel, _ archiv: Archiv) -> some View {
        if !a.verwandt.isEmpty {
            Block(titel: "Führt weiter zu") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(a.verwandt, id: \.self) { n in
                            let v = archiv.koepfe[n]
                            NavigationLink(value: Ziel.artikel(n)) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Vorschau(kopf: v, seite: 124)
                                    Text(v.titel).font(.saira(.footnote, fett: true)).lineLimit(2).multilineTextAlignment(.leading).frame(width: 124, alignment: .leading)
                                }
                            }
                        }
                    }
                }
                .scrollClipDisabled()
            }
            .padding(.top, 12)
        }
    }

    private func herkunft(_ a: Artikel, _ archiv: Archiv) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Weiterlinks(wiki: a.wiki, titel: a.wiki)
            Text("Text aus der deutschen Wikipedia, \(archiv.stand), gekürzt. Lizenz CC BY-SA 4.0, Autoren stehen in der Versionsgeschichte des Artikels. Urheber und Lizenz der Bilder findest du, wenn du ein Bild antippst.")
                .font(.saira(.footnote)).foregroundStyle(Farbe.leise)
        }
    }

    private func hoertext(_ k: Seitenkopf) -> [String] {
        guard let a = artikel else { return [] }
        // Ausführliche eigene Seiten werden statt des Wikipedia-Textes vorgelesen, sonst dauert es zu lange.
        if let t = inhalte.top[k.titel], t.ausfuehrlich { return [k.titel + "."] + t.zeigt(stufe).enumerated().flatMap { $0 == 0 ? [$1.text] : [$1.titel + ".", $1.text] } }
        return [k.titel + "."] + a.auswahl(stufe).compactMap { b in
            switch b {
            case .bild, .tabelle: nil
            case let .titel(_, t): t + "."
            default: b.text
            }
        }
    }
}

/// Der eigene, recherchierte Text einer Seite. Wie viel davon erscheint, bestimmt die Stufe.
struct TopText: View {
    let seite: Topseite
    var auto = false
    @AppStorage("stufe") private var stufe = Stufe.mittel

    var body: some View {
        let p = seite.zeigt(stufe), rest = seite.abschnitte.count - p.count
        VStack(alignment: .leading, spacing: 22) {
            ForEach(Array(p.enumerated()), id: \.offset) { n, x in
                VStack(alignment: .leading, spacing: 5) {
                    // Der erste Abschnitt ist die Einleitung und braucht keine Überschrift.
                    if n > 0 || !seite.ausfuehrlich { Text(x.titel).font(.saira(.title3, fett: true)).accessibilityAddTraits(.isHeader) }
                    Text(x.text).font(.saira(n == 0 && seite.ausfuehrlich ? .title3 : .body)).textSelection(.enabled)
                }
            }
            if rest > 0 {
                Button(rest == 1 ? "Noch ein Abschnitt" : "Noch \(rest) Abschnitte") { withAnimation(.snappy) { stufe = stufe == .einstieg ? .mittel : .profi } }
                    .font(.saira(.subheadline, fett: true)).padding(.horizontal, 16).frame(minHeight: 44).background(Farbe.flaeche, in: .capsule)
            }
            if auto { Text("Schwachstellen treffen nicht jedes Auto. Vor einem Kauf das Auto selbst prüfen lassen.").font(.saira(.footnote)).foregroundStyle(Farbe.leise) }
            if stufe != .einstieg { QuellenZeile(quellen: seite.quellen) }
        }
    }
}

extension Int: @retroactive Identifiable { public var id: Int { self } }

extension Seitenwissen {
    /// Baut aus Artikel und eigenem Text, was Slimely in der Ecke weiß.
    init(kopf: Seitenkopf, artikel a: Artikel, inhalte: Inhalte, archiv: Archiv) {
        var texte: [String] = [], dafuer: [String] = [], dagegen: [String] = []
        if let e = archiv.eigenes(zu: kopf.nr) {
            if e.hasPrefix("t:"), let t = inhalte.thema(String(e.dropFirst(2))) {
                texte = [t.kurz, t.unbekannt, inhalte.profi[t.id]].compactMap { $0 }
                dafuer = inhalte.seiten[t.id]?.gut ?? []
                dagegen = inhalte.seiten[t.id]?.schlecht ?? []
            } else {
                let z = e.dropFirst(2).split(separator: "/").map(String.init)
                if z.count == 2, let f = inhalte.eintrag(z[0], z[1]) {
                    texte = f.eintrag.alleTexte
                    dafuer = f.eintrag.pro ?? []
                    dagegen = f.eintrag.contra ?? []
                }
            }
        }
        texte += (inhalte.top[kopf.titel]?.abschnitte ?? []).map { $0.titel + ": " + $0.text }
        if !a.steckbrief.isEmpty { texte.append("Steckbrief: " + a.steckbrief.prefix(14).map { $0.joined(separator: " ") }.joined(separator: "; ")) }
        texte += a.bausteine.compactMap { b in
            switch b {
            case .absatz, .liste, .zitat: b.text
            default: nil
            }
        }
        self.init(titel: kopf.titel, absaetze: texte, kritik: dagegen + a.kritik, dafuer: dafuer)
    }
}

extension Katalog.Eintrag {
    var alleTexte: [String] { [text, profi].compactMap { $0 } + (abschnitte ?? []).map { $0.titel + ": " + $0.text } }
}

/// Text in der gewählten Tiefe, mit den Bildern an ihrer Stelle
struct ArtikelText: View {
    let artikel: Artikel
    let stufe: Stufe
    @Binding var vollbild: Int?

    var body: some View {
        ForEach(Array(artikel.auswahl(stufe).enumerated()), id: \.offset) { n, b in
            switch b {
            case let .titel(e, t): Text(t).font(.saira(e == 1 ? .title2 : .title3, fett: true)).padding(.top, e == 1 ? 12 : 4).accessibilityAddTraits(.isHeader)
            case let .absatz(t): Text(t).font(.saira(n == 0 && stufe != .profi ? .title3 : .body)).lineSpacing(3).textSelection(.enabled)
            case let .liste(l):
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(l.enumerated()), id: \.offset) { _, z in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Circle().fill(Farbe.leise).frame(width: 5, height: 5).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 4 }
                            Text(z)
                        }
                    }
                }
            case let .zitat(t):
                Text(t).foregroundStyle(Farbe.leise).padding(.leading, 16).overlay(alignment: .leading) { Rectangle().fill(Farbe.slimely).frame(width: 2) }
            case let .tabelle(z): Gitter(zeilen: z)
            case let .bild(i) where artikel.bilder.indices.contains(i) && i > 0:
                Button { vollbild = i } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Archivbild(bild: artikel.bilder[i]).frame(maxHeight: 300).clipShape(.rect(cornerRadius: 12))
                        if !artikel.bilder[i].text.isEmpty { Text(artikel.bilder[i].text).font(.saira(.footnote)).foregroundStyle(Farbe.leise).multilineTextAlignment(.leading) }
                    }
                }
            case .bild: EmptyView()
            }
        }
    }
}

/// Tabellen dürfen breiter sein als der Bildschirm und lassen sich dann schieben.
private struct Gitter: View {
    let zeilen: [[String]]
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            Grid(alignment: .topLeading, horizontalSpacing: 16, verticalSpacing: 0) {
                ForEach(Array(zeilen.enumerated()), id: \.offset) { n, z in
                    GridRow {
                        ForEach(Array(z.enumerated()), id: \.offset) { _, t in
                            Text(t).font(.saira(.footnote, fett: n == 0)).frame(minWidth: 40, maxWidth: 190, alignment: .leading).fixedSize(horizontal: false, vertical: true).padding(.vertical, 7)
                        }
                    }
                    Divider().gridCellUnsizedAxes(.horizontal)
                }
            }
        }
    }
}

struct Galerie: View {
    let bilder: [Artikelbild]
    @Binding var vollbild: Int?
    @State private var nr: Int? = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 8) {
                    ForEach(bilder.indices, id: \.self) { i in
                        Button { vollbild = i } label: {
                            // Fotos im üblichen Format füllen die Fläche, Hochformat und Zeichnungen bleiben ganz sichtbar.
                            let b = bilder[i], form = Double(b.breite) / Double(max(1, b.hoehe)), foto = (1.15...2.1).contains(form) && !b.datei.lowercased().contains(".svg")
                            Farbe.flaeche.overlay { Archivbild(bild: b).aspectRatio(contentMode: foto ? .fill : .fit) }.clipShape(.rect(cornerRadius: 16))
                        }
                        .containerRelativeFrame(.horizontal) { b, _ in b - (bilder.count > 1 ? 32 : 0) }
                        .id(i)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned).scrollPosition(id: $nr)
            .frame(height: 250).scrollClipDisabled()
            HStack(alignment: .firstTextBaseline) {
                Text(bilder[min(nr ?? 0, bilder.count - 1)].text).lineLimit(2)
                Spacer(minLength: 12)
                if bilder.count > 1 { Text("\((nr ?? 0) + 1) von \(bilder.count)").monospacedDigit().fixedSize() }
            }
            .font(.saira(.footnote)).foregroundStyle(Farbe.leise)
        }
    }
}

struct Vollbild: View {
    let bilder: [Artikelbild]
    let start: Int
    @Environment(\.dismiss) private var zu
    @State private var nr: Int

    init(bilder: [Artikelbild], start: Int) {
        self.bilder = bilder
        self.start = start
        _nr = State(initialValue: start)
    }

    var body: some View {
        NavigationStack {
            TabView(selection: $nr) {
                ForEach(bilder.indices, id: \.self) { i in Zoombar { Archivbild(bild: bilder[i]) }.tag(i) }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .safeAreaInset(edge: .bottom) {
                VStack(alignment: .leading, spacing: 6) {
                    if !bilder[nr].text.isEmpty { Text(bilder[nr].text) }
                    if let u = bilder[nr].herkunft { Link("Urheber und Lizenz bei Wikimedia", destination: u).font(.saira(.footnote, fett: true)).frame(minHeight: 44) }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 20)
            }
            .background(.white)
            .navigationTitle(bilder.count > 1 ? "\(nr + 1) von \(bilder.count)" : "").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Schließen", systemImage: "xmark") { zu() } }
        }
    }
}

private struct Zoombar<Inhalt: View>: View {
    @ViewBuilder let inhalt: Inhalt
    @State private var fest = 1.0
    @GestureState private var jetzt = 1.0

    var body: some View {
        inhalt.scaleEffect(max(1, fest * jetzt)).frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(.rect)
            .gesture(MagnifyGesture().updating($jetzt) { w, s, _ in s = w.magnification }.onEnded { fest = min(4, max(1, fest * $0.magnification)) })
            .onTapGesture(count: 2) { withAnimation(.snappy) { fest = fest > 1 ? 1 : 2.2 } }
    }
}
