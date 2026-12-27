import SmartlyCore
import SwiftUI

/// Farben und Schrift wie in Timely.
enum Farbe {
    static let text = Color(red: 0x1B / 255, green: 0x1B / 255, blue: 0x1D / 255)
    static let leise = Color(red: 0x66 / 255, green: 0x66 / 255, blue: 0x6C / 255)
    static let linie = Color(red: 0xE4 / 255, green: 0xE4 / 255, blue: 0xE7 / 255)
    static let flaeche = Color(red: 0xF0 / 255, green: 0xF0 / 255, blue: 0xF2 / 255)
    static let slimely = Color(red: 0x5B / 255, green: 0x8D / 255, blue: 0xEF / 255)
    static let orange = Color(red: 0xF0 / 255, green: 0xB4 / 255, blue: 0x5B / 255)
    static let richtig = Color(red: 0x1F / 255, green: 0x7A / 255, blue: 0x4D / 255)
    static let falsch = Color(red: 0xB3 / 255, green: 0x3A / 255, blue: 0x2E / 255)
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
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.saira(.body, fett: true))
            .frame(maxWidth: .infinity, minHeight: 56)
            .foregroundStyle(.white)
            .background(Farbe.text.opacity(aktiv ? 1 : 0.35), in: .capsule)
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
    let name: String
    var body: some View {
        Image(name).resizable().scaledToFit().accessibilityHidden(true)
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
    var fertig = false
    var body: some View {
        HStack(spacing: 12) {
            if let slimely { Slimely(name: slimely).frame(width: 48, height: 48) }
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
