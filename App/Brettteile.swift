import SmartlyCore
import SwiftUI

// Gemeinsame Teile für Lektionen und Spiele: Farben, kleine Schleime, Bretter, Karten, Würfel.

enum Spielfarbe {
    /// Du bist überall Orange, Slimely Blau.
    static let namen = ["Du", "Slimely", "Glibbi", "Wabbel", "Schlotz"]
    static let zahlen: [UInt32] = [0xEE9640, 0x5B8DEF, 0x5FAE58, 0x9B7BD8, 0xE07FB0]
    static func von(_ p: Int) -> Color { Color(ink: zahlen[p % 5]) }
    static let gruppen: [UInt32] = [0x96683F, 0x7DC1EA, 0xE07FB0, 0xEE9640, 0xE2574A, 0xF2C14B, 0x5FAE58, 0x3F5FBF]
    static let rohstoffe: [UInt32] = [0x3F8F55, 0xC9704A, 0xA5D468, 0xF0C64E, 0x8D93A6]
    static let rohbilder = ["tree.fill", "square.stack.fill", "cloud.fill", "laurel.leading", "mountain.2.fill"]
    /// Schwarz oder Weiß, je nachdem was man auf der Farbe besser liest
    static func schrift(auf c: UInt32) -> Color {
        let r = Double((c >> 16) & 255), g = Double((c >> 8) & 255), b = Double(c & 255)
        let hell: Double = r * 0.299 + g * 0.587 + b * 0.114
        return hell > 150 ? Color(ink: 0x1B1B1D) : .white
    }
}

/// Ein Schleim als Spielfigur, ohne Gegenstände
struct Spielschleim: View {
    let farbe: UInt32
    var stimmung = SlimeMood.calm
    var body: some View {
        Canvas { g, size in
            var m = SlimeSzene.Moment(farbe: farbe)
            m.stimmung = stimmung
            // Nur der Körper zählt, der Platz für Gegenstände wird abgeschnitten.
            let k = size.width / 196
            g.translateBy(x: size.width / 2, y: size.height - 2 * k)
            g.scaleBy(x: k, y: k)
            g.translateBy(x: -152, y: -242)
            g.buehne(SlimeSzene.buehne(nil, m), CGSize(width: SlimeSzene.rahmen.width, height: SlimeSzene.rahmen.height))
        }
        .aspectRatio(1.18, contentMode: .fit).accessibilityHidden(true)
    }
}

