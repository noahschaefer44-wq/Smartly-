import SwiftUI
import SmartlyCore

// So kommt Slimely auf den Bildschirm. Was er tut, steht in SmartlyCore/Schleim.

extension Color {
    init(ink hex: UInt32, _ alpha: Double = 1) { self.init(.sRGB, red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255, opacity: alpha) }
}

/// Farbe und Sache aus dem Schrank
struct SlimeLook: Equatable { var color: UInt32 = SlimeTint.blue.color; var gear = SlimeGear.none; var tragt: [String] = [] }

/// Slimely ohne Bewegung, in deiner Farbe
struct SlimeStill: View {
    var look = SlimeLook()
    var body: some View {
        Canvas { g, size in
            var m = SlimeSzene.Moment(farbe: look.color)
            m.sache = look.gear
            m.tragt = look.tragt
            g.buehne(SlimeSzene.buehne(SlimeSzene["frei"], m), size)
        }
        .aspectRatio(SlimeSzene.rahmen.width / SlimeSzene.rahmen.height, contentMode: .fit).accessibilityHidden(true)
    }
}

extension GraphicsContext {
    /// Zeichnet die fertige Bühne: Flächen mit Licht- und Schattenkante, saubere Umrisse.
    func buehne(_ schichten: [Schicht], _ size: CGSize) {
        let r = SlimeSzene.rahmen, k = min(size.width / r.width, size.height / r.height)
        var grund = self
        grund.translateBy(x: (size.width - r.width * k) / 2 - r.x * k, y: size.height - (r.y + r.height) * k)
        grund.scaleBy(x: k, y: k)
        for s in schichten {
            var g = grund
            let l = s.lage
            g.concatenate(CGAffineTransform(a: l.a, b: l.b, c: l.c, d: l.d, tx: l.x, ty: l.y))
            g.opacity = min(1, max(0, s.deckung))
            for f in s.formen {
                let p = Path { p in p.addLines(f.points.map { CGPoint(x: $0.x, y: $0.y) }); if !f.offen { p.closeSubpath() } }
                if f.gel { g.gel(f, p, k); continue }
                let farbe = GraphicsContext.Shading.color(Color(ink: f.color, f.alpha))
                if f.strich > 0 { g.stroke(p, with: farbe, style: .init(lineWidth: f.strich, lineCap: .round, lineJoin: .round)); continue }
                g.fill(p, with: farbe)
                // Auf Kacheln und Knöpfen sind die Kanten unter einem halben Punkt breit, da lohnt es nicht.
                guard f.schattiert, f.kante * k > 0.45 else { continue }
                var h = g
                h.clip(to: p)
                func kante(_ x: Double, _ y: Double, _ c: Color) {
                    var q = Path(CGRect(x: -500, y: -500, width: 1300, height: 1300))
                    q.addPath(p, transform: CGAffineTransform(translationX: x, y: y))
                    h.fill(q, with: .color(c), style: FillStyle(eoFill: true))
                }
                kante(-f.kante, -f.kante * 1.1, Color(ink: 0x0A1230, 0.17))
                kante(f.kante * 0.7, f.kante * 0.8, .white.opacity(0.3))
            }
        }
    }
}

