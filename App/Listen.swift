import SmartlyCore
import SwiftUI

/// Dieselbe Auswahl als Zeilen, Raster oder große Bilder. Gilt für alle Listen der App.
enum Listenart: String, CaseIterable {
    case zeilen, raster, gross
    var name: String { ["Zeilen", "Raster", "Große Bilder"][Self.allCases.firstIndex(of: self)!] }
    var bild: String { ["list.bullet", "square.grid.2x2", "rectangle.grid.1x2"][Self.allCases.firstIndex(of: self)!] }
}

struct ListenartKnopf: View {
    @Binding var art: Listenart
    var body: some View {
        Menu("Ansicht", systemImage: art.bild) {
            Picker("Ansicht", selection: $art) { ForEach(Listenart.allCases, id: \.self) { Label($0.name, systemImage: $0.bild).tag($0) } }
        }
    }
}

/// Einträge eigener Listen. Filme und Serien zeigen in jeder Ansicht ihr Poster.
struct Eintragsliste: View {
    let katalog: Katalog
    let eintraege: [Katalog.Eintrag]
    let art: Listenart

    var body: some View {
        switch art {
        case .zeilen: VStack(spacing: 0) { ForEach(eintraege) { e in link(e) { zeile(e) }; Divider() } }
        case .raster: LazyVGrid(columns: [.init(.adaptive(minimum: 104), spacing: 12, alignment: .top)], spacing: 20) { ForEach(eintraege) { e in link(e) { kachel(e, gross: false) } } }
        case .gross: LazyVStack(spacing: 32) { ForEach(eintraege) { e in link(e) { kachel(e, gross: true) } } }
        }
    }

    private func link(_ e: Katalog.Eintrag, @ViewBuilder _ inhalt: () -> some View) -> some View {
        NavigationLink(value: Ziel.eintrag(katalog.id, e.id), label: inhalt)
    }

    @ViewBuilder private func zeile(_ e: Katalog.Eintrag) -> some View {
        if katalog.hatPoster {
            HStack(spacing: 12) {
                Eintragsbild(katalog: katalog, eintrag: e, seiten: 1).frame(width: 56)
                Zeile(titel: e.titel, unten: e.unten)
            }
            .padding(.vertical, 6)
        } else { Zeile(titel: e.titel, unten: e.unten) }
    }

    private func kachel(_ e: Katalog.Eintrag, gross: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Eintragsbild(katalog: katalog, eintrag: e, seiten: gross ? 1.5 : 1).frame(maxWidth: gross && katalog.hatPoster ? 260 : .infinity)
            Text(e.titel).font(.saira(gross ? .title3 : .footnote, fett: true)).lineLimit(gross ? nil : 2)
            if gross { Text(e.unten).foregroundStyle(Farbe.leise) }
        }
        .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct Eintragsbild: View {
    let katalog: Katalog
    let eintrag: Katalog.Eintrag
    let seiten: CGFloat
    @Environment(\.inhalte) private var inhalte
    @Environment(\.archiv) private var archiv
    var body: some View {
        if katalog.hatPoster { Poster(titel: eintrag.titel, url: inhalte.poster(zu: eintrag.wiki)).accessibilityHidden(true) }
        else {
            Farbe.flaeche.aspectRatio(seiten, contentMode: .fit).overlay {
                if let archiv, let n = archiv.nummer(eigen: "k:\(katalog.id)/\(eintrag.id)"), archiv.koepfe[n].bild != nil { Vorschaubild(kopf: archiv.koepfe[n]) }
                else { Bereichsslimely(bereich: katalog.bereich, titel: [katalog.titel, eintrag.titel]).padding(8) }
            }
            .clipShape(.rect(cornerRadius: 12))
        }
    }
}

struct Seitenliste: View {
    let koepfe: [Seitenkopf]
    var wert: (Seitenkopf) -> String? = { _ in nil }
    @AppStorage("listenart") private var art = Listenart.zeilen

    var body: some View {
        switch art {
        case .zeilen: LazyVStack(spacing: 0) { ForEach(koepfe) { SeitenZeile(kopf: $0, wert: wert($0)) } }
        case .raster: LazyVGrid(columns: [.init(.adaptive(minimum: 104), spacing: 12, alignment: .top)], spacing: 20) { ForEach(koepfe) { Seitenkachel(kopf: $0, wert: wert($0), gross: false) } }
        case .gross: LazyVStack(spacing: 32) { ForEach(koepfe) { Seitenkachel(kopf: $0, wert: wert($0), gross: true) } }
        }
    }
}

struct Seitenkachel: View {
    let kopf: Seitenkopf
    let wert: String?
    let gross: Bool
    @Environment(\.inhalte) private var inhalte

