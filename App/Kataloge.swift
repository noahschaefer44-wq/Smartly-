import SmartlyCore
import SwiftUI

struct KatalogAnsicht: View {
    let id: String
    @Environment(\.inhalte) private var inhalte

    var body: some View {
        if let k = inhalte.kataloge.first(where: { $0.id == id }) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12, pinnedViews: .sectionHeaders) {
                    ForEach(k.gruppen, id: \.titel) { g in
                        Section {
                            if k.hatPoster { posterwand(k, g) } else { liste(k, g) }
                        } header: {
                            Text(g.titel).font(.saira(.title2, fett: true)).accessibilityAddTraits(.isHeader)
                                .padding(.vertical, 8).frame(maxWidth: .infinity, alignment: .leading).background(.white)
                        }
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 24)
            }
            .background(.white)
            .navigationTitle(k.titel).navigationBarTitleDisplayMode(.inline)
        }
    }

    private func liste(_ k: Katalog, _ g: Katalog.Gruppe) -> some View {
        VStack(spacing: 0) {
            ForEach(g.eintraege) { e in
                NavigationLink(value: Ziel.eintrag(k.id, e.id)) { Zeile(titel: e.titel, unten: e.unten) }
                Divider()
            }
        }
    }

    private func posterwand(_ k: Katalog, _ g: Katalog.Gruppe) -> some View {
        LazyVGrid(columns: [.init(.adaptive(minimum: 100), spacing: 12)], spacing: 16) {
            ForEach(g.eintraege) { e in
                NavigationLink(value: Ziel.eintrag(k.id, e.id)) {
                    VStack(alignment: .leading, spacing: 4) {
                        Poster(eintrag: e, serie: k.id == "serien")
                        Text(e.titel).font(.saira(.footnote, fett: true)).lineLimit(2).multilineTextAlignment(.leading)
                    }
                    .frame(maxHeight: .infinity, alignment: .top)
                }
            }
        }
    }
}

struct EintragAnsicht: View {
    let katalog: String
    let id: String
    @Environment(\.inhalte) private var inhalte
    @Environment(\.archiv) private var archiv
    @AppStorage("stufe") private var stufe = Stufe.mittel
    @State private var artikel: Artikel?
    @State private var vollbild: Int?

    private var topseite: Topseite? {
        guard let archiv, let n = archiv.nummer(eigen: "k:\(katalog)/\(id)") else { return nil }
        return inhalte.top[archiv.koepfe[n].titel]
    }

    var body: some View {
        if let k = inhalte.kataloge.first(where: { $0.id == katalog }), let i = k.eintraege.firstIndex(where: { $0.id == id }) {
            let e = k.eintraege[i]
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(k.titel).font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                        Text(e.titel).font(.saira(.largeTitle, fett: true)).accessibilityAddTraits(.isHeader)
                        Text(e.unten).foregroundStyle(Farbe.leise)
                    }
                    if k.hatPoster {
                        Poster(eintrag: e, serie: k.id == "serien").frame(maxWidth: 240).frame(maxWidth: .infinity)
                    } else if let a = artikel, !a.bilder.isEmpty {
                        Galerie(bilder: a.bilder, vollbild: $vollbild)
                    } else if let bild = UIImage(named: "\(k.id)-\(e.id)") {
                        Image(uiImage: bild).resizable().scaledToFit().clipShape(.rect(cornerRadius: 16)).accessibilityLabel(e.titel)
                    } else {
                        Slimely(name: k.slimely).frame(maxWidth: .infinity).frame(height: 140).padding(.vertical, 12)
                            .background(Farbe.flaeche, in: .rect(cornerRadius: 20))
                    }
                    if !k.hatPoster { StufenWahl() }
                    Text(e.text).font(.saira(.title3))
                    if let p = e.profi, stufe != .einstieg || k.hatPoster {
                        Block(titel: k.hatPoster ? "Wusstest du?" : "Genauer") { Text(p) }
                    }
                    if stufe != .einstieg { ForEach(e.abschnitte ?? [], id: \.self) { p in Block(titel: p.titel) { Text(p.text) } } }
                    if e.pro != nil || e.contra != nil { fuerUndWider(e) }
                    if let x = topseite { TopText(seite: x) }
                    if stufe != .einstieg, !k.hatPoster || stufe == .profi, let a = artikel { ausWikipedia(a) }
                    if ["stoffe", "doping", "drogen", "mann", "frau", "seele"].contains(katalog) {
                        Text("Nur zum Verstehen, kein ärztlicher Rat. Bei Beschwerden oder Überdosis: 112. Der Giftnotruf und jede Apotheke helfen auch.")
                            .font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                    }
                    if i + 1 < k.eintraege.count {
                        NavigationLink(value: Ziel.eintrag(k.id, k.eintraege[i + 1].id)) { Zeile(titel: "Weiter: \(k.eintraege[i + 1].titel)") }
                    }
                    Weiterlinks(wiki: e.wiki, titel: e.titel)
                }
                .padding(24).padding(.bottom, 64)
            }
            .background(.white)
            .overlay(alignment: .bottomTrailing) { SlimelyEcke(wissen: wissen(e)) }
            .task(id: archiv == nil) { if let n = archiv?.nummer(eigen: "k:\(katalog)/\(id)") { artikel = archiv?.artikel(n) } }
            .fullScreenCover(item: $vollbild) { n in if let a = artikel { Vollbild(bilder: a.bilder, start: n) } }
            .toolbar { HoerKnopf(titel: e.titel) { [e.titel + "."] + e.alleTexte } }
            .navigationTitle(e.titel).navigationBarTitleDisplayMode(.inline)
        }
    }
}

