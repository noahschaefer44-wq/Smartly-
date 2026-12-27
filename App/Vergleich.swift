import SmartlyCore
import SwiftUI

struct VergleichAnsicht: View {
    @State var links: Int
    @State var rechts: Int?
    @Environment(\.archiv) private var archiv
    @State private var waehlt = false
    @State private var a: Artikel?
    @State private var b: Artikel?

    var body: some View {
        ScrollView {
            if let archiv {
                VStack(alignment: .leading, spacing: 28) {
                    HStack(alignment: .top, spacing: 12) {
                        karte(archiv.koepfe[links], a)
                        if let rechts { karte(archiv.koepfe[rechts], b).onTapGesture { waehlt = true } } else {
                            Button { waehlt = true } label: {
                                VStack(spacing: 8) {
                                    Image(systemName: "plus").font(.title2)
                                    Text("Womit?").font(.saira(.body, fett: true))
                                }
                                .frame(maxWidth: .infinity, minHeight: 150).background(Farbe.flaeche, in: .rect(cornerRadius: 14))
                            }
                        }
                    }
                    if let a, a.werte.isEmpty { generationen(archiv, links) { links = $0 } }
                    if let b, let r = rechts, b.werte.isEmpty { generationen(archiv, r) { rechts = $0 } }
                    if let a, let b, let rechts {
                        let v = Vergleich(a, b)
                        if let m = v.masse {
                            Block(titel: "In echter Größe") {
                                Groessenbild(links: m.links, rechts: m.rechts, auto: archiv.bereich(von: links) == "autos" && archiv.bereich(von: rechts) == "autos")
                                HStack(spacing: 20) {
                                    Label(archiv.koepfe[links].titel, systemImage: "circle.fill").foregroundStyle(Farbe.slimely)
                                    Label(archiv.koepfe[rechts].titel, systemImage: "circle.fill").foregroundStyle(Farbe.orange)
                                }
                                .font(.saira(.footnote, fett: true)).lineLimit(1)
                            }
                        }
                        Block(titel: "Daten") { tabelle(v) }
                        Button("Anderes wählen") { waehlt = true }.buttonStyle(HauptKnopf())
                    }
                }
                .padding(20)
            }
        }
        .background(Farbe.grund)
        .navigationTitle("Vergleich").navigationBarTitleDisplayMode(.inline)
        .task(id: links) { a = archiv?.artikel(links) }
        .task(id: rechts) { b = rechts.flatMap { archiv?.artikel($0) } }
        .sheet(isPresented: $waehlt) { SeitenWahl(rubrik: archiv.map { $0.koepfe[links].rubrik }) { rechts = $0 } }
    }

    private func karte(_ k: Seitenkopf, _ x: Artikel?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Group {
                if let b = x?.bilder.first { Color.clear.overlay { Archivbild(bild: b).scaledToFill() }.clipped() } else { Farbe.flaeche }
            }
            .frame(height: 110).clipShape(.rect(cornerRadius: 14))
            Text(k.titel).font(.saira(.body, fett: true)).lineLimit(3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Für „VW Golf“ gibt es keine Maße, für „VW Golf IV“ schon.
    @ViewBuilder private func generationen(_ archiv: Archiv, _ nr: Int, _ waehle: @escaping (Int) -> Void) -> some View {
        let g = archiv.genauer(als: nr)
        if !g.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Welcher \(archiv.koepfe[nr].titel)?").font(.saira(.body, fett: true))
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(g.prefix(14)) { k in
                            Button(k.titel.replacingOccurrences(of: archiv.koepfe[nr].titel + " ", with: "")) { waehle(k.nr) }
                                .font(.saira(.subheadline, fett: true)).padding(.horizontal, 14).frame(minHeight: 44).background(Farbe.flaeche, in: .capsule)
                        }
                    }
                }
            }
        }
    }

    private func tabelle(_ v: Vergleich) -> some View {
        VStack(spacing: 0) {
            ForEach(v.zeilen, id: \.self) { z in
                VStack(alignment: .leading, spacing: 4) {
                    Text(z.was).font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                    HStack(alignment: .top, spacing: 12) {
                        Text(z.links).font(.saira(.body, fett: z.groesser == -1)).frame(maxWidth: .infinity, alignment: .leading)
                        Text(z.rechts).font(.saira(.body, fett: z.groesser == 1)).frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.vertical, 9).accessibilityElement(children: .combine)
                Divider()
            }
            if v.zeilen.isEmpty { Text("Die beiden Steckbriefe haben keine gemeinsamen Angaben. Bei Übersichtsseiten hilft es, eine einzelne Generation zu wählen.").foregroundStyle(Farbe.leise) }
        }
    }
}

