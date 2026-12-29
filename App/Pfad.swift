import SmartlyCore
import SwiftUI

// Der Weg durch ein Spiel: Slimely zieht eine Schleimspur durch eine kleine Welt, jede Station füllt sich, wenn sie geschafft ist.

extension Lernpfad {
    static func zu(_ kasten: String) -> Lernpfad? { Lernpfad(kasten) { Lehrbuch.lektion($0)?.titel } }
}

/// Zeichnung aus der Kurzschrift, auf 200 × 200
struct Ding: View {
    let code: String
    var unten = 196.0
    var body: some View {
        Canvas { g, size in
            let k = size.width / 200
            g.translateBy(x: 0, y: size.height - unten * k)
            g.scaleBy(x: k, y: k)
            // `buehne` rückt selbst auf den Rahmen von Slimely, das nehmen wir hier wieder zurück.
            g.translateBy(x: SlimeSzene.rahmen.x, y: SlimeSzene.rahmen.y)
            g.buehne([Schicht(formen: InkEngine.fein(code, eigen: SlimeTint.blue.color), lage: Lage(), deckung: 1)], CGSize(width: SlimeSzene.rahmen.width, height: SlimeSzene.rahmen.height))
        }
        .aspectRatio(1, contentMode: .fit).accessibilityHidden(true)
    }
}

/// Slimely mit seinen gewonnenen Sachen, ohne Gegenstand. Kann hüpfen.
struct Wegslimely: View {
    @Environment(AppModell.self) private var modell
    @Environment(\.accessibilityReduceMotion) private var ruhig
    var lebt = true
    var body: some View {
        let look = modell.stand.schleim
        TimelineView(.animation(minimumInterval: 1 / 30, paused: ruhig || !lebt)) { t in
            Canvas { g, size in
                var m = SlimeSzene.Moment(farbe: look.color)
                m.sache = look.gear
                m.tragt = look.tragt
                if !ruhig, lebt { m.zeit = t.date.timeIntervalSinceReferenceDate }
                g.buehne(SlimeSzene.buehne(SlimeSzene["frei"], m), size)
            }
        }
        .aspectRatio(SlimeSzene.rahmen.width / SlimeSzene.rahmen.height, contentMode: .fit).accessibilityHidden(true)
    }
}

/// Linie durch Punkte, mit ruhigen Kurven. Als Form, damit `trim` sie wachsen lassen kann.
struct Spur: Shape {
    let punkte: [CGPoint]
    var quer = false
    func path(in r: CGRect) -> Path {
        var p = Path()
        guard let a = punkte.first else { return p }
        p.move(to: a)
        for i in 1..<max(1, punkte.count) {
            let v = punkte[i - 1], n = punkte[i]
            if quer {
                let d: Double = (n.x - v.x) * 0.5
                p.addCurve(to: n, control1: CGPoint(x: v.x + d, y: v.y), control2: CGPoint(x: n.x - d, y: n.y))
            } else {
                let d: Double = (n.y - v.y) * 0.5
                p.addCurve(to: n, control1: CGPoint(x: v.x, y: v.y + d), control2: CGPoint(x: n.x, y: n.y - d))
            }
        }
        return p
    }
    /// Anteil der Strecke bis zu jedem Punkt, für `trim`
    var anteile: [Double] {
        var laenge: [Double] = [0]
        for i in 1..<max(1, punkte.count) {
            let p = Spur(punkte: Array(punkte[(i - 1)...i]), quer: quer).path(in: .zero)
            var weit = 0.0, vor = punkte[i - 1]
            for t in 1...12 { let q = p.trimmedPath(from: 0, to: Double(t) / 12).currentPoint ?? vor; weit += hypot(q.x - vor.x, q.y - vor.y); vor = q }
            laenge.append(laenge[i - 1] + weit)
        }
        let ganz = max(laenge.last ?? 1, 0.001)
        return laenge.map { $0 / ganz }
    }
}