struct Wuerfelbild: View {
    let augen: Int
    var farbe: Color = .white
    var punkt: Color = Color(ink: 0x1B1B1D)
    private static let lagen: [[(Double, Double)]] = [[(0.5, 0.5)], [(0.27, 0.27), (0.73, 0.73)], [(0.27, 0.27), (0.5, 0.5), (0.73, 0.73)], [(0.27, 0.27), (0.73, 0.27), (0.27, 0.73), (0.73, 0.73)],
                                                   [(0.27, 0.27), (0.73, 0.27), (0.5, 0.5), (0.27, 0.73), (0.73, 0.73)], [(0.27, 0.24), (0.73, 0.24), (0.27, 0.5), (0.73, 0.5), (0.27, 0.76), (0.73, 0.76)]]
    var body: some View {
        Canvas { g, s in
            let r = CGRect(origin: .zero, size: s).insetBy(dx: 0.5, dy: 0.5)
            let form = Path(roundedRect: r, cornerRadius: s.width * 0.22)
            g.fill(form, with: .color(farbe))
            g.stroke(form, with: .color(.black.opacity(0.25)), lineWidth: 1)
            for p in Self.lagen[max(0, min(5, augen - 1))] {
                let d = s.width * 0.19
                g.fill(Path(ellipseIn: CGRect(x: p.0 * s.width - d / 2, y: p.1 * s.height - d / 2, width: d, height: d)), with: .color(punkt))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement().accessibilityLabel("Würfel zeigt \(augen)")
    }
}

/// Spielkarte, `karte == nil` ist die Rückseite
struct Kartenbild: View {
    let karte: Spielkarte?
    var gross = false
    var body: some View {
        GeometryReader { r in
            let b = r.size.width
            ZStack {
                RoundedRectangle(cornerRadius: b * 0.13).fill(karte == nil ? Color(ink: 0x5B8DEF) : .white)
                RoundedRectangle(cornerRadius: b * 0.13).strokeBorder(.black.opacity(0.22), lineWidth: 1)
                if let k = karte {
                    VStack(spacing: -b * 0.06) {
                        Text(k.zeichen).font(.custom("Saira-SemiBold", fixedSize: b * 0.5))
                        Text(["♣", "♦", "♥", "♠"][k.farbe] + "\u{FE0E}").font(.system(size: b * 0.46))
                    }
                    .foregroundStyle(k.farbe == 1 || k.farbe == 2 ? Color(ink: 0xC62F2F) : Color(ink: 0x1B1B1D))
                } else {
                    Spielschleim(farbe: 0xDDE6F5).padding(b * 0.16)
                }
            }
        }
        .aspectRatio(0.71, contentMode: .fit)
        .accessibilityElement().accessibilityLabel(karte?.name ?? "Verdeckte Karte")
    }
}

/// Runder Spielstein mit Kante, für Dame, Mühle und Vier gewinnt
struct Spielstein: View {
    let farbe: UInt32
    var dame = false
    var body: some View {
        GeometryReader { r in
            let b = r.size.width
            ZStack {
                Circle().fill(Color(ink: SlimeArt.mix(farbe, 0x0A1230, 0.32)))
                Circle().fill(Color(ink: farbe)).padding(b * 0.02).offset(y: -b * 0.035)
                Circle().strokeBorder(Color(ink: SlimeArt.mix(farbe, 0xFFFFFF, 0.4)), lineWidth: b * 0.05).padding(b * 0.16).offset(y: -b * 0.035)
                if dame { Image(systemName: "crown.fill").font(.system(size: b * 0.36)).foregroundStyle(Spielfarbe.schrift(auf: farbe)).offset(y: -b * 0.035) }
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

/// Haus von oben, mit der Zahl der Häuser. 0 heißt: gekauft, aber leer.
struct Hausbild: View {
    let anzahl: Int
    let farbe: UInt32
    var body: some View {
        GeometryReader { r in
            let b = r.size.width
            ZStack {
                if anzahl == 0 { Circle().fill(Color(ink: farbe)).overlay { Circle().strokeBorder(.white, lineWidth: max(1, b * 0.08)) }.padding(b * 0.2) } else {
                    Hausform().fill(Color(ink: SlimeArt.mix(farbe, 0x0A1230, anzahl == 5 ? 0.35 : 0)))
                    Hausform().stroke(.white, lineWidth: max(1, b * 0.06))
                    Text(anzahl == 5 ? "H" : "\(anzahl)").font(.custom("Saira-SemiBold", fixedSize: b * 0.46)).foregroundStyle(anzahl == 5 ? .white : Spielfarbe.schrift(auf: farbe)).offset(y: b * 0.12)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}
struct Hausform: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + r.height * 0.42))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + r.height * 0.42))
        p.closeSubpath()
        return p
    }
}

/// Siedlung mit einem Dach, Stadt mit zweien
struct Siedlungsbild: View {
    let farbe: UInt32
    let stadt: Bool
    var body: some View {
        ZStack {
            if stadt { Stadtform().fill(Color(ink: farbe)); Stadtform().stroke(.white, lineWidth: 1.5) } else { Hausform().fill(Color(ink: farbe)); Hausform().stroke(.white, lineWidth: 1.5) }
        }
        .shadow(color: .black.opacity(0.35), radius: 1, y: 1)
    }
}
private struct Stadtform: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let m = r.minX + r.width * 0.5
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + r.height * 0.22))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.25, y: r.minY))
        p.addLine(to: CGPoint(x: m, y: r.minY + r.height * 0.22))
        p.addLine(to: CGPoint(x: m, y: r.minY + r.height * 0.5))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + r.height * 0.5))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

// MARK: Bretter

