import SmartlyCore
import SwiftUI

/// Die ganze Welt als eigener Tab: Land antippen und sehen, was dazu im Verzeichnis steht.
struct KartenAnsicht: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(\.archiv) private var archiv
    @State private var pfad: [Ziel] = []
    @State private var auswahl: Weltkarte.Land?
    @State private var filter: Kartenfilter = Kartenfilter(rawValue: UserDefaults.standard.string(forKey: "kartenfilter") ?? "") ?? .alles

    var body: some View {
        NavigationStack(path: $pfad) {
            VStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Kartenfilter.allCases, id: \.self) { f in
                            Button(f.name) { filter = f }.font(.saira(.subheadline, fett: true))
                                .foregroundStyle(filter == f ? Farbe.grund : Farbe.text).padding(.horizontal, 14).frame(minHeight: 44)
                                .background(filter == f ? Farbe.text : Farbe.flaeche, in: .capsule)
                                .accessibilityAddTraits(filter == f ? .isSelected : [])
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.vertical, 8)
                WeltAnsicht(karte: inhalte.welt, zahlen: zahlen, orte: orte, auswahl: $auswahl) { pfad.append(.artikel($0)) }
                unten
            }
            .background(Farbe.grund)
            .navigationTitle("Karte").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Menu("Mehr Karten", systemImage: "map") {
                    Button("Routen", systemImage: "point.topleft.down.to.point.bottomright.curvepath") { pfad.append(.routen(nil)) }
                    Button("Deutschland", systemImage: "square.grid.3x3") { pfad.append(.deutschland) }
                    Button("Zeitmaschine", systemImage: "clock.arrow.circlepath") { pfad.append(.zeitmaschine(1989)) }
                }
            }
            .mitZielen()
            .task(id: archiv == nil) { if auswahl == nil, let l = UserDefaults.standard.string(forKey: "land") { auswahl = inhalte.welt.laender.first { $0.id == l } } }
        }
    }

    private func passt(_ k: Seitenkopf) -> Bool { archiv.map { filter.bereiche.isEmpty || filter.bereiche.contains($0.rubriken[k.rubrik].bereich) } ?? false }

    private var zahlen: [String: Int] {
        guard let archiv else { return [:] }
        var z: [String: Int] = [:]
        for l in inhalte.welt.laender { z[l.id] = filter.bereiche.isEmpty ? archiv.anzahl(imLand: l.id) : archiv.imLand(l.id).lazy.filter(passt).count }
        return z
    }

    private var orte: [Seitenkopf] { filter.bereiche.isEmpty ? [] : Array((archiv?.orte(filter.bereiche) ?? []).prefix(400)) }

    @ViewBuilder private var unten: some View {
        if let l = auswahl, let archiv {
            let seiten = archiv.imLand(l.id).filter(passt)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(l.name).font(.saira(.title2, fett: true))
                            Text("\(Zahlen.schreibe(Double(l.ew))) Einwohner, \(seiten.count) Seiten").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                        }
                        Spacer()
                        Button("Schließen", systemImage: "xmark") { auswahl = nil }.labelStyle(.iconOnly).frame(width: 44, height: 44)
                    }
                    .padding(.top, 14).padding(.bottom, 4)
                    ForEach(seiten.prefix(120)) { SeitenZeile(kopf: $0) }
                    if seiten.isEmpty { Text("Dazu steht hier nichts im Verzeichnis.").foregroundStyle(Farbe.leise).padding(.vertical, 20) }
                }
                .padding(.horizontal, 20)
            }
            .overlay(alignment: .top) { Rectangle().fill(Farbe.linie).frame(height: 1) }
        } else {
            Text(archiv == nil ? "Das Verzeichnis lädt" : "Je dunkler ein Land, desto mehr steht dazu im Verzeichnis. Tipp eins an.")
                .font(.saira(.subheadline)).foregroundStyle(Farbe.leise).multilineTextAlignment(.center)
                .frame(maxWidth: .infinity).padding(.horizontal, 32).padding(.vertical, 24)
        }
    }
}

enum Kartenfilter: String, CaseIterable {
    case alles, geschichte, krimi, katastrophen, autos, waffen, kunst, genuss
    var name: String {
        switch self {
        case .alles: "Alles"
        case .geschichte: "Geschichte"
        case .krimi: "Kriminalfälle"
        case .katastrophen: "Unglücke"
        case .autos: "Autos"
        case .waffen: "Waffen"
        case .kunst: "Kunst"
        case .genuss: "Essen und Trinken"
        }
    }
    var bereiche: Set<String> { self == .alles ? [] : self == .geschichte ? ["geschichte", "politik"] : [rawValue] }
}

struct WeltAnsicht: View {
    let karte: Weltkarte
    let zahlen: [String: Int]
    let orte: [Seitenkopf]
    @Binding var auswahl: Weltkarte.Land?
    let ortGetippt: (Int) -> Void
    @State private var zoom = 1.0
    @State private var mitte = CGPoint(x: 0.48, y: 0.42)
    @State private var beginn: (zoom: Double, mitte: CGPoint)?
    @State private var flaechen: [(land: Weltkarte.Land, pfad: Path)] = []

