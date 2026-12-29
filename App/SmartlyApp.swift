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
                Hauptansicht().environment(\.locale, Locale(identifier: "de_DE")).environment(modell).environment(Hoerer.gemeinsam).environment(Nachladen.gemeinsam).environment(\.inhalte, inhalte).environment(\.archiv, modell.archiv)
                    .task { await modell.archivLaden(); await Nachladen.gemeinsam.lade() }
                    .task { await Posterlager.gemeinsam.vorladen(inhalte.kataloge.filter(\.hatPoster).flatMap(\.eintraege).compactMap { inhalte.poster(zu: $0.wiki) }) }
            } else {
                ContentUnavailableView("Inhalte fehlen", systemImage: "tray",
                                       description: Text(modell.ladefehler ?? "Der Ordner Content ist nicht in der App."))
            }
        }
        // iOS weckt Smartly kurz, wenn im Hintergrund etwas fertig geladen ist.
        .backgroundTask(.urlSession(Nachladen.kennung)) { _ = await Nachladen.gemeinsam }
    }
}

@MainActor @Observable
final class AppModell {
    private(set) var inhalte: Inhalte?
    private(set) var ladefehler: String?
    /// Das große Verzeichnis. Fehlt es, laufen die eigenen Inhalte trotzdem.
    private(set) var archiv: Archiv?
    private(set) var archivFehler: String?
    var stand: Lernstand { didSet { sichern() } }

    private static let datei = URL.applicationSupportDirectory.appending(path: "lernstand.json")

    init() {
        stand = (try? Data(contentsOf: Self.datei)).flatMap { try? JSONDecoder().decode(Lernstand.self, from: $0) } ?? Lernstand()
        // Für Bildschirmfotos: ein Stück Weg in jedem Spiel
        if let n = UserDefaults.standard.string(forKey: "pfadprobe").flatMap(Int.init) {
            stand = Lernstand()
            for k in Spielwelt.kaesten { for x in (Lernpfad.zu(k)?.stationen ?? []).filter({ $0.art != .tor }).prefix(k == "vier" ? 99 : n) { stand.lektionFertig(x.id) } }
            for d in Playbook.app.decks { for (i, k) in d.karten.prefix(n).enumerated() { for s in Playbook.Stern.allCases.prefix(3 - i % 3) { stand.lektionFertig(s.kennung(k.id)) } } }
            (stand.hut, stand.kleid) = ("strohhut", nil)
        }
        guard let ordner = Bundle.main.url(forResource: "Content", withExtension: nil) else { return }
        do { inhalte = try Inhalte(ordner: ordner) } catch { ladefehler = "\(error)" }
    }