/// Beide Umrisse im selben Maßstab übereinander, unten ein Meterstab.
private struct Groessenbild: View {
    let links: (Double, Double)
    let rechts: (Double, Double)
    let auto: Bool

    var body: some View {
        let breit = max(links.0, rechts.0), hoch = max(links.1, rechts.1)
        Canvas { ctx, g in
            let f = min(g.width / breit, (g.height - 26) / hoch), boden = g.height - 24
            for (m, farbe) in [(links, Farbe.slimely), (rechts, Farbe.orange)] {
                let r = CGRect(x: 0, y: boden - m.1 * f, width: m.0 * f, height: m.1 * f)
                let p = auto ? Self.auto(r) : Path(roundedRect: r, cornerRadius: 4)
                ctx.fill(p, with: .color(farbe.opacity(0.16)))
                ctx.stroke(p, with: .color(farbe), lineWidth: 2.5)
            }
            let schritt = breit > 100 ? 50.0 : breit > 30 ? 10 : breit > 8 ? 5 : breit > 2 ? 1 : 0.2
            var x = 0.0
            while x <= breit + 0.001 {
                ctx.fill(Path(CGRect(x: x * f, y: boden + 4, width: 1, height: 5)), with: .color(Farbe.leise))
                ctx.draw(Text(Zahlen.schreibe(x) + " m").font(.saira(.caption2)).foregroundStyle(Farbe.leise), at: CGPoint(x: x * f, y: boden + 10), anchor: x == 0 ? .topLeading : .top)
                x += schritt
            }
        }
        .frame(height: auto ? 170 : 200)
        .accessibilityLabel("Umrisse im selben Maßstab, \(Zahlen.schreibe(links.0)) und \(Zahlen.schreibe(rechts.0)) Meter lang")
    }

    /// Allgemeiner Autoumriss von der Seite. Er zeigt die Maße, nicht das genaue Modell.
    private static func auto(_ r: CGRect) -> Path {
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height) }
        let rad = r.height * 0.22
        var w = Path()
        w.move(to: p(0.01, 0.82))
        w.addLine(to: p(0.0, 0.58))
        w.addQuadCurve(to: p(0.06, 0.47), control: p(0.01, 0.49))
        w.addLine(to: p(0.27, 0.40))
        w.addQuadCurve(to: p(0.47, 0.0), control: p(0.38, 0.02))
        w.addLine(to: p(0.66, 0.02))
        w.addQuadCurve(to: p(0.88, 0.38), control: p(0.80, 0.06))
        w.addLine(to: p(0.98, 0.44))
        w.addQuadCurve(to: p(1.0, 0.70), control: p(1.0, 0.52))
        w.addLine(to: p(0.99, 0.84))
        w.closeSubpath()
        for x in [0.19, 0.80] {
            let m = CGPoint(x: r.minX + x * r.width, y: r.maxY - rad)
            w.addEllipse(in: CGRect(x: m.x - rad, y: m.y - rad, width: rad * 2, height: rad * 2))
        }
        return w
    }
}

/// Zweite Seite aussuchen, zuerst aus derselben Rubrik
private struct SeitenWahl: View {
    let rubrik: Int?
    let gewaehlt: (Int) -> Void
    @Environment(\.archiv) private var archiv
    @Environment(\.dismiss) private var zu
    @State private var suche = ""

    var body: some View {
        NavigationStack {
            List(suche.isEmpty ? Array((rubrik.flatMap { archiv?.seiten(in: $0) } ?? []).prefix(80)) : archiv?.suche(suche) ?? []) { k in
                Button { gewaehlt(k.nr); zu() } label: {
                    HStack(spacing: 12) {
                        Vorschau(kopf: k, seite: 48)
                        VStack(alignment: .leading) {
                            Text(k.titel).font(.saira(.body, fett: true))
                            Text(k.unten).font(.saira(.footnote)).foregroundStyle(Farbe.leise).lineLimit(1)
                        }
                    }
                }
            }
            .listStyle(.plain)
            .searchable(text: $suche, placement: .navigationBarDrawer(displayMode: .always), prompt: "Alles durchsuchen")
            .navigationTitle("Vergleichen mit").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Abbrechen") { zu() } }
        }
    }
}
