import SmartlyCore
import SwiftUI

@main
struct SmartlyApp: App {
    @State private var modell = AppModell()

    init() {
        // SwiftUI bietet für die Titel der Navigationsleiste keine eigene Schrift an.
        let leiste = UINavigationBar.appearance()
        if let gross = UIFont(name: "Saira-SemiBold", size: 32) { leiste.largeTitleTextAttributes = [.font: UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: gross)] }
        if let klein = UIFont(name: "Saira-SemiBold", size: 17) { leiste.titleTextAttributes = [.font: UIFontMetrics(forTextStyle: .headline).scaledFont(for: klein)] }
    }

    var body: some Scene {
        WindowGroup {
            if let inhalte = modell.inhalte {
                Hauptansicht().environment(modell).environment(\.inhalte, inhalte).preferredColorScheme(.light)
            } else {
                ContentUnavailableView("Inhalte fehlen", systemImage: "tray",
                                       description: Text(modell.ladefehler ?? "Der Ordner Content ist nicht in der App."))
            }
        }
    }
}

@MainActor @Observable
final class AppModell {
    private(set) var inhalte: Inhalte?
    private(set) var ladefehler: String?
    var stand: Lernstand { didSet { sichern() } }

    private static let datei = URL.applicationSupportDirectory.appending(path: "lernstand.json")

    init() {
        stand = (try? Data(contentsOf: Self.datei)).flatMap { try? JSONDecoder().decode(Lernstand.self, from: $0) } ?? Lernstand()
        guard let ordner = Bundle.main.url(forResource: "Content", withExtension: nil) else { return }
        do { inhalte = try Inhalte(ordner: ordner) } catch { ladefehler = "\(error)" }
    }

    private func sichern() {
        try? FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
        try? JSONEncoder().encode(stand).write(to: Self.datei, options: .atomic)
    }
}

private struct InhalteSchluessel: EnvironmentKey {
    static let defaultValue = Inhalte.leer
}

extension EnvironmentValues {
    /// Wird ganz oben gesetzt, bevor irgendeine Ansicht erscheint.
    var inhalte: Inhalte {
        get { self[InhalteSchluessel.self] }
        set { self[InhalteSchluessel.self] = newValue }
    }
}

/// Alles, wohin man in der App gehen kann.
enum Ziel: Hashable {
    case bereich(String), kurs(String), thema(String), debatte(String), wochenquiz, wiederholen, sprungspiel, partien
    case katalog(String), eintrag(String, String)
}

extension View {
    func mitZielen() -> some View {
        navigationDestination(for: Ziel.self) { ziel in
            switch ziel {
            case let .bereich(id): BereichAnsicht(id: id)
            case let .kurs(id): KursAnsicht(id: id)
            case let .thema(id): Themenseite(id: id)
            case let .debatte(id): DebattenStart(id: id)
            case .wochenquiz: Wochenquiz()
            case .wiederholen: WiederholenAnsicht()
            case .sprungspiel: SprungspielAnsicht()
            case .partien: PartienListe()
            case let .katalog(id): KatalogAnsicht(id: id)
            case let .eintrag(k, e): EintragAnsicht(katalog: k, id: e)
            }
        }
    }
}

/// Für Bildschirmfotos im Simulator: `-tab 2` oder `-zeige thema:a-klasse` beim Start mitgeben.
enum Startwunsch {
    static var tab: Int { UserDefaults.standard.integer(forKey: "tab") }
    static var pfad: [Ziel] {
        let t = (UserDefaults.standard.string(forKey: "zeige") ?? "").split(separator: ":").map(String.init)
        return switch t.first {
        case "thema" where t.count == 2: [.thema(t[1])]
        case "kurs" where t.count == 2: [.kurs(t[1])]
        case "bereich" where t.count == 2: [.bereich(t[1])]
        case "debatte" where t.count == 2: [.debatte(t[1])]
        case "katalog" where t.count == 2: [.katalog(t[1])]
        case "eintrag" where t.count == 3: [.eintrag(t[1], t[2])]
        case "wochenquiz": [.wochenquiz]
        case "sprungspiel": [.sprungspiel]
        case "partien": [.partien]
        default: []
        }
    }
}

struct Hauptansicht: View {
    @State private var tab = Startwunsch.tab
    @Environment(AppModell.self) private var modell
    @Environment(\.scenePhase) private var phase
    @Environment(\.inhalte) private var inhalte

    var body: some View {
        TabView(selection: $tab) {
            Tab("Heute", systemImage: "sun.max", value: 0) { HeuteAnsicht() }
            Tab("Entdecken", systemImage: "square.grid.2x2", value: 1) { EntdeckenAnsicht() }
            Tab("Spielen", systemImage: "puzzlepiece", value: 2) { UebenAnsicht() }
            Tab("Debatten", systemImage: "bubble.left.and.bubble.right", value: 3) { DebattenListe() }
            Tab("Ich", systemImage: "person", value: 4) { IchAnsicht() }
        }
        .tint(Farbe.text)
        .font(.saira(.body))
        .foregroundStyle(Farbe.text)
        .onChange(of: phase) { _, neu in
            if neu == .active { Task { await Mitteilungen.planen(inhalte) } }
        }
    }
}