extension EintragAnsicht {
    private func wissen(_ e: Katalog.Eintrag) -> Seitenwissen {
        let rest = artikel?.bausteine.compactMap { b -> String? in if case .absatz = b { b.text } else { nil } } ?? []
        return .init(titel: e.titel, absaetze: e.alleTexte + rest, kritik: (e.contra ?? []) + (artikel?.kritik ?? []), dafuer: e.pro ?? [])
    }

    private func fuerUndWider(_ e: Katalog.Eintrag) -> some View {
        Block(titel: "Dafür und dagegen") {
            ForEach(e.pro ?? [], id: \.self) { t in Label { Text(t) } icon: { Image(systemName: "plus").foregroundStyle(Farbe.richtig) } }
            ForEach(e.contra ?? [], id: \.self) { t in Label { Text(t) } icon: { Image(systemName: "minus").foregroundStyle(Farbe.falsch) } }
        }
    }

    @ViewBuilder private func ausWikipedia(_ a: Artikel) -> some View {
        if !a.steckbrief.isEmpty { Block(titel: "Steckbrief") { Tabelle(punkte: a.steckbrief.prefix(24).compactMap { $0.count == 2 ? Punkt(titel: $0[0], text: $0[1]) : nil }) } }
        if stufe == .profi {
            VStack(alignment: .leading, spacing: 16) {
                Text("Der ganze Artikel").font(.saira(.title2, fett: true)).accessibilityAddTraits(.isHeader)
                ArtikelText(artikel: a, stufe: .profi, vollbild: $vollbild)
                Text("Aus der deutschen Wikipedia, CC BY-SA 4.0").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
            }
        }
    }
}

/// Filmposter von The Movie Database. Ohne Schlüssel oder Netz steht der Titel auf einer ruhigen Fläche.
struct Poster: View {
    static let schluessel = "tmdbSchluessel"

    let eintrag: Katalog.Eintrag
    let serie: Bool
    @AppStorage(Poster.schluessel) private var key = ""
    @State private var url: URL?

    var body: some View {
        AsyncImage(url: url) { bild in
            bild.resizable().scaledToFill()
        } placeholder: {
            Text(eintrag.titel).font(.saira(.footnote, fett: true)).multilineTextAlignment(.center).padding(8)
                .frame(maxWidth: .infinity, maxHeight: .infinity).background(Farbe.flaeche)
        }
        .aspectRatio(2 / 3, contentMode: .fit)
        .clipShape(.rect(cornerRadius: 10))
        .accessibilityHidden(true)
        .task(id: key) { url = await PosterQuelle.gemeinsam.adresse(eintrag, serie: serie, key: key) }
    }
}

actor PosterQuelle {
    static let gemeinsam = PosterQuelle()
    private var bekannt = UserDefaults.standard.dictionary(forKey: "posterPfade") as? [String: String] ?? [:]

    private struct Antwort: Decodable {
        struct Treffer: Decodable { let poster_path: String? }
        let results: [Treffer]
    }

    func adresse(_ e: Katalog.Eintrag, serie: Bool, key: String) async -> URL? {
        let merker = (serie ? "s/" : "f/") + e.id
        if let p = bekannt[merker] { return URL(string: "https://image.tmdb.org/t/p/w500" + p) }
        guard !key.isEmpty, var c = URLComponents(string: "https://api.themoviedb.org/3/search/\(serie ? "tv" : "movie")") else { return nil }
        c.queryItems = [.init(name: "api_key", value: key), .init(name: "query", value: e.titel), .init(name: "language", value: "de-DE")]
        if let j = e.jahr { c.queryItems?.append(.init(name: serie ? "first_air_date_year" : "year", value: "\(j)")) }
        guard let url = c.url, let (daten, _) = try? await URLSession.shared.data(from: url),
              let pfad = try? JSONDecoder().decode(Antwort.self, from: daten).results.first(where: { $0.poster_path != nil })?.poster_path else { return nil }
        bekannt[merker] = pfad
        UserDefaults.standard.set(bekannt, forKey: "posterPfade")
        return URL(string: "https://image.tmdb.org/t/p/w500" + pfad)
    }
}
