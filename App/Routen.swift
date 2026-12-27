import SmartlyCore
import SwiftUI

/// Wege auf der Karte, Station für Station: Fluchten, Feldzüge, Seereisen.
struct RoutenListe: View {
    @Environment(\.inhalte) private var inhalte
    var bereich: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(inhalte.routen.filter { bereich == nil || $0.bereich == bereich }) { r in
                    NavigationLink(value: Ziel.route(r.id)) { Zeile(titel: r.titel, unten: "\(r.orte.count) Stationen", slimely: inhalte.bereiche.first { $0.id == r.bereich }?.slimely) }
                    Divider()
                }
            }
            .padding(.horizontal, 24)
        }
        .background(Farbe.grund)
        .navigationTitle("Routen").navigationBarTitleDisplayMode(.inline)
    }
}

struct RoutenAnsicht: View {
    let id: String
    @Environment(\.inhalte) private var inhalte
    @Environment(\.archiv) private var archiv
    @Environment(\.accessibilityReduceMotion) private var ruhig
    @State private var stelle = 0
    /// Läuft beim Weiterschalten von 0 bis 1 und zieht die Linie nach.
    @State private var weg = 1.0

    var body: some View {
        if let r = inhalte.routen.first(where: { $0.id == id }) {
            VStack(spacing: 0) {
                RoutenKarte(karte: inhalte.welt, route: r, stelle: stelle, deutsch: inhalte.deutschland.umriss, weg: weg)
                    .overlay(alignment: .top) { Rectangle().fill(Farbe.linie).frame(height: 1) }
                TabView(selection: $stelle) {
                    ForEach(r.orte.indices, id: \.self) { i in
                        ScrollView {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("\(i + 1) von \(r.orte.count)").font(.saira(.footnote)).foregroundStyle(Farbe.leise).monospacedDigit()
                                Text(r.orte[i].name).font(.saira(.title2, fett: true)).accessibilityAddTraits(.isHeader)
                                Text(r.orte[i].text).font(.saira(.title3))
                                if i == r.orte.count - 1, let k = archiv?.koepfe.first(where: { $0.titel == r.artikel }) {
                                    NavigationLink(value: Ziel.artikel(k.nr)) { Zeile(titel: "Mehr: \(k.titel)") }
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading).padding(24)
                        }
                        .tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never)).frame(height: 250)
                Button(stelle + 1 < r.orte.count ? "Weiter" : "Von vorn") { withAnimation { stelle = stelle + 1 < r.orte.count ? stelle + 1 : 0 } }
                    .buttonStyle(HauptKnopf()).padding(.horizontal, 24).padding(.bottom, 12)
            }
            .background(Farbe.grund)
            .navigationTitle(r.titel).navigationBarTitleDisplayMode(.inline)
            .onChange(of: stelle) { alt, neu in
                guard neu > alt, !ruhig else { weg = 1; return }
                weg = 0
                withAnimation(.easeInOut(duration: 0.9)) { weg = 1 }
            }
            .onAppear { if let n = UserDefaults.standard.string(forKey: "station").flatMap(Int.init) { stelle = min(n, r.orte.count - 1) } }
        }
    }
}

private struct RoutenKarte: View, Animatable {
    let karte: Weltkarte
    let route: Route
    let stelle: Int
    /// Grenzen der Bundesländer im Maß der Weltkarte, zwanzigfach
    let deutsch: [[Int]]
    var weg: Double
    var animatableData: Double { get { weg } set { weg = newValue } }