/// Die Spur selbst: erst eine matte Rinne, darauf glänzender Schleim bis `bis`
struct Schleimspur: View {
    let spur: Spur
    var bis: Double
    let farbe: UInt32
    var breit = 26.0
    /// Kommt sie von oben aus der Stufe davor, darf ihr Anfang keine runde Kappe haben.
    var angesetzt = false
    var body: some View {
        let hell = Color(ink: SlimeArt.mix(farbe, 0xFFFFFF, 0.35)), tief = Color(ink: SlimeArt.mix(farbe, 0x0A1230, 0.35))
        ZStack {
            spur.stroke(Farbe.text.opacity(0.09), style: .init(lineWidth: breit, lineCap: kappe, lineJoin: .round))
            Group {
                spur.trim(from: 0, to: bis).stroke(tief, style: .init(lineWidth: breit + 4, lineCap: kappe, lineJoin: .round))
                spur.trim(from: 0, to: bis).stroke(Color(ink: farbe), style: .init(lineWidth: breit, lineCap: kappe, lineJoin: .round))
                spur.trim(from: 0, to: bis).stroke(hell.opacity(0.8), style: .init(lineWidth: breit * 0.42, lineCap: kappe, lineJoin: .round)).offset(x: breit * 0.13, y: breit * 0.13)
                spur.trim(from: 0, to: bis).stroke(.white.opacity(0.75), style: .init(lineWidth: breit * 0.12, lineCap: .round, lineJoin: .round, dash: [breit * 1.5, breit * 0.9, breit * 0.3, breit * 1.7])).offset(x: -breit * 0.24, y: -breit * 0.2)
            }
            .opacity(bis > 0.001 ? 1 : 0)
        }
        .accessibilityHidden(true)
    }
    private var kappe: CGLineCap { angesetzt ? .butt : .round }
}

struct PfadAnsicht: View {
    let kasten: Spielkasten, pfad: Lernpfad
    @Environment(AppModell.self) private var modell
    @AppStorage("letzterPfad") private var letzter = ""
    /// Bis zu welcher Station die Spur schon gezeigt wurde. Neues wächst erst, wenn man zurückkommt.
    @State private var gezeigt: Set<String>?
    @State private var stelle = ScrollPosition()

    var body: some View {
        let f = modell.stand.lektionen, hier = pfad.hier(f)
        ScrollView {
            VStack(spacing: 0) {
                ForEach(0..<3, id: \.self) { n in Abschnitt(kasten: kasten, pfad: pfad, stufe: n, fertig: gezeigt ?? f, hier: hier) }
            }
        }
        .scrollPosition($stelle)
        .background { VStack(spacing: 0) { Weltboden.farbe(kasten.id, 0); Weltboden.farbe(kasten.id, 2) }.ignoresSafeArea() }
        .onAppear {
            letzter = kasten.id
            // Slimely soll etwas über der Mitte sitzen.
            let ziel = max(0, Abschnitt.hoehe(pfad, hier) - 290)
            if gezeigt == nil { gezeigt = f; stelle.scrollTo(y: ziel) } else if gezeigt != f {
                Task {
                    try? await Task.sleep(for: .milliseconds(450))
                    withAnimation(.smooth(duration: 1.1)) { gezeigt = f; stelle.scrollTo(y: ziel) }
                }
            }
        }
        .safeAreaInset(edge: .bottom) { leiste(hier) }
        .navigationTitle(kasten.titel).navigationBarTitleDisplayMode(.inline)
        .toolbar { if pfad.pokal(f) { Ding(code: Kleidung.pokal(kasten.id), unten: 176).frame(width: 34, height: 34).accessibilityHidden(false).accessibilityLabel("Pokal gewonnen") } }
        .environment(\.akzent, Color(ink: kasten.farbe))
    }

