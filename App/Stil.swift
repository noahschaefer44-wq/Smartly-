import SmartlyCore
import SwiftUI

/// Grundfarben wie in Timely, dazu eine Farbe je Bereich. Alles folgt Hell und Dunkel.
enum Farbe {
    static let grund = Color(hell: 0xFFFFFF, dunkel: 0x000000)
    static let text = Color(hell: 0x1B1B1D, dunkel: 0xF2F2F4)
    static let leise = Color(hell: 0x66666C, dunkel: 0xA2A2A9)
    static let linie = Color(hell: 0xE4E4E7, dunkel: 0x2E2E32)
    static let flaeche = Color(hell: 0xF0F0F2, dunkel: 0x1C1C1F)
    static let slimely = Color(ink: 0x5B8DEF)
    static let orange = Color(ink: 0xF0B45B)
    static let richtig = Color(hell: 0x1F7A4D, dunkel: 0x5FC08D)
    static let falsch = Color(hell: 0xB33A2E, dunkel: 0xF08A7C)

    /// Weiße Schrift hat auf jeder dieser Farben mindestens 4,5 zu 1 Kontrast.
    private static let bereiche: [String: UInt32] = [
        "autos": 0xC2352B, "waffen": 0x56616C, "bundeswehr": 0x55692F, "geschichte": 0x8A5A2B, "politik": 0x2F5FC4, "krimi": 0x3B3F8F,
        "katastrophen": 0xB9480F, "koerper": 0xB8325F, "psychologie": 0x7A3FA0, "technik": 0x0F6E82, "natur": 0x2A7A42, "geld": 0x17735A,
        "spiele": 0x97580A, "videospiele": 0x5B47C9, "kunst": 0xA3327F, "kultur": 0x9C4A26, "sprache": 0x23699A, "genuss": 0x7B1E3A,
        "netz": 0xB02A78, "mythen": 0x4A3B8C, "ueberleben": 0x66661C, "deutschland": 0x806000, "europa": 0x1D4FA8, "rekorde": 0xA63C10,
    ]
    static func zahl(_ id: String?) -> UInt32? { id.flatMap { bereiche[$0] } }
    static func bereich(_ id: String?) -> Color { Color(ink: id.flatMap { bereiche[$0] } ?? 0x3A4252) }
}

extension Color {
    init(hell: UInt32, dunkel: UInt32) {
        func farbe(_ h: UInt32) -> UIColor { UIColor(red: CGFloat((h >> 16) & 255) / 255, green: CGFloat((h >> 8) & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: 1) }
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? farbe(dunkel) : farbe(hell) })
    }
}

private struct AkzentSchluessel: EnvironmentKey { static let defaultValue: Color? = nil }
extension EnvironmentValues {
    /// Farbe des Bereichs, in dem man gerade liest. Färbt Kopf und Hauptknöpfe.
    var akzent: Color? { get { self[AkzentSchluessel.self] } set { self[AkzentSchluessel.self] = newValue } }
}

/// Hell, dunkel oder wie das iPhone
enum Aussehen: String, CaseIterable {
    case hell, dunkel, automatisch
    var name: String { ["Hell", "Dunkel", "Wie iPhone"][Self.allCases.firstIndex(of: self)!] }
    var schema: ColorScheme? { switch self { case .hell: .light; case .dunkel: .dark; case .automatisch: nil } }
}

extension Font {
    static func saira(_ stil: TextStyle, fett: Bool = false) -> Font {
        let groesse: CGFloat = switch stil {
        case .largeTitle: 32
        case .title: 27
        case .title2: 22
        case .title3: 19
        case .subheadline, .callout: 15
        case .footnote, .caption, .caption2: 13
        default: 17
        }
        return .custom(fett ? "Saira-SemiBold" : "Saira-Regular", size: groesse, relativeTo: stil)
    }
}

struct HauptKnopf: ButtonStyle {
    @Environment(\.isEnabled) private var aktiv
    @Environment(\.akzent) private var akzent
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.saira(.body, fett: true))
            .frame(maxWidth: .infinity, minHeight: 56)
            .foregroundStyle(akzent == nil ? Farbe.grund : .white)
            .background((akzent ?? Farbe.text).opacity(aktiv ? 1 : 0.35), in: .capsule)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

/// Für alle anderen Knöpfe. Der Standardstil malt bei eingeschalteten „Tastenformen“ graue Klötze hinter jede Zeile.
struct RuhigerKnopf: ButtonStyle {
    @Environment(\.isEnabled) private var aktiv
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.contentShape(.rect).opacity(!aktiv ? 0.4 : configuration.isPressed ? 0.55 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct Slimely: View {
    /// Name einer Szene oder eines der alten Bilder aus den Inhalten
    let name: String
    private static let alte = ["s00": "frei", "s01": "frei", "s02": "krimi", "s03": "schule", "reden": "sprache", "menschen": "politik", "koerper": "koerper"]
    var body: some View {
        let id = Self.alte[name] ?? name
        Canvas { g, size in
            var m = SlimeSzene.Moment(farbe: Farbe.zahl(SlimeSzene.heimat[id] ?? id).map(SlimeSzene.ton) ?? SlimeTint.blue.color)
            if name == "s04" { m.stimmung = .asleep }
            g.buehne(SlimeSzene.buehne(name == "s04" ? nil : SlimeSzene[id] ?? SlimeSzene["frei"], m), size)
        }
        .aspectRatio(SlimeSzene.rahmen.width / SlimeSzene.rahmen.height, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// Handgezeichneter Strich unter Überschriften.
struct Strich: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY * 0.7))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.maxY * 0.5), control: CGPoint(x: r.midX, y: r.minY))
        return p
    }
}