    var body: some View {
        Canvas { ctx, g in
            let p = route.orte.map { karte.punkt(breitengrad: $0.breite, laengengrad: $0.laenge) }
            let minX = p.map(\.x).min()!, maxX = p.map(\.x).max()!, minY = p.map(\.y).min()!, maxY = p.map(\.y).max()!
            let f = min(g.width / max(28, (maxX - minX) * 1.35), g.height / max(28, (maxY - minY) * 1.5))
            let v = CGPoint(x: g.width / 2 - (minX + maxX) / 2 * f, y: g.height / 2 - (minY + maxY) / 2 * f)
            func ort(_ i: Int) -> CGPoint { CGPoint(x: p[i].x * f + v.x, y: p[i].y * f + v.y) }
            let sicht = CGRect(origin: .zero, size: g)
            for l in karte.laender {
                var fl = Path()
                for r in l.ringe {
                    var teil = Path()
                    teil.move(to: CGPoint(x: Double(r[0]) * f + v.x, y: Double(r[1]) * f + v.y))
                    for i in stride(from: 2, to: r.count, by: 2) { teil.addLine(to: CGPoint(x: Double(r[i]) * f + v.x, y: Double(r[i + 1]) * f + v.y)) }
                    teil.closeSubpath()
                    if teil.boundingRect.intersects(sicht) { fl.addPath(teil) }
                }
                ctx.fill(fl, with: .color(Farbe.flaeche), style: .init(eoFill: true))
                ctx.stroke(fl, with: .color(Color(white: 0.8)), lineWidth: 1)
            }
            if f > 1.2 {
                var laender = Path()
                for r in deutsch {
                    laender.move(to: CGPoint(x: Double(r[0]) / 20 * f + v.x, y: Double(r[1]) / 20 * f + v.y))
                    for i in stride(from: 2, to: r.count, by: 2) { laender.addLine(to: CGPoint(x: Double(r[i]) / 20 * f + v.x, y: Double(r[i + 1]) / 20 * f + v.y)) }
                    laender.closeSubpath()
                }
                ctx.stroke(laender, with: .color(Color(white: 0.8)), lineWidth: 1)
            }
            var linie = Path()
            linie.move(to: ort(0))
            for i in 1..<max(1, stelle + 1) where i < p.count {
                let (a, b) = (ort(i - 1), ort(i)), t = i == stelle ? weg : 1, rund = karte.breite * f
                if abs(route.orte[i].laenge - route.orte[i - 1].laenge) > 180 {
                    // Über die Datumsgrenze: links hinaus und rechts wieder herein, oder umgekehrt
                    let r: CGFloat = b.x > a.x ? -1 : 1
                    linie.addLine(to: CGPoint(x: a.x + (b.x + r * rund - a.x) * t, y: a.y + (b.y - a.y) * t))
                    if t > 0.5 { linie.move(to: CGPoint(x: a.x - r * rund, y: a.y)); linie.addLine(to: CGPoint(x: a.x - r * rund + (b.x - a.x + r * rund) * t, y: a.y + (b.y - a.y) * t)) }
                    if t == 1 { linie.move(to: b) }
                } else {
                    linie.addLine(to: CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t))
                }
            }
            ctx.stroke(linie, with: .color(Farbe.slimely), style: .init(lineWidth: 4, lineCap: .round, lineJoin: .round))
            for i in p.indices {
                let o = ort(i), da = i <= stelle, r: CGFloat = i == stelle ? 9 : 5
                let k = Path(ellipseIn: CGRect(x: o.x - r, y: o.y - r, width: r * 2, height: r * 2))
                ctx.fill(k, with: .color(i == stelle ? Farbe.orange : da ? Farbe.text : .white))
                ctx.stroke(k, with: .color(da ? .white : Farbe.leise), lineWidth: 2)
            }
            var belegt = [CGRect(x: ort(stelle).x - 20, y: ort(stelle).y - 20, width: 190, height: 40)]
            for i in p.indices where i < stelle && route.orte[i].name != route.orte[stelle].name {
                let n = ctx.resolve(Text(route.orte[i].name).font(.saira(.footnote)).foregroundStyle(Farbe.leise)), q = n.measure(in: CGSize(width: 150, height: 20))
                let r = CGRect(x: min(max(4, ort(i).x - q.width / 2), g.width - q.width - 4), y: ort(i).y + 8, width: q.width, height: q.height)
                guard !belegt.contains(where: { $0.intersects(r) }) else { continue }
                belegt.append(r)
                ctx.draw(n, in: r)
            }
            let o = ort(stelle), links = o.x > g.width * 0.6
            let t = ctx.resolve(Text(route.orte[stelle].name).font(.saira(.subheadline, fett: true)).foregroundStyle(Farbe.text))
            let m = t.measure(in: CGSize(width: 200, height: 60)), x = links ? o.x - 16 - m.width : o.x + 16
            let kasten = CGRect(x: min(max(8, x), g.width - m.width - 8), y: o.y - m.height / 2, width: m.width, height: m.height)
            ctx.fill(Path(roundedRect: kasten.insetBy(dx: -7, dy: -3), cornerRadius: 8), with: .color(.white.opacity(0.92)))
            ctx.draw(t, in: kasten)
        }
        .background(Color(hell: 0xF6F9FC, dunkel: 0x14171C))
        .accessibilityElement().accessibilityLabel("Karte mit der Route").accessibilityValue(route.orte[stelle].name)
    }
}