    private func leiste(_ hier: Lernpfad.Station?) -> some View {
        HStack(spacing: 12) {
            if let h = hier {
                NavigationLink(value: Ziel.station(h)) {
                    Text(h.art == .endgegner ? "Boss Fight" : h.titel).font(.saira(.body, fett: true)).lineLimit(1).minimumScaleFactor(0.8)
                    .foregroundStyle(.white).padding(.horizontal, 18).frame(maxWidth: .infinity, minHeight: 56).background(Color(ink: kasten.farbe), in: .capsule)
                }
                .accessibilityLabel("Weiter mit \(h.titel)")
            }
            if let s = kasten.spiel {
                NavigationLink(value: Ziel.spiel(s)) {
                    Text("Frei spielen").font(.saira(.body, fett: true)).foregroundStyle(Farbe.text).padding(.horizontal, 18).frame(maxWidth: hier == nil ? .infinity : nil, minHeight: 56).background(Farbe.grund, in: .capsule)
                }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
    }
}

enum Weltboden {
    static func farbe(_ kasten: String, _ stufe: Int) -> Color { let b = Spielwelt[kasten].boeden[stufe]; return Color(hell: b.hell, dunkel: b.dunkel) }
}

/// Eine Stufe: Boden, Dinge am Rand, Spur, Stationen und davor das Tor
private struct Abschnitt: View {
    let kasten: Spielkasten, pfad: Lernpfad, stufe: Int
    let fertig: Set<String>
    let hier: Lernpfad.Station?
    @Environment(AppModell.self) private var modell

    private static let schritt = 132.0
    private static func kopf(_ n: Int) -> Double { n == 0 ? 96 : 262 }
    private var kopf: Double { Self.kopf(stufe) }
    private static func hoch(_ p: Lernpfad, _ n: Int) -> Double { kopf(n) + Double(p.stationen.count { $0.stufe == n && $0.art != .tor }) * schritt + (n == 2 ? 60 : 20) }
    /// Abstand einer Station vom Anfang des ganzen Wegs. Ohne Station das Ende.
    static func hoehe(_ p: Lernpfad, _ s: Lernpfad.Station?) -> Double {
        guard let s else { return hoch(p, 0) + hoch(p, 1) + hoch(p, 2) }
        let n = p.stationen.filter { $0.stufe == s.stufe && $0.art != .tor }.firstIndex(of: s) ?? 0
        return (0..<s.stufe).reduce(0.0) { $0 + hoch(p, $1) } + kopf(s.stufe) + 40 + Double(n) * schritt
    }
    private var stationen: [Lernpfad.Station] { pfad.stationen.filter { $0.stufe == stufe && $0.art != .tor } }
    private var hoch: Double { Self.hoch(pfad, stufe) }

    /// Wo Station n liegt, als Anteil der Breite
    private func quer(_ n: Int) -> Double {
        if n == stationen.count - 1 { return 0.5 }
        return 0.5 + 0.23 * sin(Double(n) * 1.25 + 0.9 + Double(stufe) * 1.7)
    }
    private func ort(_ n: Int, _ b: Double) -> CGPoint { CGPoint(x: quer(n) * b, y: kopf + 40 + Double(n) * Self.schritt) }

    /// Der Name der Stufe steht gegenüber der ersten Station.
    private var rechts: Bool { stufe > 0 && quer(0) < 0.5 }

    var body: some View {
        let welt = Spielwelt[kasten.id], offen = pfad.offen(stufe: stufe, fertig)
        GeometryReader { r in
            let b = r.size.width
            let ort: [CGPoint] = stationen.indices.map { self.ort($0, b) }
            let anfang = CGPoint(x: b / 2, y: stufe == 0 ? kopf - 6 : 0), ende = CGPoint(x: b / 2, y: hoch)
            let punkte = [anfang] + (stufe == 0 ? [] : [CGPoint(x: b / 2, y: 150)]) + ort + (stufe == 2 ? [] : [ende])
            let spur = Spur(punkte: punkte)
            ZStack(alignment: .topLeading) {
                boden(b)
                ForEach(Array(welt.dinge[stufe].enumerated()), id: \.offset) { i, code in
                    if i < stationen.count {
                        // Am Rand gegenüber der Spur, auf halber Höhe zwischen zwei Stationen
                        let mitte = (quer(i) + (i + 1 < stationen.count ? quer(i + 1) : 0.5)) / 2
                        Ding(code: code).frame(width: 88).position(x: mitte > 0.5 ? 50 : b - 50, y: kopf + 40 + (Double(i) + 0.5) * Self.schritt - 8)
                            .opacity(offen ? 1 : 0.55)
                    }
                }
                Schleimspur(spur: spur, bis: bis(spur), farbe: modell.stand.schleim.color, angesetzt: stufe > 0)
                VStack(alignment: rechts ? .trailing : .leading, spacing: 0) {
                    Text(Lernpfad.stufen[stufe]).font(.saira(.title2, fett: true)).accessibilityAddTraits(.isHeader)
                    Text(welt.stufen[stufe]).foregroundStyle(Farbe.leise)
                }
                .padding(.horizontal, 24).frame(width: b, alignment: rechts ? .trailing : .leading).padding(.top, stufe == 0 ? 12 : 190)
                if stufe > 0 { Torbild(kasten: kasten, stufe: stufe, offen: offen).frame(width: b).padding(.top, 34) }
                ForEach(Array(stationen.enumerated()), id: \.element.id) { i, s in
                    Stationsknopf(kasten: kasten, station: s, fertig: fertig.contains(s.id), offen: pfad.offen(s, fertig), hier: hier?.id == s.id, links: quer(i) > 0.5, breite: b)
                        .environment(\.stationsort, ort[i].x)
                        .position(x: b / 2, y: ort[i].y)
                }
            }
        }
        .frame(height: hoch)
    }

    private func bis(_ s: Spur) -> Double {
        let a = s.anteile, vor = stufe == 0 ? 1 : 2
        guard pfad.offen(stufe: stufe, fertig) else { return 0 }
        let geschafft = stationen.prefix { fertig.contains($0.id) }.count
        // Die Spur reicht bis zu der Station, auf der er gerade sitzt.
        if geschafft == stationen.count { return 1 }
        return a[min(a.count - 1, vor + geschafft)]
    }

    /// Unten geht der Boden mit einer Welle in den nächsten über.
    private func boden(_ b: Double) -> some View {
        ZStack(alignment: .top) {
            Weltboden.farbe(kasten.id, stufe)
            if stufe > 0 { Welle(phase: Double(stufe) * 1.3).fill(Weltboden.farbe(kasten.id, stufe - 1)).frame(height: 34) }
        }
        .frame(width: b, height: hoch)
    }
}

struct Welle: Shape {
    var phase = 0.0
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: .zero)
        p.addLine(to: CGPoint(x: r.maxX, y: 0))
        for i in stride(from: 40, through: 0, by: -1) {
            let t = Double(i) / 40, y: Double = r.maxY * (0.62 + 0.3 * sin(t * 5.2 + phase))
            p.addLine(to: CGPoint(x: t * r.maxX, y: y))
        }
        p.closeSubpath()
        return p
    }
}

