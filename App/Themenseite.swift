import SmartlyCore
import SwiftUI

struct Themenseite: View {
    let id: String
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell
    @AppStorage("stufe") private var stufe = Stufe.mittel
    @Environment(\.archiv) private var archiv
    @State private var lektion: Lektion?
    @State private var artikel: Artikel?
    @State private var vollbild: Int?

    var body: some View {
        if let t = inhalte.thema(id) {
            let s = inhalte.seiten[id], b = inhalte.bereich(von: id)
            ScrollView {
                VStack(alignment: .leading, spacing: 36) {
                    Farbkopf(titel: t.titel, oben: [b?.titel, inhalte.kurs(von: id)?.titel].compactMap { $0 }.joined(separator: " › "), farbe: Farbe.bereich(b?.id), bereich: b?.id, szene: [inhalte.kurs(von: id)?.titel ?? "", t.titel])
                    Eckdaten(zeilen: s?.steckbrief?.map { [$0.titel, $0.text] } ?? artikel?.steckbrief ?? [])
                    if let a = artikel, !a.bilder.isEmpty, s?.modelle == nil, t.werkzeug != .motor { Galerie(bilder: a.bilder, vollbild: $vollbild) } else { Medienkopf(thema: t) }
                    StufenWahl()
                    Text(t.kurz).font(.saira(.title3))
                    if let n = nummer, let x = archiv.flatMap({ inhalte.top[$0.koepfe[n].titel] }) { TopText(seite: x, auto: inhalte.bereich(von: id)?.id == "autos") }
                    if let u = t.unbekannt, s?.unbekannt == nil { Block(titel: "Kaum bekannt") { Text(u) } }
                    if let s { abschnitte(t, s) }
                    if stufe == .profi, inhalte.profi[id] != nil {
                        Block(titel: "Genauer") {
                            Text(inhalte.profi[id] ?? "")
                        }
                    }
                    if let a = artikel { ausArchiv(a, hatSteckbrief: s?.steckbrief != nil) }
                    if stufe != .einstieg, let k = inhalte.kurs(von: id), let b = inhalte.begriffe[k.id] {
                        Block(titel: "Fachbegriffe") { Tabelle(punkte: b) }
                    }
                    let lieder = inhalte.lieder(zu: id)
                    if !lieder.isEmpty { LiederBlock(lieder: lieder) }
                    if let w = t.werkzeug { WerkzeugBlock(werkzeug: w, thema: t) }
                    if let v = inhalte.vertiefungen[id] { lektionen(v) }
                    SprungBlock(thema: t)
                    debatten
                    DisclosureGroup("Kurz testen") { FragenBlock(thema: t, weitere: s?.fragen ?? []).padding(.top, 12) }
                        .font(.saira(.body)).tint(Farbe.leise)
                    schluss(t, s)
                }
                .padding(.horizontal, 24).padding(.bottom, 88)
            }
            .overlay(alignment: .bottomTrailing) { SlimelyEcke(wissen: wissen(t, s), bereich: b?.id, titel: [inhalte.kurs(von: id)?.titel ?? "", t.titel]) }
            .task(id: archiv == nil) { if let n = nummer { artikel = archiv?.artikel(n) } }
            .fullScreenCover(item: $vollbild) { n in if let a = artikel { Vollbild(bilder: a.bilder, start: n) } }
            .background(Farbe.grund)
            .navigationTitle(t.titel).navigationBarTitleDisplayMode(.inline)
            .farbseite(Farbe.bereich(b?.id), t.titel)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    HoerKnopf(titel: t.titel) { hoertext(t, s) }
                    let gemerkt = modell.stand.gemerkt.contains(id)
                    Button(gemerkt ? "Nicht mehr merken" : "Merken", systemImage: gemerkt ? "bookmark.fill" : "bookmark") { modell.stand.merke(id) }
                }
            }
            .onAppear { modell.stand.geoeffnet(id); modell.stand.besucht("t:" + id, t.titel) }
            .fullScreenCover(item: $lektion) { l in
                if let v = inhalte.vertiefungen[id] { LektionAnsicht(vertiefung: v, lektion: l) }
            }
        }
    }

    private var nummer: Int? { archiv?.nummer(eigen: "t:" + id) }

    private func wissen(_ t: Thema, _ s: Seite?) -> Seitenwissen {
        if let archiv, let n = nummer, let a = artikel { return .init(kopf: archiv.koepfe[n], artikel: a, inhalte: inhalte, archiv: archiv) }
        return .init(titel: t.titel, absaetze: [t.kurz, t.unbekannt ?? "", inhalte.profi[id] ?? ""], kritik: s?.schlecht ?? [], dafuer: s?.gut ?? [])
    }

    private func hoertext(_ t: Thema, _ s: Seite?) -> [String] {
        [t.titel + ".", t.kurz, t.unbekannt ?? "", stufe == .profi ? inhalte.profi[id] ?? "" : ""].filter { !$0.isEmpty }
            + (artikel?.auswahl(stufe).compactMap { b in if case .bild = b { nil } else if case .tabelle = b { nil } else { b.text } } ?? [])
    }

    /// Steckbrief und Text aus dem Wikipedia-Archiv, wenn der eigene Text nicht so weit reicht
    @ViewBuilder private func ausArchiv(_ a: Artikel, hatSteckbrief: Bool) -> some View {
        if !hatSteckbrief, !a.steckbrief.isEmpty {
            Block(titel: "Steckbrief") { Tabelle(punkte: a.steckbrief.prefix(stufe == .einstieg ? 6 : 40).compactMap { $0.count == 2 ? Punkt(titel: $0[0], text: $0[1]) : nil }) }
        }
        if stufe != .einstieg {
            VStack(alignment: .leading, spacing: 16) {
                Text("Ausführlich").font(.saira(.title2, fett: true)).accessibilityAddTraits(.isHeader)
                ArtikelText(artikel: a, stufe: stufe, vollbild: $vollbild)
                Text("Aus der deutschen Wikipedia, CC BY-SA 4.0").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
            }
        }
        if a.steckbrief.count > 3, let n = nummer { NavigationLink(value: Ziel.vergleich(n, nil)) { Zeile(titel: "Vergleichen", unten: "Zwei Seiten nebeneinander, mit echten Maßen") } }
    }

    @ViewBuilder private func abschnitte(_ t: Thema, _ s: Seite) -> some View {
        if stufe.zeigt(.steckbrief), let p = s.steckbrief { Block(titel: t.typ.titel(.steckbrief)) { Tabelle(punkte: p) } }
        if stufe.zeigt(.zeitstrahl), let p = s.zeitstrahl { Block(titel: t.typ.titel(.zeitstrahl)) { Zeitleiste(punkte: p) } }
        if stufe.zeigt(.aufbau), let p = s.aufbau { Block(titel: t.typ.titel(.aufbau)) { Tabelle(punkte: p) } }
        if stufe.zeigt(.varianten), let p = s.varianten { Block(titel: t.typ.titel(.varianten)) { Tabelle(punkte: p) } }
        if stufe.zeigt(.wertung), s.hat(.wertung) {
            Block(titel: t.typ.titel(.wertung)) {
                ForEach(s.gut ?? [], id: \.self) { Label($0, systemImage: "plus").labelStyle(.titleAndIcon) }
                ForEach(s.schlecht ?? [], id: \.self) { Label($0, systemImage: "minus").foregroundStyle(Farbe.leise) }
            }
        }
        if let p = s.unbekannt { Block(titel: t.typ.titel(.unbekannt)) { Absaetze(punkte: p) } }
        if let g = s.geschichte { Block(titel: g.titel) { Text(g.text) } }
        if let p = s.verwandt { Block(titel: t.typ.titel(.verwandt)) { Absaetze(punkte: p) } }
        if let o = s.original {
            Block(titel: o.titel) {
                Text(o.text).font(.saira(.title3)).lineSpacing(4)
                    .padding(.leading, 16).overlay(alignment: .leading) { Rectangle().fill(Farbe.slimely).frame(width: 2) }
            }
        }
    }

    private func lektionen(_ v: Vertiefung) -> some View {
        Block(titel: "Schritt für Schritt") {
            VStack(spacing: 0) {
                ForEach(v.lektionen) { l in
                    Button { lektion = l } label: { Zeile(titel: l.titel, unten: "\(l.schritte.count) Schritte", fertig: modell.stand.fertig.contains(l.id)) }
                    Divider()
                }
            }
        }
    }

    @ViewBuilder private var debatten: some View {
        let d = inhalte.debatten(zu: id)
        if !d.isEmpty {
            Block(titel: "Debattieren") {
                ForEach(d) { d in NavigationLink(value: Ziel.debatte(d.id)) { Zeile(titel: d.frage, slimely: "reden") } }
            }
        }
    }

    @ViewBuilder private func schluss(_ t: Thema, _ s: Seite?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let n = inhalte.nach(id) {
                NavigationLink(value: Ziel.thema(n.id)) { Zeile(titel: "Weiter im Kurs: \(n.titel)") }
                Divider()
            }
            QuellenZeile(quellen: s?.quellen ?? [])
            Weiterlinks(wiki: t.wiki, titel: t.titel)
        }
    }
}