/// Deutschland mit Bundesländern, umschaltbar auf Regierungsbezirke
struct DeutschlandAnsicht: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(\.archiv) private var archiv
    @State private var bezirke = UserDefaults.standard.bool(forKey: "bezirke")
    @State private var wahl: Weltkarte.Land?

    var body: some View {
        let k = inhalte.deutschland
        VStack(spacing: 12) {
            Picker("Ebene", selection: $bezirke) { Text("Bundesländer").tag(false); Text("Regierungsbezirke").tag(true) }.pickerStyle(.segmented).padding(.horizontal, 20)
            Canvas { ctx, g in
                let f = min(g.width / k.laender.breite, g.height / k.laender.hoehe), dx = (g.width - k.laender.breite * f) / 2
                func male(_ l: Weltkarte.Land, _ farbe: Color?, _ strich: Color, _ dicke: Double) {
                    var p = Path()
                    for r in l.ringe {
                        p.move(to: CGPoint(x: Double(r[0]) * f + dx, y: Double(r[1]) * f))
                        for i in stride(from: 2, to: r.count, by: 2) { p.addLine(to: CGPoint(x: Double(r[i]) * f + dx, y: Double(r[i + 1]) * f)) }
                        p.closeSubpath()
                    }
                    if let farbe { ctx.fill(p, with: .color(farbe), style: .init(eoFill: true)) }
                    ctx.stroke(p, with: .color(strich), lineWidth: dicke)
                }
                for l in k.laender.laender { male(l, l == wahl ? Farbe.orange : bezirke ? Farbe.linie : Farbe.slimely.opacity(0.45), .white, 1.5) }
                if bezirke {
                    for l in k.bezirke.laender { male(l, l == wahl ? Farbe.orange : Farbe.slimely.opacity(0.45), .white, 1) }
                    for l in k.laender.laender { male(l, nil, Farbe.text.opacity(0.5), 1) }
                }
                for l in (bezirke ? k.bezirke : k.laender).laender {
                    let kurz = l.name.replacingOccurrences(of: "Mecklenburg-Vorpommern", with: "Meckl.-Vorp.").replacingOccurrences(of: "Nordrhein-Westfalen", with: "NRW").replacingOccurrences(of: "Schleswig-Holstein", with: "Schl.-Holst.").replacingOccurrences(of: "Baden-Württemberg", with: "Baden-Württ.")
                        .replacingOccurrences(of: "franken", with: "fr.").replacingOccurrences(of: "bayern", with: "b.").replacingOccurrences(of: "Oberpfalz", with: "Oberpf.").replacingOccurrences(of: "Karlsruhe", with: "Karlsr.").replacingOccurrences(of: "Darmstadt", with: "Darmst.").replacingOccurrences(of: "Düsseldorf", with: "Düsseld.").replacingOccurrences(of: "Schwaben", with: "Schwab.").replacingOccurrences(of: "Tübingen", with: "Tüb.").replacingOccurrences(of: "Arnsberg", with: "Arnsb.").replacingOccurrences(of: "Detmold", with: "Detm.").replacingOccurrences(of: "Freiburg", with: "Freib.")
                    ctx.draw(Text(kurz).font(.saira(.caption2, fett: l == wahl)).foregroundStyle(Farbe.text), at: CGPoint(x: Double(l.mitte[0]) * f + dx, y: Double(l.mitte[1]) * f))
                }
            }
            .overlay {
                GeometryReader { g in
                    Color.clear.contentShape(.rect).onTapGesture { o in
                        let f = min(g.size.width / k.laender.breite, g.size.height / k.laender.hoehe), x = (o.x - (g.size.width - k.laender.breite * f) / 2) / f, y = o.y / f
                        wahl = (bezirke ? k.bezirke : k.laender).laender.last { $0.enthaelt(x: x, y: y) }
                    }
                }
            }
            .accessibilityElement().accessibilityLabel("Deutschlandkarte").accessibilityValue(wahl?.name ?? "nichts gewählt")
            if let w = wahl, let s = archiv?.koepfe.first(where: { $0.titel == w.kontinent }) {
                VStack(spacing: 0) { Divider(); SeitenZeile(kopf: s) }.padding(.horizontal, 20)
            } else {
                Text(bezirke ? "Regierungsbezirke gibt es nur noch in vier Bundesländern." : "Tipp ein Bundesland an.").font(.saira(.subheadline)).foregroundStyle(Farbe.leise).multilineTextAlignment(.center).padding(.horizontal, 24).frame(minHeight: 60)
            }
            Text("© EuroGeographics für die Verwaltungsgrenzen").font(.saira(.caption2)).foregroundStyle(Farbe.leise)
        }
        .padding(.vertical, 12).background(Farbe.grund)
        .navigationTitle("Deutschland").navigationBarTitleDisplayMode(.inline)
        .onChange(of: bezirke) { wahl = nil }
    }
}