    func archivLaden() async {
        guard archiv == nil, archivFehler == nil else { return }
        guard let ordner = Bundle.main.url(forResource: "Wissen", withExtension: nil) else { archivFehler = "Der Ordner Wissen ist nicht in der App."; return }
        let ergebnis = await Task.detached(priority: .userInitiated) {
            Result { try Archiv(ordner: ordner, nachgeladen: Nachladen.wissen) { try? ($0 as NSData).decompressed(using: .lzma) as Data } }
        }.value
        switch ergebnis {
        case let .success(a): archiv = a
        case let .failure(f): archivFehler = "\(f)"
        }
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

private struct ArchivSchluessel: EnvironmentKey {
    static let defaultValue: Archiv? = nil
}

extension EnvironmentValues {
    /// Leer, solange das Verzeichnis noch lädt.
    var archiv: Archiv? {
        get { self[ArchivSchluessel.self] }
        set { self[ArchivSchluessel.self] = newValue }
    }
}

/// Alles, wohin man in der App gehen kann.
enum Ziel: Hashable {
    case bereich(String), kurs(String), thema(String), debatte(String), wochenquiz, wiederholen, sprungspiel, partien, quiz
    case katalog(String), eintrag(String, String)
    case artikel(Int), rubrik(Int), marken, rangliste(String), vergleich(Int, Int?), zeitmaschine(Int), mythen, debatten
    case top(String), modelle
    case regal, kasten(String), lektion(String), spiel(Spielkasten.Spiel), station(Lernpfad.Station), tor(String, Int), deck(String), karte(String), spot(String), deckboss(String), schrank
    case route(String), routen(String?), deutschland
    case verlauf, ich, mitreden, schnellkurs(String), gespraech
}

extension View {
    func mitZielen() -> some View {
        navigationDestination(for: Ziel.self) { ziel in
            switch ziel {
            case let .bereich(id): BereichAnsicht(id: id)
            case let .kurs(id): KursAnsicht(id: id)
            case let .thema(id): Themenseite(id: id)
            case let .debatte(id): DebattenStart(id: id)
            case .quiz: Allesquiz()
            case .wochenquiz: Wochenquiz()
            case .wiederholen: WiederholenAnsicht()
            case .sprungspiel: SprungspielAnsicht()
            case .partien: PartienListe()
            case let .katalog(id): if id == "strategien" { KastenAnsicht(id: "denken") } else { KatalogAnsicht(id: id) }
            case let .eintrag(k, e): if k == "strategien", Playbook.app.karte(e) != nil { KartenseiteAnsicht(id: e) } else if k == "strategien", Lehrbuch.lektion(Lehrstunde.ersatz(fuer: e)) != nil { LehrAnsicht(id: Lehrstunde.ersatz(fuer: e)) } else { EintragAnsicht(katalog: k, id: e) }
            case let .artikel(nr): ArtikelAnsicht(nr: nr)
            case let .rubrik(id): RubrikAnsicht(id: id)
            case .marken: MarkenAnsicht()
            case let .rangliste(id): RanglisteAnsicht(id: id)
            case let .vergleich(a, b): VergleichAnsicht(links: a, rechts: b)
            case let .zeitmaschine(jahr): ZeitmaschineAnsicht(jahr: jahr)
            case .mythen: MythenAnsicht()
            case .debatten: DebattenListe()
            case let .route(id): RoutenAnsicht(id: id)
            case let .routen(b): RoutenListe(bereich: b)
            case let .top(b): TopListe(bereich: b)
            case .modelle: ModellListe()
            case .regal: ScrollView { Spielebereich().padding(.top, 12) }.background(Farbe.grund).navigationTitle("Spiele")
            case let .station(s): if s.art == .lektion { LehrAnsicht(id: s.id) } else { StationsAnsicht(station: s) }
            case let .tor(k, n): TorAnsicht(kasten: k, stufe: n)
            case let .deck(id): DeckAnsicht(id: id)
            case let .karte(id): KartenseiteAnsicht(id: id)
            case let .spot(id): SpotAnsicht(id: id)
            case let .deckboss(id): BosskampfAnsicht(id: id)
            case .schrank: SchrankAnsicht()
            case let .kasten(id): KastenAnsicht(id: id)
            case let .lektion(id): LehrAnsicht(id: id)
            case let .spiel(s): SpielAnsicht(spiel: s)
            case .deutschland: DeutschlandAnsicht()
            case .verlauf: VerlaufAnsicht()
            case .ich: IchAnsicht()
            case .mitreden: MitredenListe()
            case let .schnellkurs(id): SchnellkursAnsicht(id: id)
            case .gespraech: GespraechAnsicht()
            }
        }
    }
}

/// Für Bildschirmfotos im Simulator: `-tab 2` oder `-zeige thema:a-klasse` beim Start mitgeben.
enum Startwunsch {
    static var nurText: Bool { UserDefaults.standard.bool(forKey: "nurtext") }
    /// Wie weit unten eine Seite aufgeht, 0 bis 1
    static var anker: UnitPoint { UnitPoint(x: 0.5, y: UserDefaults.standard.double(forKey: "anker")) }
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
        case "quiz": [.quiz]
        case "wochenquiz": [.wochenquiz]
        case "sprungspiel": [.sprungspiel]
        case "partien": [.partien]
        case "mythen": [.mythen]
        case "debatten": [.debatten]
        case "marken": [.marken]
        case "deutschland": [.deutschland]
        case "modelle": [.modelle]
        case "schach": [.spiel(.schach)]
        case "regal": [.regal]
        case "schrank": [.schrank]
        case "raetsel": Lehrbuch.heute().map { [.lektion($0.id)] } ?? []
        case "deck" where t.count == 2: [.deck(t[1])]
        case "karte" where t.count == 2: [.karte(t[1])]
        case "spot" where t.count == 2: [.spot(t[1])]
        case "deckboss" where t.count == 2: [.deckboss(t[1])]
        case "tor" where t.count == 3: [.tor(t[1], Int(t[2]) ?? 1)]
        case "station" where t.count == 4: (Lernpfad.zu(t[2])?.stationen.first { $0.id == t[1...].joined(separator: ":") }).map { [.station($0)] } ?? []
        case "kasten" where t.count == 2: [.kasten(t[1])]
        case "lektion" where t.count == 2: [.lektion(t[1])]
        case "spiel" where t.count == 2: Spielkasten.Spiel(rawValue: t[1]).map { [.spiel($0)] } ?? []
        case "verlauf": [.verlauf]
        case "ich": [.ich]
        case "mitreden": [.mitreden]
        case "schnellkurs" where t.count == 2: [.schnellkurs(t[1])]
        case "top" where t.count == 2: [.top(t[1])]
        case "route" where t.count == 2: [.route(t[1])]
        case "rangliste" where t.count == 2: [.rangliste(t[1])]
        case "zeit" where t.count == 2: [.zeitmaschine(Int(t[1]) ?? 1989)]
        default: []
        }
    }

