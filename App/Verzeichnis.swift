import SmartlyCore
import SwiftUI

/// Bild aus dem Archiv. Zuerst die kleine Fassung vom Gerät, mit Netz kommt die scharfe von Wikimedia nach.
struct Archivbild: View {
    let bild: Artikelbild
    /// Kleine Vorschauen brauchen keine scharfe Fassung.
    var scharf = true
    @Environment(\.archiv) private var archiv
    @State private var klein: UIImage?
    @State private var gross: UIImage?

    var body: some View {
        ZStack {
            if let b = gross ?? klein { Image(uiImage: b).resizable().interpolation(.high) } else { Farbe.flaeche }
        }
        .aspectRatio(CGFloat(bild.breite) / CGFloat(max(1, bild.hoehe)), contentMode: .fit)
        .accessibilityLabel(bild.text.isEmpty ? "Bild" : bild.text)
        .task(id: bild) {
            klein = await Bildlager.gemeinsam.lies(bild.ort, archiv)
            if scharf, bild.breite < 700 { gross = await Bildlager.gemeinsam.hole(bild) }
        }
    }
}

/// Vorschaubild, das seine Fläche füllt
struct Vorschaubild: View {
    let kopf: Seitenkopf
    @Environment(\.archiv) private var archiv
    @State private var bild: UIImage?
    var body: some View {
        ZStack {
            if let bild { Image(uiImage: bild).resizable().interpolation(.high).scaledToFill() }
            else { Text(String(kopf.titel.prefix(1))).font(.saira(.largeTitle, fett: true)).foregroundStyle(Farbe.leise).opacity(kopf.bild == nil ? 1 : 0) }
        }
        .accessibilityHidden(true)
        .task(id: kopf.nr) { if let o = kopf.bild { bild = await Bildlager.gemeinsam.lies(o, archiv) } }
    }
}

/// Quadratische Vorschau in Listen
struct Vorschau: View {
    let kopf: Seitenkopf
    var seite: CGFloat = 60
    @Environment(\.archiv) private var archiv
    @Environment(\.inhalte) private var inhalte
    @State private var bild: UIImage?
    @State private var fehlt = false

    var body: some View {
        ZStack {
            Farbe.flaeche
            if let bild { Image(uiImage: bild).resizable().scaledToFill().frame(width: seite, height: seite, alignment: .top) }
            else if kopf.bild == nil || fehlt { Text(String(kopf.titel.prefix(1))).font(.saira(.title2, fett: true)).foregroundStyle(Farbe.leise) }
        }
        .frame(width: seite, height: seite).clipShape(.rect(cornerRadius: 10))
        .accessibilityHidden(true)
        .task(id: kopf.nr) {
            // Beim Film sagt das Poster mehr als ein Schriftzug.
            if let p = inhalte.poster(zu: kopf.titel), let b = await Posterlager.gemeinsam.hole(p) { bild = b; return }
            if let o = kopf.bild { bild = await Bildlager.gemeinsam.lies(o, archiv); fehlt = bild == nil }
        }
    }
}

actor Bildlager {
    static let gemeinsam = Bildlager()
    private let merker = NSCache<NSString, UIImage>()
    private let netz: URLSession = {
        let k = URLSessionConfiguration.default
        k.urlCache = URLCache(memoryCapacity: 20 << 20, diskCapacity: 400 << 20)
        k.requestCachePolicy = .returnCacheDataElseLoad
        k.httpMaximumConnectionsPerHost = 2
        k.httpAdditionalHeaders = ["User-Agent": "Smartly/0.1 (private Lern-App; https://github.com/noahschaefer44-wq/Smartly-)"]
        return URLSession(configuration: k)
    }()

    func lies(_ o: Bildort, _ archiv: Archiv?) -> UIImage? {
        let n = "\(o.paket)/\(o.ab)" as NSString
        if let b = merker.object(forKey: n) { return b }
        guard let d = archiv?.bild(o), let b = UIImage(data: d)?.preparingForDisplay() else { return nil }
        merker.setObject(b, forKey: n)
        return b
    }

    func hole(_ b: Artikelbild) async -> UIImage? {
        guard let url = b.scharf() else { return nil }
        let n = url.absoluteString as NSString
        if let x = merker.object(forKey: n) { return x }
        guard let (d, a) = try? await netz.data(from: url), (a as? HTTPURLResponse)?.statusCode == 200, let x = UIImage(data: d)?.preparingForDisplay() else { return nil }
        merker.setObject(x, forKey: n)
        return x
    }
}