struct QuellenZeile: View {
    let quellen: [Quelle]
    var body: some View {
        if !quellen.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(quellen) { q in
                    if let url = URL(string: q.url) {
                        Link(destination: url) {
                            Label(q.titel, systemImage: "link").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                                .frame(minHeight: 44, alignment: .leading)
                        }
                    }
                }
            }
        }
    }
}


/// Überschrift mit Inhalt darunter, auf jeder Themenseite gleich.
struct Block<Inhalt: View>: View {
    let titel: String
    @ViewBuilder let inhalt: Inhalt
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(titel).font(.saira(.title2, fett: true)).accessibilityAddTraits(.isHeader)
            inhalt
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Zeile mit Slimely, Titel und einer ruhigen zweiten Zeile.
struct Zeile: View {
    let titel: String
    var unten: String?
    var slimely: String?
    /// Statt eines festen Bildes die Szene des Bereichs
    var bereich: String?
    var szene: String?
    var fertig = false
    var body: some View {
        HStack(spacing: 12) {
            if let bereich { Bereichsslimely(bereich: bereich, titel: [szene ?? titel]).frame(width: 68) }
            else if let slimely { Slimely(name: slimely).frame(width: 68) }
            VStack(alignment: .leading, spacing: 2) {
                Text(titel).font(.saira(.body, fett: true)).foregroundStyle(Farbe.text)
                if let unten { Text(unten).font(.saira(.footnote)).foregroundStyle(Farbe.leise) }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            if fertig {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(Farbe.slimely).accessibilityLabel("geschafft")
            }
            Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Farbe.leise).accessibilityHidden(true)
        }
        .padding(.vertical, 8).frame(minHeight: 56).contentShape(.rect)
    }
}

/// Wie tief die Texte gehen. Eine Wahl für die ganze App.
struct StufenWahl: View {
    @AppStorage("stufe") private var stufe = Stufe.mittel
    var body: some View {
        Picker("Tiefe", selection: $stufe) { ForEach(Stufe.allCases, id: \.self) { Text($0.name).tag($0) } }
            .pickerStyle(.segmented)
    }
}

/// Links zum Weiterlesen am Ende jeder Seite.
struct Weiterlinks: View {
    let wiki: String
    let titel: String
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            zeile("Wikipedia", "book", Weiterlesen.wikipedia(wiki))
            zeile("Wikipedia auf Englisch", "globe", Weiterlesen.englisch(titel))
            zeile("Videos dazu", "play.rectangle", Weiterlesen.video(titel))
        }
    }

    @ViewBuilder private func zeile(_ name: String, _ bild: String, _ url: URL?) -> some View {
        if let url {
            Link(destination: url) {
                Label(name, systemImage: bild).font(.saira(.footnote)).foregroundStyle(Farbe.leise).frame(minHeight: 44, alignment: .leading)
            }
        }
    }
}

/// Farbiger Kopf einer Seite. Er beginnt unter der Leiste, damit Uhr und Knöpfe auf jeder Farbe lesbar bleiben.
struct Farbkopf: View {
    let titel: String
    var oben: String?
    var unten: String?
    let farbe: Color
    var bereich: String?
    /// Titel, nach denen Slimely seine Szene aussucht
    var szene: [String] = []

    var body: some View {
        // Der Titel bekommt die volle Breite, Slimely sitzt unten rechts neben der zweiten Zeile.
        VStack(alignment: .leading, spacing: 4) {
            if let oben { Text(oben).font(.saira(.footnote)).opacity(0.9) }
            Text(titel).font(.saira(.largeTitle, fett: true)).lineLimit(3).minimumScaleFactor(0.6).accessibilityAddTraits(.isHeader)
            HStack(alignment: .bottom, spacing: 8) {
                Text(unten ?? "").opacity(0.92).frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 20)
                if bereich != nil { Bereichsslimely(bereich: bereich, titel: szene, leben: .wach).frame(width: 168).offset(x: 10, y: 8).padding(.top, (unten ?? "").isEmpty ? -44 : -16) }
            }
        }
        .padding(.top, 18)
        .foregroundStyle(.white).multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 20)
        .background(farbe, in: .rect(cornerRadius: 20))
        .padding(.top, 4)
    }
}

/// Gehört zum Farbkopf: färbt die Hauptknöpfe und zeigt den Titel oben erst, wenn der Kopf weggescrollt ist.
private struct Farbseite: ViewModifier {
    let farbe: Color
    let titel: String
    @State private var ueberKopf = true
    func body(content: Content) -> some View {
        content
            .environment(\.akzent, farbe)
            .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top < 70 } action: { _, neu in ueberKopf = neu }
            .toolbar { ToolbarItem(placement: .principal) { Text(titel).font(.saira(.headline, fett: true)).lineLimit(1).opacity(ueberKopf ? 0 : 1).accessibilityHidden(ueberKopf) } }
    }
}
extension View { func farbseite(_ farbe: Color, _ titel: String) -> some View { modifier(Farbseite(farbe: farbe, titel: titel)) } }

/// Die wichtigsten Zahlen einer Seite als erster Blick
struct Eckdaten: View {
    let zeilen: [[String]]
    static func kurz(_ s: [[String]]) -> [[String]] { Array(s.filter { $0.count == 2 && $0[1].count <= 44 && $0[0].count <= 26 }.prefix(6)) }
    var body: some View {
        let z = Self.kurz(zeilen)
        if z.count > 1 {
            LazyVGrid(columns: [.init(.flexible(), spacing: 16, alignment: .topLeading), .init(.flexible(), alignment: .topLeading)], alignment: .leading, spacing: 14) {
                ForEach(z, id: \.self) { p in
                    VStack(alignment: .leading, spacing: 0) {
                        Text(p[0]).font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                        Text(p[1]).font(.saira(.body, fett: true)).fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}