extension GraphicsContext {
    /// Schleim: Das Licht sammelt sich unten rechts, der Rand ist tief, oben links glänzt es.
    fileprivate func gel(_ f: InkShape, _ p: Path, _ k: Double) {
        let r = f.rahmen, c = f.gelfarben, gross = r.b > 90
        let u = min(r.b, r.h * 1.32) / 168
        func o(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: r.x + x * r.b, y: r.y + y * r.h) }
        func oval(_ m: CGPoint, _ rx: Double, _ ry: Double) -> Path { Path(ellipseIn: CGRect(x: m.x - rx, y: m.y - ry, width: rx * 2, height: ry * 2)) }
        /// Weicher Lichtfleck, als gestauchter Kreis gemalt
        func schein(_ g: GraphicsContext, _ m: CGPoint, _ rx: Double, _ ry: Double, _ farbe: Color, _ staerke: Double) {
            var h = g
            h.translateBy(x: m.x, y: m.y)
            h.scaleBy(x: 1, y: ry / rx)
            h.fill(oval(.zero, rx, rx), with: .radialGradient(Gradient(colors: [farbe.opacity(staerke), farbe.opacity(0)]), center: .zero, startRadius: 0, endRadius: rx))
        }
        if gross {
            let boden = r.y + r.h
            schein(self, CGPoint(x: r.x + 0.56 * r.b, y: boden + 2), r.b * 0.62, 13, Color(ink: c.satt), 0.6)
            schein(self, CGPoint(x: r.x + 0.6 * r.b, y: boden + 1), r.b * 0.3, 6, .white, 0.5)
        }
        let stufen = [Gradient.Stop(color: Color(ink: c.hell, 0.94), location: 0), .init(color: Color(ink: c.satt, 0.88), location: 0.42), .init(color: Color(ink: c.tief, 0.94), location: 1)]
        fill(p, with: .radialGradient(Gradient(stops: stufen), center: o(0.64, 0.84), startRadius: 0, endRadius: max(r.b, r.h) * 0.82))
        var h = self
        h.clip(to: p)
        // Viele dünne Lagen statt eines Weichzeichners, das läuft auch mit 24 Slimelys flüssig.
        for (w, a) in [(26.0, 0.1), (19, 0.1), (12.5, 0.12), (7, 0.14)] { h.stroke(p, with: .color(Color(ink: c.tief, a)), lineWidth: w * u) }
        let innen = p.offsetBy(dx: 3.4 * u, dy: -3.4 * u)
        for (w, a) in [(9.0, 0.16), (5, 0.22), (2.4, 0.3)] { h.stroke(innen, with: .color(.white.opacity(a)), lineWidth: w * u) }
        schein(h, o(0.66, 0.88), r.b * 0.36, r.h * 0.18, .white, 0.5)
        let glanz = Path { q in
            q.move(to: o(0.215, 0.46))
            q.addCurve(to: o(0.525, 0.065), control1: o(0.225, 0.22), control2: o(0.345, 0.08))
            q.addCurve(to: o(0.285, 0.47), control1: o(0.415, 0.14), control2: o(0.32, 0.25))
            q.addCurve(to: o(0.215, 0.46), control1: o(0.275, 0.535), control2: o(0.215, 0.535))
            q.closeSubpath()
        }
        h.fill(glanz, with: .linearGradient(Gradient(colors: [.white.opacity(0.95), .white.opacity(0.05)]), startPoint: o(0.4, 0.065), endPoint: o(0.4, 0.52)))
        if gross {
            h.fill(oval(o(0.2, 0.565), r.b * 0.024, r.h * 0.045), with: .color(.white.opacity(0.8)))
            h.stroke(Path { q in q.move(to: o(0.845, 0.4)); q.addQuadCurve(to: o(0.932, 0.74), control: o(0.9, 0.55)) }, with: .color(.white.opacity(0.6)), style: .init(lineWidth: 4 * u, lineCap: .round))
            for (x, y, g) in [(0.4, 0.82, 4.0), (0.62, 0.3, 3), (0.77, 0.57, 2.4)] {
                let b = oval(o(x, y), g * u, g * u)
                h.fill(b, with: .color(.white.opacity(0.22)))
                h.stroke(b, with: .color(.white.opacity(0.75)), lineWidth: 1.1)
            }
        }
        // Auf kleinen Kacheln etwas kräftiger, sonst verschwindet der Umriss.
        stroke(p, with: .color(Color(ink: c.rand, 0.85)), lineWidth: max(gross ? 2.6 : 2.2, 0.9 / max(k, 0.05)))
    }
}

/// Slimely bei der Sache. Wechselt der Bereich, zerfließt er und entsteht in der neuen Farbe wieder. Antippen: Er benutzt, was er in der Hand hat.
struct Bereichsslimely: View {
    enum Leben { case still, ruhig, wach }
    let bereich: String?
    /// Titel von Rubrik oder Seite. Passt einer zu einer eigenen Szene, etwa Raumfahrt, gewinnt sie.
    var titel: [String] = []
    /// still: ein Bild. ruhig: bewegt sich nur, wenn `anstoss` sich ändert. wach: atmet, blinzelt, lässt sich antippen.
    var leben = Leben.still
    var anstoss = 0
    var traurig = false
    @Environment(\.accessibilityReduceMotion) private var ohneBewegung
    @State private var alt = SlimeTint.blue.color
    @State private var seit: Date?
    @State private var tat: Date?
    @State private var laeuft = false
    @State private var tipp = 0