    var body: some View {
        NavigationLink(value: Ziel.artikel(kopf.nr)) {
            VStack(alignment: .leading, spacing: 6) {
                if let p = inhalte.poster(zu: kopf.titel) {
                    Poster(titel: kopf.titel, url: p).accessibilityHidden(true).frame(maxWidth: gross ? 260 : .infinity)
                } else {
                    Farbe.flaeche.aspectRatio(gross ? 1.5 : 1, contentMode: .fit).overlay { Vorschaubild(kopf: kopf) }.clipShape(.rect(cornerRadius: gross ? 18 : 12))
                }
                Text(kopf.titel).font(.saira(gross ? .title3 : .footnote, fett: true)).lineLimit(gross ? nil : 2)
                if gross, !kopf.unten.isEmpty { Text(kopf.unten).foregroundStyle(Farbe.leise) }
                if let wert { Text(wert).font(.saira(.footnote)).monospacedDigit().foregroundStyle(Farbe.leise) }
            }
            .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Alles, was du geöffnet hast, nach Tagen
struct VerlaufAnsicht: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(\.archiv) private var archiv
    @Environment(AppModell.self) private var modell
    @State private var suche = ""
    @State private var fragt = false

    var body: some View {
        let tage = modell.stand.verlauf(suche: suche)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0, pinnedViews: .sectionHeaders) {
                ForEach(tage, id: \.tag) { t in
                    Section {
                        ForEach(t.besuche) { b in
                            zeile(b).contextMenu { Button("Aus dem Verlauf löschen", systemImage: "trash", role: .destructive) { modell.stand.verlaufLoeschen(b) } }
                            Divider()
                        }
                    } header: {
                        Text(name(t.tag)).font(.saira(.title3, fett: true)).accessibilityAddTraits(.isHeader)
                            .padding(.vertical, 10).frame(maxWidth: .infinity, alignment: .leading).background(Farbe.grund)
                    }
                }
            }
            .padding(.horizontal, 24).padding(.bottom, 24)
            if tage.isEmpty {
                if suche.isEmpty { ContentUnavailableView("Noch nichts gelesen", systemImage: "clock", description: Text("Hier landet jede Seite, die du öffnest.")) }
                else { ContentUnavailableView.search(text: suche) }
            }
        }
        .background(Farbe.grund)
        .navigationTitle("Verlauf").navigationBarTitleDisplayMode(.inline)
        .searchable(text: $suche, placement: .navigationBarDrawer(displayMode: .always), prompt: "Im Verlauf suchen")
        .toolbar { if !modell.stand.verlauf.isEmpty { Button("Alles löschen", systemImage: "trash") { fragt = true } } }
        .confirmationDialog("Den ganzen Verlauf löschen?", isPresented: $fragt, titleVisibility: .visible) { Button("Löschen", role: .destructive) { modell.stand.verlaufLoeschen() } }
    }

    private func name(_ d: Date) -> String {
        if Calendar.current.isDateInToday(d) { return "Heute" }
        if Calendar.current.isDateInYesterday(d) { return "Gestern" }
        return d.formatted(.dateTime.locale(Locale(identifier: "de_DE")).weekday(.wide).day().month(.wide))
    }

    @ViewBuilder private func zeile(_ b: Lernstand.Besuch) -> some View {
        if let z = ziel(b.ziel) {
            NavigationLink(value: z) {
                HStack(spacing: 12) {
                    if case let .artikel(n) = z, let archiv { Vorschau(kopf: archiv.koepfe[n], seite: 44) }
                    else { Bereichsslimely(bereich: bereich(z), titel: [b.titel]).frame(width: 52) }
                    Text(b.titel).font(.saira(.body, fett: true)).multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    Text(b.am.formatted(.dateTime.locale(Locale(identifier: "de_DE")).hour().minute())).font(.saira(.footnote)).monospacedDigit().foregroundStyle(Farbe.leise)
                }
                .padding(.vertical, 6).frame(minHeight: 56)
            }
        }
    }

    private func bereich(_ z: Ziel) -> String? {
        switch z {
        case let .thema(id): inhalte.bereich(von: id)?.id
        case let .eintrag(k, _): inhalte.kataloge.first { $0.id == k }?.bereich
        case let .schnellkurs(id): inhalte.schnellkurse.first { $0.id == id }?.bereich
        default: nil
        }
    }

    private func ziel(_ s: String) -> Ziel? {
        let r = String(s.dropFirst(2))
        switch s.prefix(2) {
        case "t:": return inhalte.thema(r) == nil ? nil : .thema(r)
        case "w:": return archiv?.kopf(titel: r).map { .artikel($0.nr) }
        case "m:": return .schnellkurs(r)
        case "l:": return Lehrbuch.lektion(r) == nil ? nil : .lektion(r)
        case "p:": return Playbook.app.karte(r) == nil ? nil : .karte(r)
        case "k:":
            let z = r.split(separator: "/").map(String.init)
            return z.count == 2 ? .eintrag(z[0], z[1]) : nil
        default: return nil
        }
    }
}