struct SeitenZeile: View {
    let kopf: Seitenkopf
    var wert: String?
    @Environment(\.archiv) private var archiv

    var body: some View {
        NavigationLink(value: Ziel.artikel(kopf.nr)) {
            HStack(spacing: 12) {
                Vorschau(kopf: kopf)
                VStack(alignment: .leading, spacing: 2) {
                    Text(kopf.titel).font(.saira(.body, fett: true)).foregroundStyle(Farbe.text).lineLimit(2)
                    if !kopf.unten.isEmpty { Text(kopf.unten).font(.saira(.footnote)).foregroundStyle(Farbe.leise).lineLimit(2) }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if let wert { Text(wert).font(.saira(.subheadline, fett: true)).monospacedDigit() }
            }
            .padding(.vertical, 8).contentShape(.rect)
        }
        Divider()
    }
}

/// Rubriken und Marken eines Bereichs, dazu die Ranglisten
struct ArchivImBereich: View {
    let bereich: String
    @Environment(\.archiv) private var archiv

    var body: some View {
        if let archiv {
            let alle = archiv.rubriken(in: bereich)
            let marken = alle.filter(\.marke)
            if !marken.isEmpty {
                Block(titel: "Marken") {
                    LazyVGrid(columns: [.init(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                        ForEach(marken.prefix(11)) { MarkenKachel(rubrik: $0) }
                        NavigationLink(value: Ziel.marken) {
                            Text("Alle \(marken.count)").font(.saira(.subheadline, fett: true)).frame(maxWidth: .infinity, minHeight: 60)
                                .overlay { RoundedRectangle(cornerRadius: 12).stroke(Farbe.linie, lineWidth: 1) }
                        }
                    }
                }
            }
            let rubriken = alle.filter { !$0.marke }
            if !rubriken.isEmpty {
                Block(titel: marken.isEmpty ? "Verzeichnis" : "Dazu") {
                    VStack(spacing: 0) {
                        ForEach(rubriken) { r in
                            NavigationLink(value: Ziel.rubrik(r.id)) { RubrikZeile(rubrik: r) }
                            Divider()
                        }
                    }
                }
            }
            let listen = archiv.ranglisten.filter { $0.bereich == bereich }
            if !listen.isEmpty {
                Block(titel: "Ranglisten") {
                    VStack(spacing: 0) {
                        ForEach(listen) { l in
                            NavigationLink(value: Ziel.rangliste(l.id)) {
                                Zeile(titel: l.titel, unten: l.plaetze.first.map { "Vorn: \(archiv.koepfe[$0.nr].titel), \(l.text($0.wert))" })
                            }
                            Divider()
                        }
                    }
                }
            }
        }
    }
}

private struct RubrikZeile: View {
    let rubrik: Rubrik
    @Environment(\.archiv) private var archiv
    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: -14) {
                ForEach(archiv?.seiten(in: rubrik.id).prefix(12).filter { $0.bild != nil }.prefix(3) ?? []) { k in
                    Vorschau(kopf: k, seite: 44).overlay { RoundedRectangle(cornerRadius: 10).stroke(Farbe.grund, lineWidth: 2) }
                }
            }
            .frame(width: 104, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(rubrik.titel).font(.saira(.body, fett: true)).multilineTextAlignment(.leading)
                Text(rubrik.anzahl == 1 ? "1 Seite" : "\(rubrik.anzahl) Seiten").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Farbe.leise).accessibilityHidden(true)
        }
        .padding(.vertical, 8).frame(minHeight: 60).contentShape(.rect)
    }
}

private struct MarkenKachel: View {
    let rubrik: Rubrik
    var body: some View {
        NavigationLink(value: Ziel.rubrik(rubrik.id)) {
            VStack(spacing: 0) {
                Text(rubrik.titel).font(.saira(.subheadline, fett: true)).lineLimit(1).minimumScaleFactor(0.7)
                Text("\(rubrik.anzahl)").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
            }
            .padding(.horizontal, 6).frame(maxWidth: .infinity, minHeight: 60).background(Farbe.flaeche, in: .rect(cornerRadius: 12))
        }
        .accessibilityLabel("\(rubrik.titel), \(rubrik.anzahl) Seiten")
    }
}

struct MarkenAnsicht: View {
    @Environment(\.archiv) private var archiv
    @State private var suche = ""