    var body: some View {
        let s = SlimeSzene.fuer(bereich: bereich, titel: titel) ?? SlimeSzene["frei"]
        let f = Self.farbe(bereich)
        let bewegt = !ohneBewegung && (leben == .wach || laeuft)
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !bewegt)) { t in
            Canvas { g, size in
                var m = SlimeSzene.Moment(farbe: f, alt: alt)
                m.traurig = traurig
                if bewegt {
                    m.zeit = t.date.timeIntervalSinceReferenceDate
                    m.aktion = tat.map { t.date.timeIntervalSince($0) }
                    if leben == .wach { m.seit = seit.map { max(0, t.date.timeIntervalSince($0) - 0.35) } ?? 0 }
                }
                g.buehne(SlimeSzene.buehne(s, m), size)
            }
        }
        .aspectRatio(SlimeSzene.rahmen.width / SlimeSzene.rahmen.height, contentMode: .fit)
        .onAppear { if seit == nil { seit = .now } }
        .onChange(of: bereich) { a, _ in alt = Self.farbe(a); seit = .now }
        .onChange(of: anstoss) { benutze() }
        .modifier(Anfassen(an: leben == .wach) { tipp += 1; benutze() })
        .sensoryFeedback(.impact(flexibility: .soft), trigger: tipp)
        .accessibilityHidden(leben != .wach).accessibilityLabel("Slimely")
    }

    private static func farbe(_ b: String?) -> UInt32 { Farbe.zahl(b).map(SlimeSzene.ton) ?? SlimeTint.blue.color }

    private func benutze() {
        guard tat.map({ Date.now.timeIntervalSince($0) > SlimeSzene.dauer }) ?? true else { return }
        tat = .now
        laeuft = true
        Task { try? await Task.sleep(for: .seconds(SlimeSzene.dauer + 0.1)); laeuft = false }
    }
}

/// Antippen und Ziehen. Beim Ziehen dehnt er sich und schwappt zurück, das Scrollen geht trotzdem.
struct Anfassen: ViewModifier {
    let an: Bool
    let getippt: () -> Void
    @Environment(\.accessibilityReduceMotion) private var ruhig
    @State private var zug = CGSize.zero
    func body(content: Content) -> some View {
        let hoch = max(-0.3, min(0.4, -zug.height / 260)), breit = min(0.3, abs(zug.width) / 420)
        if an {
            content
                .scaleEffect(x: 1 + breit - hoch * 0.4, y: 1 + hoch - breit * 0.3, anchor: .bottom)
                .rotationEffect(.degrees(ruhig ? 0 : Double(zug.width) / 16), anchor: .bottom)
                .contentShape(.rect)
                .onTapGesture(perform: getippt)
                .simultaneousGesture(DragGesture(minimumDistance: 12).onChanged { g in withAnimation(.interactiveSpring) { zug = g.translation } }
                    .onEnded { _ in withAnimation(ruhig ? nil : .spring(duration: 0.8, bounce: 0.65)) { zug = .zero } })
                .accessibilityAddTraits(.isButton)
                .accessibilityAction(.default, getippt)
        } else { content }
    }
}

/// Sagt reihum einer Kachel, dass sie dran ist. So bewegt sich in „Entdecken“ immer nur ein Slimely.
struct Reihum<Inhalt: View>: View {
    let anzahl: Int
    @ViewBuilder let inhalt: (_ dran: Int, _ runde: Int) -> Inhalt
    @Environment(\.accessibilityReduceMotion) private var ruhig
    @State private var dran = -1
    @State private var runde = 0
    var body: some View {
        inhalt(dran, runde).task {
            while !Task.isCancelled, !ruhig, anzahl > 0 {
                try? await Task.sleep(for: .seconds(3.2))
                guard !Task.isCancelled else { return }
                dran = (dran + 5) % anzahl
                runde += 1
            }
        }
    }
}
