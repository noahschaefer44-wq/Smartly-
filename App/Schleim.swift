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


/// Slimely bei der Sache. Neue Farbe steigt von unten in ihm hoch, dann ploppt der Gegenstand auf.
struct Bereichsslimely: View {
    let bereich: String?
    /// Titel von Rubrik oder Seite. Passt einer zu einer eigenen Szene, etwa Raumfahrt, gewinnt sie.
    var titel: [String] = []
    /// Bewegt: atmet, blinzelt und wechselt die Farbe sichtbar. In Listen steht er still.
    var lebt = false
    var stimmung: SlimeMood?
    @Environment(\.accessibilityReduceMotion) private var ruhig
    @State private var alt = SlimeTint.blue.color
    @State private var seit: Date?

    private var szene: SlimeSzene? { SlimeSzene.fuer(bereich: bereich, titel: titel) }
    private var farbe: UInt32 { Farbe.zahl(bereich).map(SlimeSzene.ton) ?? SlimeTint.blue.color }

    var body: some View {
        let s = szene, f = farbe
        Group {
            if lebt, !ruhig {
                TimelineView(.animation(minimumInterval: 1 / 30)) { t in
                    let v = seit.map { t.date.timeIntervalSince($0) } ?? 0
                    let jetzt = t.date.timeIntervalSinceReferenceDate
                    Canvas { g, size in Self.male(&g, size, s, stimmung, f, alt: alt, fuellung: min(1, max(0, (v - 0.25) / 0.8)), auftritt: Self.feder((v - 0.85) / 0.55), zeit: jetzt) }
                }
            } else { Canvas { g, size in Self.male(&g, size, s, stimmung, f, alt: f, fuellung: 1, auftritt: 1, zeit: nil) } }
        }
        .aspectRatio(SlimeSzene.rahmen.width / SlimeSzene.rahmen.height, contentMode: .fit)
        .onAppear { if seit == nil { seit = .now } }
        .onChange(of: bereich) { a, _ in alt = Farbe.zahl(a).map(SlimeSzene.ton) ?? SlimeTint.blue.color; seit = .now }
        .accessibilityHidden(true)
    }

    /// Schwingt kurz über und kommt zur Ruhe
    private static func feder(_ t: Double) -> Double { t <= 0 ? 0 : t >= 1.6 ? 1 : 1 - exp(-5 * t) * cos(8 * t) }

    private static func male(_ g: inout GraphicsContext, _ size: CGSize, _ s: SlimeSzene?, _ stimmung: SlimeMood?, _ f: UInt32, alt: UInt32, fuellung: Double, auftritt: Double, zeit: Double?) {
        let r = SlimeSzene.rahmen, k = min(size.width / r.width, size.height / r.height)
        g.translateBy(x: (size.width - r.width * k) / 2 - r.x * k, y: size.height - (r.y + r.height) * k)
        g.scaleBy(x: k, y: k)
        let atem = zeit.map { 1 + 0.016 * sin($0 * 1.9) } ?? 1, wippen = zeit.map { sin($0 * 1.9) * 1.6 } ?? 0
        let grund = g
        func ding(_ vorn: Bool) {
            guard let s, auftritt > 0.01 else { return }
            var h = grund
            h.translateBy(x: 100, y: 170 + (vorn ? wippen : -wippen))
            h.scaleBy(x: auftritt, y: auftritt)
            h.translateBy(x: -100, y: -170)
            h.ink(Szenenlager.ding(s, vorn, f))
        }
        ding(false)
        var h = grund
        h.translateBy(x: 100, y: 174 - (s?.hoch ?? 0) * min(1, auftritt))
        h.scaleBy(x: 2 - atem, y: atem)
        h.translateBy(x: -100, y: -174)
        let blinzelt = zeit.map { $0.truncatingRemainder(dividingBy: 4.3) < 0.15 } ?? false, m = stimmung ?? s?.stimmung ?? .calm
        if fuellung < 1 {
            h.ink(Szenenlager.koerper(m, alt, blinzelt))
            // Die neue Farbe steigt mit einer kleinen Welle.
            let y = 184 - fuellung * 190
            h.clip(to: Path { p in
                p.move(to: CGPoint(x: -40, y: 260))
                for x in stride(from: -40.0, through: 240, by: 8) { p.addLine(to: CGPoint(x: x, y: y + 5 * sin(x / 18 + (zeit ?? 0) * 7))) }
                p.addLine(to: CGPoint(x: 240, y: 260))
            })
        }
        h.ink(Szenenlager.koerper(m, f, blinzelt))
        ding(true)
    }
}

/// Fertig geglättete Flächen, damit 24 Kacheln beim Scrollen nichts kosten
@MainActor private enum Szenenlager {
    private static var fertig: [String: [InkShape]] = [:]
    static func koerper(_ m: SlimeMood, _ f: UInt32, _ blinzelt: Bool) -> [InkShape] { hole("k\(m.rawValue)\(f)\(blinzelt)") { SlimeArt.shapes(m, color: f, blink: blinzelt) } }
    static func ding(_ s: SlimeSzene, _ vorn: Bool, _ f: UInt32) -> [InkShape] { hole("d\(s.id)\(vorn)\(f)") { s.zeichnung(vorn: vorn, farbe: f) } }
    private static func hole(_ k: String, _ baue: () -> [InkShape]) -> [InkShape] {
        if let x = fertig[k] { return x }
        if fertig.count > 240 { fertig = [:] }
        let x = baue()
        fertig[k] = x
        return x
    }
}
