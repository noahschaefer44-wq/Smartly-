import SwiftUI
import SmartlyCore

// Slimely, die kleinen Tuschebilder und ihre Farben. App, Widgets und Teilen-Menü zeichnen damit dasselbe.

extension Color {
    init(ink hex: UInt32, _ alpha: Double = 1) { self.init(.sRGB, red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255, opacity: alpha) }
}

extension GraphicsContext {
    /// Zeichnet fertige Flächen. `halo` legt zuerst einen hellen Rand darunter, damit schwarze Tusche auf Schwarz lesbar bleibt.
    func ink(_ shapes: [InkShape], halo: Bool = false) {
        func path(_ s: InkShape) -> Path { Path { p in p.addLines(s.points.map { CGPoint(x: $0.x, y: $0.y) }); p.closeSubpath() } }
        if halo { for s in shapes { let p = path(s); stroke(p, with: .color(Color(ink: 0xF4F1EA)), style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round)); fill(p, with: .color(Color(ink: 0xF4F1EA))) } }
        for s in shapes { fill(path(s), with: .color(Color(ink: s.color, s.alpha))) }
    }
}

/// Kleines Bild aus dem Katalog oder selbst gezeichnet.
struct PictureView: View {
    @Environment(\.colorScheme) private var scheme
    var picture: String?
    var drawing: String?
    /// Auf farbigem Grund braucht es keinen hellen Rand.
    var plain = false
    private static var made: [String: [InkShape]] = [:]
    var body: some View {
        let shapes = Self.shapes(drawing ?? PictureBook.code(picture ?? "punkt") ?? ""), halo = !plain && scheme == .dark
        Canvas { g, size in
            let k = min(size.width, size.height) / 104
            g.translateBy(x: (size.width - 100 * k) / 2, y: (size.height - 100 * k) / 2); g.scaleBy(x: k, y: k)
            g.ink(shapes, halo: halo)
        }.accessibilityHidden(true)
    }
    @MainActor private static func shapes(_ code: String) -> [InkShape] {
        if let hit = made[code] { return hit }
        let s = InkEngine.draw(code)
        if made.count > 160 { made = [:] }
        made[code] = s
        return s
    }
}

/// Was Slimely gerade trägt. Die App setzt es, Widgets lesen es aus dem Stand.
struct SlimeLook: Equatable { var color: UInt32 = SlimeTint.blue.color; var gear = SlimeGear.none }
@MainActor @Observable final class SlimeWardrobe { static let shared = SlimeWardrobe(); var look = SlimeLook() }

/// Slimely ohne Bewegung, für Widgets und Bilder.
struct SlimeStill: View {
    var mood: SlimeMood
    var look = SlimeLook()
    var inside: String?
    var plain = false
    var body: some View {
        Canvas { g, size in Self.place(&g, size); g.ink(SlimeArt.shapes(mood, color: look.color, inside: inside, gear: look.gear, plain: plain)) }.accessibilityHidden(true)
    }
    static func place(_ g: inout GraphicsContext, _ size: CGSize) {
        let f = SlimeArt.frame, w = Double(size.width), h = Double(size.height), k: Double = min(w / f.width, h / f.height)
        g.translateBy(x: (w - f.width * k) / 2 - f.x * k, y: h - (f.y + f.height) * k); g.scaleBy(x: k, y: k)
    }
}

/// Slimely lebt: atmet, blinzelt, schaut herum und bewegt beim Reden den Mund.
struct SlimeView: View {
    @Environment(\.accessibilityReduceMotion) private var still
    var mood: SlimeMood
    var look: SlimeLook?
    /// Kurzschrift eines Bildes, das er gerade verschluckt hat
    var inside: String?
    var level: (() -> Float)?
    var talking = false
    var body: some View {
        let look = look ?? SlimeWardrobe.shared.look
        TimelineView(.animation(minimumInterval: 1 / 20, paused: still)) { t in
            let now: Double = still ? 0 : t.date.timeIntervalSinceReferenceDate
            let blink = !still && now.truncatingRemainder(dividingBy: 4.3) < 0.15
            let gaze = Self.gaze(now), mouth = self.mouth(now), pace: Double = mood == .asleep ? 1.1 : 1.9
            let breath: Double = 1 + 0.018 * sin(now * pace)
            let hop: Double = mood == .happy && !still ? abs(sin(now * 2.6)) * -7 : 0
            let shapes = SlimeCache.shapes(mood, look, inside, blink: blink, gaze: gaze, mouth: (mouth * 5).rounded() / 5)
            Canvas { g, size in
                SlimeStill.place(&g, size)
                // Atmen heißt bei ihm: breiter werden und dabei flacher, der Boden bleibt, wo er ist
                g.translateBy(x: 100, y: 174 + hop); g.scaleBy(x: 2 - breath, y: breath); g.translateBy(x: -100, y: -174)
                g.ink(shapes)
            }
        }.accessibilityElement().accessibilityLabel("Slimely")
    }
    private static func gaze(_ now: Double) -> Double { let turn = sin(now * 0.31); return turn > 0.72 ? 5 : turn < -0.78 ? -5 : 0 }
    private func mouth(_ now: Double) -> Double {
        guard talking else { return 0 }
        if let level { return min(1, Double(level()) * 1.6) }
        return max(0, 0.4 + 0.4 * sin(now * 16))
    }
}
/// Die Striche zu glätten kostet mehr als sie zu füllen, deshalb werden die wenigen Gesichter behalten.
@MainActor private enum SlimeCache {
    private static var made: [String: [InkShape]] = [:]
    static func shapes(_ mood: SlimeMood, _ look: SlimeLook, _ inside: String?, blink: Bool, gaze: Double, mouth: Double) -> [InkShape] {
        let key = "\(mood.rawValue) \(look.color) \(look.gear.rawValue) \(blink) \(gaze) \(mouth) \(inside ?? "")"
        if let hit = made[key] { return hit }
        let s = SlimeArt.shapes(mood, color: look.color, inside: inside, gear: look.gear, blink: blink, look: gaze, talk: mouth)
        if made.count > 60 { made = [:] }
        made[key] = s
        return s
    }
}
/// Drücken: er gibt nach, quillt zur Seite und wabbelt beim Loslassen.
struct SquishStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var still
    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed && !still
        configuration.label
            .scaleEffect(x: down ? 1.17 : 1, y: down ? 0.72 : 1, anchor: .bottom)
            .animation(down ? .spring(duration: 0.16) : .spring(duration: 0.9, bounce: 0.72), value: down)
            .sensoryFeedback(trigger: configuration.isPressed) { _, on in on ? .impact(flexibility: .soft, intensity: 0.9) : .impact(flexibility: .soft, intensity: 0.45) }
            .contentShape(Rectangle())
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