/// Das Tor vor einer Stufe. Man darf es immer versuchen.
private struct Torbild: View {
    let kasten: Spielkasten
    let stufe: Int, offen: Bool
    private static let pfosten = "rD3 14,50 22,140;rD3 164,50 22,140;rN3 4,34 192,26;rD2 10,24 30,14;rD2 160,24 30,14"
    private static let zu = "rN3 38,66 60,120;rN3 102,66 60,120;lD4 44,72 92,180;lD4 156,72 108,180;dH3 92,126 6,6;dH3 108,126 6,6"
    private static let auf = "pN3 38,66 56,76 56,196 38,186;pN3 162,66 144,76 144,196 162,186;dH2 51,136 4,5;dH2 149,136 4,5"
    var body: some View {
        NavigationLink(value: Ziel.tor(kasten.id, stufe)) {
            HStack(spacing: 14) {
                Spacer(minLength: 0)
                Ding(code: Self.pfosten + ";" + (offen ? Self.auf : Self.zu)).frame(width: 128)
                Spacer(minLength: 0)
            }
            .overlay(alignment: .trailing) {
                if !offen {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Kannst du schon alles?").font(.saira(.subheadline, fett: true))
                        Text("Quiz machen und überspringen").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                    }
                    .multilineTextAlignment(.leading).frame(width: 108, alignment: .leading).padding(.trailing, 14)
                }
            }
            .contentShape(.rect)
        }
        .disabled(offen)
        .accessibilityLabel(offen ? "Tor zu \(Lernpfad.stufen[stufe]), offen" : "Tor zu \(Lernpfad.stufen[stufe]). Quiz machen und überspringen")
    }
}

private struct OrtSchluessel: EnvironmentKey { static let defaultValue = 0.0 }
extension EnvironmentValues { fileprivate var stationsort: Double { get { self[OrtSchluessel.self] } set { self[OrtSchluessel.self] = newValue } } }

/// Ohne Abblenden, wenn die Station noch zu ist. Das macht sie schon selbst.
private struct Stationsstil: ButtonStyle { func makeBody(configuration: Configuration) -> some View { configuration.label.scaleEffect(configuration.isPressed ? 0.97 : 1) } }

/// Eine Station: ein Becken, das sich mit Schleim füllt. Der Endgegner steht selbst da, mit dem Hut, den es zu gewinnen gibt.
private struct Stationsknopf: View {
    let kasten: Spielkasten, station: Lernpfad.Station
    let fertig: Bool, offen: Bool, hier: Bool, links: Bool
    let breite: Double
    @Environment(AppModell.self) private var modell
    @Environment(\.stationsort) private var x