    var body: some View {
        let marken = (archiv?.rubriken(in: "autos").filter(\.marke) ?? []).filter { suche.isEmpty || $0.titel.localizedStandardContains(suche) }
        ScrollView {
            LazyVGrid(columns: [.init(.adaptive(minimum: 100), spacing: 8)], spacing: 8) { ForEach(marken) { MarkenKachel(rubrik: $0) } }
                .padding(20)
        }
        .background(Farbe.grund)
        .navigationTitle("Automarken").navigationBarTitleDisplayMode(.inline)
        .searchable(text: $suche, prompt: "Marke suchen")
    }
}

struct RubrikAnsicht: View {
    enum Ordnung: String, CaseIterable { case bekannt = "Bekannt", name = "A bis Z", jahr = "Jahr" }

    let id: Int
    @Environment(\.archiv) private var archiv
    @AppStorage("listenart") private var listenart = Listenart.zeilen
    @State private var ordnung = Ordnung.bekannt
    @State private var suche = ""

    var body: some View {
        if let archiv, archiv.rubriken.indices.contains(id) {
            let r = archiv.rubriken[id]
            let alle = archiv.seiten(in: id)
            let hatJahr = alle.filter { $0.jahr != nil }.count > alle.count / 2
            ScrollView {
                VStack(spacing: 0) {
                    Picker("Ordnung", selection: $ordnung) {
                        ForEach(Ordnung.allCases.filter { $0 != .jahr || hatJahr }, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented).padding(.bottom, 8)
                    Seitenliste(koepfe: geordnet(alle)) { ordnung == .jahr ? $0.jahr.map(Jahreszahl.text) : nil }
                }
                .padding(.horizontal, 20)
            }
            .background(Farbe.grund)
            .navigationTitle(r.titel).navigationBarTitleDisplayMode(.inline)
            .toolbar { ListenartKnopf(art: $listenart) }
            .searchable(text: $suche, prompt: "In \(r.titel) suchen")
        }
    }

    private func geordnet(_ s: [Seitenkopf]) -> [Seitenkopf] {
        let t = suche.isEmpty ? s : s.filter { $0.titel.localizedStandardContains(suche) }
        return switch ordnung {
        case .bekannt: t
        case .name: t.sorted { $0.titel.localizedStandardCompare($1.titel) == .orderedAscending }
        case .jahr: t.filter { $0.jahr != nil }.sorted { ($0.jahr ?? 0, $1.rang) < ($1.jahr ?? 0, $0.rang) }
        }
    }
}

enum Jahreszahl {
    static func text(_ j: Int) -> String { j < 0 ? "\(-j) v. Chr." : "\(j)" }
}

struct RanglisteAnsicht: View {
    let id: String
    @Environment(\.archiv) private var archiv

    var body: some View {
        if let archiv, let l = archiv.ranglisten.first(where: { $0.id == id }) {
            let spitze = l.plaetze.map(\.wert).max() ?? 1
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(l.plaetze.enumerated()), id: \.offset) { n, p in
                        let k = archiv.koepfe[p.nr]
                        NavigationLink(value: Ziel.artikel(p.nr)) {
                            HStack(spacing: 12) {
                                Text("\(n + 1)").font(.saira(n < 3 ? .title2 : .body, fett: true)).monospacedDigit().foregroundStyle(n < 3 ? Farbe.text : Farbe.leise).frame(width: 34, alignment: .leading)
                                Vorschau(kopf: k, seite: 52)
                                VStack(alignment: .leading, spacing: 5) {
                                    HStack(alignment: .firstTextBaseline) {
                                        Text(k.titel).font(.saira(.body, fett: true)).lineLimit(1)
                                        Spacer(minLength: 8)
                                        Text(l.text(p.wert)).font(.saira(.subheadline)).monospacedDigit()
                                    }
                                    GeometryReader { g in
                                        Capsule().fill(n == 0 ? Farbe.slimely : Farbe.linie).frame(width: max(4, g.size.width * p.wert / spitze))
                                    }
                                    .frame(height: 5).accessibilityHidden(true)
                                }
                            }
                            .padding(.vertical, 9).contentShape(.rect)
                        }
                        Divider()
                    }
                    Text("Werte aus den Steckbriefen der Wikipedia, Stand \(archiv.stand). Was dort fehlt, fehlt auch hier.")
                        .font(.saira(.footnote)).foregroundStyle(Farbe.leise).padding(.vertical, 20).frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 20)
            }
            .background(Farbe.grund)
            .navigationTitle(l.titel).navigationBarTitleDisplayMode(.inline)
        }
    }
}