/// Unbewegter Untergrund. Gezeichnet auf 100 Einheiten Breite.
struct Brettgrund: View {
    enum Art: Equatable { case felder, muehle, vier, immo, karte([Lehrstunde.Gelaende]), tafel }
    let art: Art
    var body: some View {
        Canvas { g, size in
            let k = size.width / 100
            g.scaleBy(x: k, y: k)
            switch art {
            case .felder: felder(g)
            case .muehle: muehle(g)
            case .vier: vier(g)
            case .immo: Self.immo(g)
            case let .karte(l): karte(g, l, size.height / k)
            case .tafel: g.fill(Path(CGRect(x: 0, y: 0, width: 100, height: size.height / k)), with: .color(Farbe.flaeche))
            }
        }
        .accessibilityHidden(true)
    }

    private func felder(_ g: GraphicsContext) {
        g.fill(Path(CGRect(x: 0, y: 0, width: 100, height: 100)), with: .color(Color(hell: 0xF1EBDD, dunkel: 0xCFC8B8)))
        var p = Path()
        for i in 0..<64 where (i / 8 + i % 8) % 2 == 1 { p.addRect(CGRect(x: Double(i % 8) * 12.5, y: Double(i / 8) * 12.5, width: 12.5, height: 12.5)) }
        g.fill(p, with: .color(Color(hell: 0x9DB08A, dunkel: 0x6E8460)))
        for i in 0..<8 {
            let hell = Color(ink: 0x4A5A3C)
            g.draw(Text(["a", "b", "c", "d", "e", "f", "g", "h"][i]).font(.custom("Saira-SemiBold", fixedSize: 2.8)).foregroundStyle(hell), at: CGPoint(x: Double(i) * 12.5 + 11.2, y: 98))
            g.draw(Text("\(8 - i)").font(.custom("Saira-SemiBold", fixedSize: 2.8)).foregroundStyle(hell), at: CGPoint(x: 1.4, y: Double(i) * 12.5 + 2.2))
        }
    }

    private func muehle(_ g: GraphicsContext) {
        g.fill(Path(CGRect(x: 0, y: 0, width: 100, height: 100)), with: .color(Color(hell: 0xF0DDB4, dunkel: 0x57472C)))
        let strich = Color(hell: 0x6B4E2A, dunkel: 0xE2C894)
        var p = Path()
        func o(_ n: Int) -> CGPoint { let q = Muehle.punkte[n]; return CGPoint(x: 8 + Double(q.x) * 14, y: 8 + Double(q.y) * 14) }
        for m in Muehle.muehlen { p.move(to: o(m[0])); p.addLine(to: o(m[2])) }
        g.stroke(p, with: .color(strich), style: .init(lineWidth: 1, lineCap: .round))
        for n in 0..<24 { let q = o(n); g.fill(Path(ellipseIn: CGRect(x: q.x - 1.6, y: q.y - 1.6, width: 3.2, height: 3.2)), with: .color(strich)) }
    }

    private func vier(_ g: GraphicsContext) {
        g.fill(Path(CGRect(x: 0, y: 0, width: 100, height: 86)), with: .color(Color(hell: 0x3B4A63, dunkel: 0x2A3548)))
        var p = Path()
        for x in 0..<7 { for y in 0..<6 {
            let mx = (Double(x) + 0.5) * 100 / 7, my = (Double(y) + 0.5) * 86 / 6
            p.addEllipse(in: CGRect(x: mx - 6, y: my - 6, width: 12, height: 12))
        } }
        g.fill(p, with: .color(Color(hell: 0xF4F6FA, dunkel: 0x0F141D)))
    }

    static let zeichen: [Int: String] = [0: "flag.fill", 10: "lock.fill", 20: "bathtub.fill", 30: "arrow.turn.up.left", 9: "percent", 38: "percent", 13: "drop.fill", 27: "bolt.fill"]
    static func zeichen(_ n: Int) -> String {
        switch Immobilien.brett[n].art { case .bahn: "arrow.turn.right.down"; case .post: "envelope.fill"; case .ueberraschung: "questionmark"; default: zeichen[n] ?? "" }
    }