/// Oben auf der Seite: 3D-Modell, Bild, Karte oder, solange nichts da ist, Slimely in der passenden Verkleidung.
struct Medienkopf: View {
    let thema: Thema
    @Environment(\.inhalte) private var inhalte

    var body: some View {
        if let m = inhalte.seiten[thema.id]?.modelle {
            AutoAnsicht(namen: m)
        } else if thema.werkzeug == .motor {
            MotorAnsicht(start: 0, startTeil: "Kolben", namen: inhalte.motorTeile)
        } else if let bild = UIImage(named: thema.id) {
            Image(uiImage: bild).resizable().scaledToFit().clipShape(.rect(cornerRadius: 16)).accessibilityLabel(thema.titel)
        } else {
            Bereichsslimely(bereich: inhalte.bereich(von: thema.id)?.id, titel: [thema.titel])
                .frame(maxWidth: .infinity).frame(height: 180).padding(.vertical, 12)
                .background(Farbe.flaeche, in: .rect(cornerRadius: 20))
        }
    }
}

struct Tabelle: View {
    let punkte: [Punkt]
    var body: some View {
        VStack(spacing: 0) {
            ForEach(punkte, id: \.self) { p in
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 16) {
                        Text(p.titel).foregroundStyle(Farbe.leise).frame(width: 116, alignment: .leading)
                        wert(p).frame(minWidth: 140, maxWidth: .infinity, alignment: .leading)
                    }
                    VStack(alignment: .leading, spacing: 4) { Text(p.titel).foregroundStyle(Farbe.leise); wert(p) }
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, 10)
                .accessibilityElement(children: .combine)
                Divider()
            }
        }
    }

    @ViewBuilder private func wert(_ p: Punkt) -> some View {
        if let t = p.thema { NavigationLink(value: Ziel.thema(t)) { Text(p.text).underline().multilineTextAlignment(.leading) } }
        else { Text(p.text) }
    }
}