    var body: some View {
        GeometryReader { g in
            // Bei Zoom 1 füllt die Karte die Höhe, seitlich wird geschoben.
            let f = max(g.size.width / karte.breite, g.size.height / karte.hoehe) * zoom
            let versatz = CGPoint(x: g.size.width / 2 - mitte.x * karte.breite * f, y: g.size.height / 2 - mitte.y * karte.hoehe * f)
            Canvas { ctx, _ in
                let t = CGAffineTransform(translationX: versatz.x, y: versatz.y).scaledBy(x: f, y: f)
                let meist = Double(zahlen.values.max() ?? 1)
                for l in flaechen {
                    let p = l.pfad.applying(t)
                    guard p.boundingRect.intersects(CGRect(origin: .zero, size: g.size)) else { continue }
                    let n = Double(zahlen[l.land.id] ?? 0)
                    let farbe = l.land.id == auswahl?.id ? Farbe.orange : n == 0 ? Farbe.linie : Farbe.slimely.opacity(0.22 + 0.78 * pow(n / meist, 0.35))
                    ctx.fill(p, with: .color(farbe), style: .init(eoFill: true))
                    ctx.stroke(p, with: .color(.white), lineWidth: 0.7)
                }
                for o in orte.prefix(zoom < 2 ? 60 : zoom < 4 ? 160 : 400) {
                    guard let p = punkt(o, f, versatz) else { continue }
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - 4, y: p.y - 4, width: 8, height: 8)), with: .color(Farbe.text))
                    ctx.stroke(Path(ellipseIn: CGRect(x: p.x - 4, y: p.y - 4, width: 8, height: 8)), with: .color(.white), lineWidth: 1.5)
                }
                if zoom > 2.2 {
                    // Große Länder zuerst, was sich überschneiden würde, bleibt weg.
                    var belegt: [CGRect] = []
                    for l in flaechen.filter({ $0.pfad.boundingRect.width * f > 44 }).sorted(by: { ($0.land.id == auswahl?.id ? 1 : 0, $0.land.ew) > ($1.land.id == auswahl?.id ? 1 : 0, $1.land.ew) }) {
                        let p = CGPoint(x: Double(l.land.mitte[0]) * f + versatz.x, y: Double(l.land.mitte[1]) * f + versatz.y)
                        let t = ctx.resolve(Text(l.land.name).font(.saira(.footnote, fett: true)).foregroundStyle(Farbe.text)), m = t.measure(in: CGSize(width: 200, height: 40))
                        let r = CGRect(x: p.x - m.width / 2, y: p.y - m.height / 2, width: m.width, height: m.height)
                        guard r.intersects(CGRect(origin: .zero, size: g.size)), !belegt.contains(where: { $0.insetBy(dx: -4, dy: -2).intersects(r) }) else { continue }
                        belegt.append(r)
                        ctx.draw(t, in: r)
                    }
                }
            }
            .contentShape(.rect)
            .gesture(
                DragGesture().onChanged { w in
                    if beginn == nil { beginn = (zoom, mitte) }
                    guard let b = beginn else { return }
                    mitte = begrenzt(CGPoint(x: b.mitte.x - w.translation.width / (karte.breite * f), y: b.mitte.y - w.translation.height / (karte.hoehe * f)))
                }.onEnded { _ in beginn = nil }
                    .simultaneously(with: MagnifyGesture().onChanged { w in
                        if beginn == nil { beginn = (zoom, mitte) }
                        zoom = min(14, max(1, (beginn?.zoom ?? 1) * w.magnification))
                    }.onEnded { _ in beginn = nil })
            )
            .onTapGesture { ort in
                if let o = orte.prefix(400).compactMap({ o in punkt(o, f, versatz).map { (o, hypot($0.x - ort.x, $0.y - ort.y)) } }).min(by: { $0.1 < $1.1 }), o.1 < 18, zoom > 2 { ortGetippt(o.0.nr); return }
                auswahl = karte.land(x: (ort.x - versatz.x) / f, y: (ort.y - versatz.y) / f, toleranz: 22 / f)
            }
            .accessibilityElement().accessibilityLabel("Weltkarte").accessibilityValue(auswahl?.name ?? "kein Land gewählt")
        }
        .frame(minHeight: 280).clipped()
        .overlay(alignment: .bottomTrailing) {
            VStack(spacing: 0) {
                Button { withAnimation(.snappy) { zoom = min(14, zoom * 1.8) } } label: { Image(systemName: "plus").frame(width: 44, height: 44) }.accessibilityLabel("Größer")
                Divider().frame(width: 28)
                Button { withAnimation(.snappy) { zoom = max(1, zoom / 1.8) } } label: { Image(systemName: "minus").frame(width: 44, height: 44) }.accessibilityLabel("Kleiner")
            }
            .background(Farbe.grund, in: .rect(cornerRadius: 12)).overlay { RoundedRectangle(cornerRadius: 12).stroke(Farbe.linie, lineWidth: 1) }.padding(12)
        }
        .onAppear {
            guard flaechen.isEmpty else { return }
            flaechen = karte.laender.map { l in
                var p = Path()
                for r in l.ringe {
                    p.move(to: CGPoint(x: r[0], y: r[1]))
                    for i in stride(from: 2, to: r.count, by: 2) { p.addLine(to: CGPoint(x: r[i], y: r[i + 1])) }
                    p.closeSubpath()
                }
                return (l, p)
            }
        }
        .onChange(of: auswahl) { _, l in
            guard let l else { return }
            withAnimation(.snappy) {
                mitte = begrenzt(CGPoint(x: Double(l.mitte[0]) / karte.breite, y: Double(l.mitte[1]) / karte.hoehe))
                zoom = max(zoom, 2.6)
            }
        }
    }

    private func begrenzt(_ p: CGPoint) -> CGPoint { CGPoint(x: min(1, max(0, p.x)), y: min(0.95, max(0.02, p.y))) }

    private func punkt(_ k: Seitenkopf, _ f: Double, _ v: CGPoint) -> CGPoint? {
        guard let b = k.breite, let l = k.laenge else { return nil }
        let p = karte.punkt(breitengrad: b, laengengrad: l)
        return CGPoint(x: p.x * f + v.x, y: p.y * f + v.y)
    }
}