    static func immo(_ g: GraphicsContext) {
        g.fill(Path(CGRect(x: 0, y: 0, width: 100, height: 100)), with: .color(Color(hell: 0xDCEFE0, dunkel: 0x16301F)))
        for n in 0..<40 {
            let r = Immobilien.rahmen(n), f = Immobilien.brett[n]
            let q = CGRect(x: r.x, y: r.y, width: r.b, height: r.h).insetBy(dx: 0.25, dy: 0.25)
            g.fill(Path(roundedRect: q, cornerRadius: 0.9), with: .color(Color(hell: 0xFBFCFA, dunkel: 0x2B3A30)))
            if let gr = f.gruppe {
                // Der Farbstreifen liegt immer zur Brettmitte hin.
                let d = 4.2
                let s = switch n / 10 { case 0: CGRect(x: q.minX, y: q.maxY - d, width: q.width, height: d); case 1: CGRect(x: q.minX, y: q.minY, width: d, height: q.height)
                case 2: CGRect(x: q.minX, y: q.minY, width: q.width, height: d); default: CGRect(x: q.maxX - d, y: q.minY, width: d, height: q.height) }
                g.fill(Path(roundedRect: s, cornerRadius: 0.7), with: .color(Color(ink: Spielfarbe.gruppen[gr])))
            } else {
                let farbe = Color(hell: 0x46604D, dunkel: 0xB8D4BF)
                g.draw(Text(Image(systemName: zeichen(n))).font(.system(size: n % 10 == 0 ? 5.6 : 3.9, weight: .semibold)).foregroundStyle(farbe), at: CGPoint(x: q.midX, y: q.midY))
            }
        }
    }

    private func karte(_ g: GraphicsContext, _ l: [Lehrstunde.Gelaende], _ hoehe: Double) {
        g.fill(Path(CGRect(x: 0, y: 0, width: 100, height: hoehe)), with: .color(Color(hell: 0xE4EBCF, dunkel: 0x323B25)))
        let wasser = Color(hell: 0x93C8E8, dunkel: 0x2C5873)
        for x in l {
            let p = x.punkte
            func ecken() -> [CGPoint] { stride(from: 0, to: p.count - 1, by: 2).map { CGPoint(x: p[$0], y: p[$0 + 1]) } }
            switch x.art {
            case "fluss":
                var w = Path()
                w.addLines(ecken())
                g.stroke(w, with: .color(wasser), style: .init(lineWidth: 3.6, lineCap: .round, lineJoin: .round))
            case "meer":
                var w = Path()
                w.addLines(ecken())
                w.closeSubpath()
                g.fill(w, with: .color(wasser))
            default:
                guard p.count == 4 else { continue }
                let r = CGRect(x: p[0] - p[2] / 2, y: p[1] - p[3] / 2, width: p[2], height: p[3])
                switch x.art {
                case "wald":
                    g.fill(Path(ellipseIn: r), with: .color(Color(hell: 0xB9D29A, dunkel: 0x40552F)))
                    // Kronen in festen Abständen, damit es nach Wald aussieht
                    for i in 0..<Int(p[2] * p[3] / 42) {
                        let w = Double(i) * 2.4, d = (Double(i) / (p[2] * p[3] / 42)).squareRoot() * 0.42
                        let m = CGPoint(x: p[0] + cos(w) * d * p[2], y: p[1] + sin(w) * d * p[3])
                        g.fill(Path(ellipseIn: CGRect(x: m.x - 2, y: m.y - 2, width: 4, height: 4)), with: .color(Color(hell: 0x6F9E55, dunkel: 0x6B8D52)))
                    }
                case "stadt":
                    for i in 0..<6 {
                        let m = CGRect(x: r.minX + Double(i % 3) * p[2] / 3, y: r.minY + Double(i / 3) * p[3] / 2, width: p[2] / 3 - 0.6, height: p[3] / 2 - 0.6)
                        g.fill(Path(roundedRect: m, cornerRadius: 0.5), with: .color(Color(hell: 0xB08C6A, dunkel: 0x8D7256)))
                    }
                default:
                    for i in 0..<3 {
                        let e = Double(i) * 0.16
                        g.fill(Path(ellipseIn: r.insetBy(dx: p[2] * e, dy: p[3] * e)), with: .color(Color(hell: 0xB39A6C, dunkel: 0x8D7A55).opacity(0.38)))
                    }
                }
            }
        }
    }
}