private struct Zeitleiste: View {
    let punkte: [Punkt]
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(punkte.enumerated()), id: \.offset) { n, p in
                HStack(alignment: .top, spacing: 14) {
                    VStack(spacing: 0) {
                        Circle().fill(Farbe.slimely).frame(width: 10, height: 10).padding(.top, 7)
                        Rectangle().fill(n + 1 == punkte.count ? .clear : Farbe.linie).frame(width: 2)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(p.titel).font(.saira(.body, fett: true)).monospacedDigit()
                        Text(p.text)
                    }
                    .padding(.bottom, 18)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

private struct Absaetze: View {
    let punkte: [Punkt]
    var body: some View {
        ForEach(punkte, id: \.self) { p in
            VStack(alignment: .leading, spacing: 2) {
                if let t = p.thema {
                    NavigationLink(value: Ziel.thema(t)) { Text(p.titel).font(.saira(.body, fett: true)).underline() }.frame(minHeight: 44)
                } else {
                    Text(p.titel).font(.saira(.body, fett: true))
                }
                Text(p.text)
            }
        }
    }
}

/// Wohin das Gespräch weitergehen kann, dazu der bisherige Gesprächsfaden.
private struct SprungBlock: View {
    let thema: Thema
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell

    var body: some View {
        Block(titel: "Denksprünge") {
            if modell.stand.faden.count > 1, modell.stand.faden.last == thema.id {
                VStack(alignment: .leading, spacing: 4) {
                    Text(modell.stand.faden.compactMap { inhalte.thema($0)?.titel }.joined(separator: " › "))
                        .font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                    if modell.stand.faeden.contains(modell.stand.faden) {
                        Text("Gespeichert").font(.saira(.footnote, fett: true)).foregroundStyle(Farbe.leise).frame(minHeight: 44)
                    } else {
                        Button("Gesprächsfaden speichern") { modell.stand.fadenSpeichern() }
                            .font(.saira(.footnote, fett: true)).frame(minHeight: 44)
                    }
                }
            }
            VStack(spacing: 0) {
                ForEach(inhalte.netz.nachbarn(thema.id), id: \.id) { n in
                    if let z = inhalte.thema(n.id) {
                        NavigationLink(value: Ziel.thema(n.id)) {
                            HStack(spacing: 12) {
                                Bereichsslimely(bereich: inhalte.bereich(von: n.id)?.id).frame(width: 56)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("„\(n.satz)“")
                                    Text(z.titel).font(.saira(.footnote, fett: true)).foregroundStyle(Farbe.leise)
                                }
                                .multilineTextAlignment(.leading)
                                Spacer(minLength: 0)
                                Image(systemName: "arrow.turn.up.right").foregroundStyle(Farbe.slimely).accessibilityHidden(true)
                            }
                            .padding(.vertical, 10).contentShape(.rect)
                        }
                        .simultaneousGesture(TapGesture().onEnded { modell.stand.gesprungen(von: thema.id, zu: n.id) })
                        Divider()
                    }
                }
            }
        }
    }
}

private struct FragenBlock: View {
    let thema: Thema
    let weitere: [Zusatzfrage]
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell
    @State private var nr = 0
    @State private var beantwortet = false

    var body: some View {
        Block(titel: weitere.isEmpty ? "Frage dazu" : "Frage \(nr + 1) von \(weitere.count + 1)") {
            if let s = inhalte.aufgabe(lektion: thema.id, schritt: nr) {
                SchrittAnsicht(schritt: s) { r in
                    beantwortet = true
                    modell.stand.thema(thema.id, schritt: nr, richtig: r)
                }
                .id(nr)
                if beantwortet, nr < weitere.count {
                    Button("Nächste Frage") { nr += 1; beantwortet = false }.buttonStyle(HauptKnopf())
                }
            }
        }
        .sensoryFeedback(.success, trigger: beantwortet) { _, neu in neu }
    }
}