    static var slimelypfad: [Ziel] { UserDefaults.standard.string(forKey: "slimely") == "reden" ? [.gespraech] : [] }

    /// Seiten aus dem Verzeichnis gehen erst auf, wenn es geladen ist: `-artikel "HK MP5"` oder `-vergleich "Porsche 911|VW Golf"`
    static func spaeter(_ a: Archiv) -> [Ziel] {
        let d = UserDefaults.standard
        func nr(_ t: Substring) -> Int? { a.koepfe.first { $0.titel == t }?.nr }
        if let t = d.string(forKey: "artikel"), let n = nr(t[...]) { return [.artikel(n)] }
        if let t = d.string(forKey: "vergleich") {
            let z = t.split(separator: "|").compactMap(nr)
            if z.count == 2 { return [.vergleich(z[0], z[1])] }
        }
        if let t = d.string(forKey: "rubrik"), let r = a.rubriken.first(where: { $0.titel == t }) { return [.rubrik(r.id)] }
        return []
    }
}

struct Hauptansicht: View {
    @State private var tab = Startwunsch.tab
    @Environment(AppModell.self) private var modell
    @Environment(\.scenePhase) private var phase
    @AppStorage("aussehen") private var aussehen = Aussehen.hell
    @AppStorage("introFertig") private var introFertig = false
    @Environment(\.inhalte) private var inhalte

    var body: some View {
        TabView(selection: $tab) {
            Tab("Heute", systemImage: "sun.max", value: 0) { HeuteAnsicht() }
            Tab("Entdecken", systemImage: "square.grid.2x2", value: 1) { EntdeckenAnsicht() }
            Tab("Slimely", systemImage: "bubble.left.and.bubble.right", value: 4) { SlimelyAnsicht() }
            Tab("Karte", systemImage: "globe.europe.africa", value: 2) { KartenAnsicht() }
            Tab("Spielen", systemImage: "puzzlepiece", value: 3) { UebenAnsicht() }
        }
        .overlay(alignment: .bottom) { HoerLeiste().padding(.bottom, 62) }
        .buttonStyle(RuhigerKnopf())
        .tint(Farbe.text)
        .font(.saira(.body))
        .foregroundStyle(Farbe.text)
        .fullScreenCover(isPresented: .init(get: { !introFertig }, set: { introFertig = !$0 })) { Intro().preferredColorScheme(aussehen.schema) }
        .preferredColorScheme(aussehen.schema)
        .onChange(of: phase) { _, neu in
            if neu == .active { Task { await Mitteilungen.planen(inhalte, interessen: modell.stand.interessen) } }
        }
    }
}