/// Die Insel für Neuland, auch in den Lektionen
struct Inselgrund: View {
    let land: [Siedler.Land]
    let haefen: [Siedler.Rohstoff?]
    var hell: Set<Int> = []
    var body: some View {
        Canvas { g, size in
            let k = size.width / 100
            g.scaleBy(x: k, y: k)
            g.fill(Path(CGRect(x: 0, y: 0, width: 100, height: size.height / k)), with: .color(Color(hell: 0x9AD0E8, dunkel: 0x1F4A61)))
            func o(_ p: (x: Double, y: Double)) -> CGPoint { let q = Siedler.platz(p); return CGPoint(x: q.x, y: q.y) }
            for (i, kante) in Siedler.hafenkanten.enumerated() {
                let a = o(Siedler.ecken[Siedler.kanten[kante][0]]), b = o(Siedler.ecken[Siedler.kanten[kante][1]])
                let m = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2), mitte = CGPoint(x: 50, y: Siedler.flaeche.h / 2)
                let l = hypot(m.x - mitte.x, m.y - mitte.y), aus = CGPoint(x: m.x + (m.x - mitte.x) / l * 4.4, y: m.y + (m.y - mitte.y) / l * 4.4)
                var steg = Path()
                steg.move(to: a); steg.addLine(to: aus); steg.addLine(to: b)
                g.stroke(steg, with: .color(Color(hell: 0x8A6236, dunkel: 0xC79B66)), style: .init(lineWidth: 0.9, lineCap: .round))
                let r = haefen[i]
                let farbe: UInt32 = r.map { Spielfarbe.rohstoffe[$0.rawValue] } ?? 0xFFFFFF
                g.fill(Path(ellipseIn: CGRect(x: aus.x - 3.1, y: aus.y - 3.1, width: 6.2, height: 6.2)), with: .color(Color(ink: farbe)))
                if let r { g.draw(Text(Image(systemName: Spielfarbe.rohbilder[r.rawValue])).font(.system(size: 3)).foregroundStyle(Spielfarbe.schrift(auf: farbe)), at: aus) } else {
                    g.draw(Text("3:1").font(.custom("Saira-SemiBold", fixedSize: 3)).foregroundStyle(Color(ink: 0x1B1B1D)), at: aus)
                }
            }
            for i in land.indices {
                var p = Path()
                p.addLines(Siedler.hexecken[i].map { o(Siedler.ecken[$0]) })
                p.closeSubpath()
                let farbe: UInt32 = land[i].rohstoff.map { Spielfarbe.rohstoffe[$0.rawValue] } ?? 0xE6D3A0
                g.fill(p, with: .color(Color(ink: farbe)))
                g.stroke(p, with: .color(Color(hell: 0xF6EBCB, dunkel: 0x3A3A2E)), style: .init(lineWidth: 1.1, lineJoin: .round))
                if hell.contains(i) { g.fill(p, with: .color(.white.opacity(0.4))) }
                let m = o(Siedler.hexe[i])
                if let r = land[i].rohstoff {
                    let schrift = Spielfarbe.schrift(auf: farbe)
                    g.draw(Text(Image(systemName: Spielfarbe.rohbilder[r.rawValue])).font(.system(size: 4.6)).foregroundStyle(schrift.opacity(0.75)), at: CGPoint(x: m.x, y: m.y - 5))
                    let heiss = land[i].zahl == 6 || land[i].zahl == 8, c = Color(ink: heiss ? 0xB3261E : 0x1B1B1D)
                    g.fill(Path(ellipseIn: CGRect(x: m.x - 3.7, y: m.y - 2.2, width: 7.4, height: 7.4)), with: .color(Color(ink: 0xFFF8E6)))
                    g.draw(Text("\(land[i].zahl)").font(.custom("Saira-SemiBold", fixedSize: 4.4)).foregroundStyle(c), at: CGPoint(x: m.x, y: m.y + 0.8))
                    let n = Siedler.chance(land[i].zahl)
                    for j in 0..<n { g.fill(Path(ellipseIn: CGRect(x: m.x - Double(n) * 0.5 + Double(j) + 0.15, y: m.y + 3.1, width: 0.7, height: 0.7)), with: .color(c)) }
                }
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: Spielstände

/// Merkt sich eine laufende Partie, bis sie zu Ende ist.
enum Spielstand {
    static func lies<T: Decodable>(_ t: T.Type, _ name: String) -> T? { UserDefaults.standard.data(forKey: "spiel-" + name).flatMap { try? JSONDecoder().decode(t, from: $0) } }
    static func sichere<T: Encodable>(_ s: T?, _ name: String) { UserDefaults.standard.set(s.flatMap { try? JSONEncoder().encode($0) }, forKey: "spiel-" + name) }
}

struct Staerkewahl: View {
    @Binding var stufe: Int
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Wie gut sollen wir spielen?").font(.saira(.subheadline)).foregroundStyle(Farbe.leise)
            Picker("Stärke", selection: $stufe) { Text("Leicht").tag(1); Text("Mittel").tag(2); Text("Schwer").tag(3) }.pickerStyle(.segmented)
        }
    }
}

/// Startseite der Spiele für mehrere: Gegner, Länge, Stärke
struct Spielstart<Mehr: View>: View {
    let titel: String, text: String, szene: String
    @Binding var gegner: Int
    let hoechstens: Int
    let laengen: [String]
    @Binding var laenge: Int
    @Binding var stufe: Int
    let weiter: (() -> Void)?
    let start: () -> Void
    @ViewBuilder var mehr: Mehr

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack(spacing: -14) {
                    ForEach(1...gegner, id: \.self) { p in Spielschleim(farbe: Spielfarbe.zahlen[p], stimmung: p == 1 ? .happy : .calm).frame(width: 96).transition(.scale(scale: 0.6).combined(with: .opacity)) }
                }
                .frame(maxWidth: .infinity, minHeight: 104, alignment: .bottom).animation(.snappy, value: gegner)
                VStack(alignment: .leading, spacing: 6) {
                    Text(titel).font(.saira(.largeTitle, fett: true)).accessibilityAddTraits(.isHeader)
                    Text(text).foregroundStyle(Farbe.leise)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Gegen wie viele?").font(.saira(.subheadline)).foregroundStyle(Farbe.leise)
                    Picker("Gegner", selection: $gegner) { ForEach(1...hoechstens, id: \.self) { n in Text(n == 1 ? "Nur Slimely" : "\(n)").tag(n) } }.pickerStyle(.segmented)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Wie lange?").font(.saira(.subheadline)).foregroundStyle(Farbe.leise)
                    Picker("Länge", selection: $laenge) { ForEach(laengen.indices, id: \.self) { Text(laengen[$0]).tag($0) } }.pickerStyle(.segmented)
                }
                Staerkewahl(stufe: $stufe)
                mehr
            }
            .padding(24)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                if let weiter {
                    Button("Partie fortsetzen", action: weiter).buttonStyle(HauptKnopf())
                    Button("Neu anfangen", action: start).font(.saira(.body, fett: true)).frame(minHeight: 44)
                } else { Button("Los geht’s", action: start).buttonStyle(HauptKnopf()) }
            }
            .padding(.horizontal, 24).padding(.bottom, 8).background(Farbe.grund)
        }
    }
}