    var body: some View {
        NavigationLink(value: Ziel.station(station)) {
            ZStack {
                Group { if station.art == .endgegner { gegner } else { becken } }.position(x: x, y: 60)
                if hier { Wegslimely().frame(width: 96).position(x: x, y: station.art == .endgegner ? 118 : 26) }
                schild
            }
            .frame(width: breite, height: 120)
            .contentShape(Path(CGRect(x: x - 60, y: 0, width: 120, height: 120)).union(Path(schildrahmen)))
        }
        .buttonStyle(Stationsstil()).disabled(!offen)
        .sensoryFeedback(.success, trigger: fertig) { a, b in !a && b }
        .accessibilityElement(children: .ignore).accessibilityAddTraits(.isButton)
        .accessibilityLabel("\(art): \(station.titel)\(fertig ? ", geschafft" : offen ? "" : ", noch zu")")
    }

    private var art: String { switch station.art { case .lektion: "Lektion"; case .kurz: "Quick Match"; case .endgegner: "Boss"; case .tor: "Tor" } }
    private var schildrahmen: CGRect { links ? CGRect(x: 12, y: 30, width: max(60, x - 66), height: 60) : CGRect(x: x + 54, y: 30, width: max(60, breite - x - 66), height: 60) }

    private var schild: some View {
        let r = station.art == .endgegner ? CGRect(x: 12, y: 40, width: max(60, x - 82), height: 60) : schildrahmen
        return VStack(alignment: links || station.art == .endgegner ? .trailing : .leading, spacing: 0) {
            Text(station.titel).font(.saira(.body, fett: true)).lineLimit(2).minimumScaleFactor(0.8)
            if station.art != .lektion { Text(station.art == .kurz ? "Quick Match" : beute).font(.saira(.footnote)).foregroundStyle(Farbe.leise) }
        }
        .multilineTextAlignment(links || station.art == .endgegner ? .trailing : .leading)
        .foregroundStyle(offen ? Farbe.text : Farbe.leise)
        .frame(width: r.width, height: 72, alignment: links || station.art == .endgegner ? .trailing : .leading).position(x: r.midX, y: 60)
    }
    private var beute: String { fertig ? "Geschlagen" : station.stufe == 2 ? "Um den Pokal" : "Um seinen Hut" }

    private var becken: some View {
        let schleim = modell.stand.schleim.color, rand = Color(ink: kasten.farbe)
        return ZStack {
            Ellipse().fill(rand.opacity(offen ? 1 : 0.5)).frame(width: 78, height: 62).offset(y: 7)
            Ellipse().fill(Farbe.grund).frame(width: 78, height: 62)
            Ellipse().strokeBorder(rand.opacity(offen ? 1 : 0.5), lineWidth: 4).frame(width: 78, height: 62)
            // Der Schleim steigt von unten auf.
            Ellipse().fill(LinearGradient(colors: [Color(ink: SlimeArt.mix(schleim, 0xFFFFFF, 0.25)), Color(ink: schleim)], startPoint: .top, endPoint: .bottom)).frame(width: 66, height: 50)
                .overlay(alignment: .topLeading) { Ellipse().fill(.white.opacity(0.7)).frame(width: 18, height: 8).rotationEffect(.degrees(-18)).offset(x: 11, y: 9) }
                .mask(alignment: .bottom) { Rectangle().frame(height: fertig ? 50 : 0) }
            Image(systemName: fertig ? "checkmark" : station.art == .kurz ? "flag.fill" : "hand.point.up.left.fill").font(.system(size: 21, weight: .bold))
                .foregroundStyle(fertig ? .white : offen ? Farbe.text : Farbe.leise.opacity(0.6)).contentTransition(.symbolEffect(.replace)).opacity(hier ? 0 : 1)
        }
    }

    private var gegner: some View {
        let s = Stationsspiel(id: station.id)
        return Gegnerbild(station: station.id, farbe: s?.farbe ?? 0xE2574A, besiegt: fertig).frame(width: 150).opacity(offen ? 1 : 0.7).offset(y: -14)
    }
}

/// Der Endgegner trägt, was man ihm abnehmen kann. Danach steht er ohne da.
struct Gegnerbild: View {
    let station: String, farbe: UInt32
    var besiegt = false
    var body: some View {
        Canvas { g, size in
            var m = SlimeSzene.Moment(farbe: farbe)
            m.stimmung = .calm
            m.traurig = besiegt
            if !besiegt { m.tragt = Kleidung.alle.filter { $0.station == station }.map(\.code) }
            g.buehne(SlimeSzene.buehne(SlimeSzene["frei"], m), size)
        }
        .aspectRatio(SlimeSzene.rahmen.width / SlimeSzene.rahmen.height, contentMode: .fit).accessibilityHidden(true)
    }
}
