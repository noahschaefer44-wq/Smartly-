import CryptoKit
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
                        Poster(titel: e.titel, url: inhalte.poster(zu: e.wiki)).accessibilityHidden(true)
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
                        Poster(titel: e.titel, url: inhalte.poster(zu: e.wiki)).frame(maxWidth: 220).frame(maxWidth: .infinity)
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

/// Poster von Film, Serie oder Spiel. Beim ersten Ansehen geladen, danach liegt es auf dem iPhone.
struct Poster: View {
    let titel: String
    let url: URL?
    @State private var bild: UIImage?
    @State private var fehlt = false
    @State private var versuch = 0

    var body: some View {
        Farbe.flaeche
            .overlay {
                if let bild {
                    // Britische Poster sind quer. Beschnitten fehlten Titel und Gesichter, also ganz zeigen.
                    if bild.size.width > bild.size.height * 0.85 {
                        Image(uiImage: bild).resizable().scaledToFill().blur(radius: 18).opacity(0.55)
                        Image(uiImage: bild).resizable().scaledToFit()
                    } else { Image(uiImage: bild).resizable().interpolation(.high).scaledToFill() }
                } else if fehlt || url == nil {
                    VStack(spacing: 8) {
                        Text(titel).font(.saira(.footnote, fett: true)).multilineTextAlignment(.center)
                        if url != nil {
                            Button("Noch mal laden", systemImage: "arrow.clockwise") { versuch += 1 }.labelStyle(.iconOnly).frame(width: 44, height: 44)
                        }
                    }
                    .foregroundStyle(Farbe.text).padding(8)
                } else { ProgressView() }
            }
            .aspectRatio(2 / 3, contentMode: .fit)
            .clipShape(.rect(cornerRadius: 10))
            .task(id: versuch) {
                guard let url, bild == nil else { return }
                fehlt = false
                bild = await Posterlager.gemeinsam.hole(url)
                // Beim Scrollen wird die Aufgabe abgebrochen, das ist kein Fehler.
                fehlt = bild == nil && !Task.isCancelled
            }
            .accessibilityElement(children: fehlt ? .contain : .ignore).accessibilityLabel("Poster \(titel)")
    }
}

actor Posterlager {
    static let gemeinsam = Posterlager()
    private let merker = NSCache<NSURL, UIImage>()
    private var offen: [URL: Task<UIImage?, Never>] = [:]
    private static let ordner = URL.applicationSupportDirectory.appending(path: "Poster", directoryHint: .isDirectory)
    private static let netz: URLSession = {
        let k = URLSessionConfiguration.default
        k.httpMaximumConnectionsPerHost = 4
        k.timeoutIntervalForRequest = 20
        k.urlCache = nil
        k.httpAdditionalHeaders = ["User-Agent": "Smartly/0.1 (private Lern-App; https://github.com/noahschaefer44-wq/Smartly-)"]
        return URLSession(configuration: k)
    }()

    func hole(_ url: URL) async -> UIImage? {
        if let b = merker.object(forKey: url as NSURL) { return b }
        if let t = offen[url] { return await t.value }
        let t = Task.detached(priority: .userInitiated) { await Self.lade(url) }
        offen[url] = t
        let b = await t.value
        offen[url] = nil
        if let b { merker.setObject(b, forKey: url as NSURL) }
        return b
    }

    /// Lädt die Poster der eigenen Listen im WLAN vor, damit sie auch unterwegs da sind.
    func vorladen(_ urls: [URL]) async {
        for u in urls where !FileManager.default.fileExists(atPath: Self.datei(u).path) {
            if Task.isCancelled { return }
            _ = await Self.lade(u, nurWLAN: true)
            // Wikipedia bremst sonst.
            try? await Task.sleep(for: .milliseconds(400))
        }
    }

    private static func datei(_ u: URL) -> URL {
        ordner.appending(path: SHA256.hash(data: Data(u.absoluteString.utf8)).prefix(12).map { String(format: "%02x", $0) }.joined())
    }

    private static func lade(_ url: URL, nurWLAN: Bool = false) async -> UIImage? {
        let ziel = datei(url)
        if let d = try? Data(contentsOf: ziel), let b = UIImage(data: d) { return klein(b) }
        var frage = URLRequest(url: url)
        frage.allowsExpensiveNetworkAccess = !nurWLAN
        for n in 0..<(nurWLAN ? 1 : 3) {
            if n > 0 { try? await Task.sleep(for: .seconds(n * 2)) }
            guard let (d, a) = try? await netz.data(for: frage), (a as? HTTPURLResponse)?.statusCode == 200, let b = UIImage(data: d) else { continue }
            try? FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
            try? d.write(to: ziel, options: .atomic)
            return klein(b)
        }
        return nil
    }

    /// Über 720 Punkte Breite braucht kein Poster, sonst frisst die Wand den Speicher.
    private static func klein(_ b: UIImage) -> UIImage? {
        let f = min(1, 720 / max(1, b.size.width * b.scale))
        return f < 1 ? b.preparingThumbnail(of: CGSize(width: b.size.width * b.scale * f, height: b.size.height * b.scale * f)) : b.preparingForDisplay()
    }
}