/// Kleiner Knopf mit Bild und Wort in einer Reihe
struct Spielknopf: View {
    let titel: String, bild: String
    var aus = false, an = false
    let tat: () -> Void
    var body: some View {
        Button(action: tat) {
            VStack(spacing: 4) {
                Image(systemName: bild).font(.system(size: 17, weight: .semibold)).frame(height: 20)
                Text(titel).font(.saira(.footnote, fett: true)).lineLimit(1).minimumScaleFactor(0.75)
            }
            .foregroundStyle(an ? Farbe.grund : Farbe.text)
            .frame(maxWidth: .infinity, minHeight: 56).background(an ? Farbe.text : Farbe.flaeche, in: .rect(cornerRadius: 14))
        }
        .disabled(aus).opacity(aus ? 0.4 : 1).accessibilityAddTraits(an ? .isSelected : [])
    }
}

/// Was gerade passiert ist, gesprochen vom Schleim, der es getan hat
struct Spielsatz: View {
    let satz: String
    var wer = 1
    var body: some View {
        HStack(spacing: 10) {
            Spielschleim(farbe: Spielfarbe.zahlen[wer]).frame(width: 48)
            Text(satz).font(.saira(.body, fett: true)).lineLimit(3).minimumScaleFactor(0.8).frame(maxWidth: .infinity, alignment: .leading)
                .contentTransition(.opacity).animation(.easeOut(duration: 0.15), value: satz)
        }
        .frame(minHeight: 52).accessibilityElement(children: .combine)
    }
}
