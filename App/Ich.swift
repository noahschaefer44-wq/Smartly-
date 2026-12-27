import SmartlyCore
import SwiftUI
import UserNotifications

struct IchAnsicht: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(\.archiv) private var archiv
    @Environment(AppModell.self) private var modell
    @AppStorage(Mitteilungen.an) private var mitteilungen = false
    @AppStorage(Mitteilungen.stunde) private var stunde = 19
    @AppStorage("aussehen") private var aussehen = Aussehen.hell
    @AppStorage("introFertig") private var introFertig = true
    @State private var abgelehnt = false

    var body: some View {
        let stand = modell.stand
            ScrollView {
                VStack(alignment: .leading, spacing: 36) {
                    HStack(spacing: 20) {
                        SlimeStill(mood: .calm, look: stand.schleim).scaleEffect(stand.slimelyGroesse / 1.6).frame(width: 120, height: 120)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(stand.geschafft(inhalte.themen)) von \(inhalte.themen.count) Themen").font(.saira(.title3, fett: true))
                            Text("\(stand.spruenge) Denksprünge, \(stand.debattiert.count) Debatten").foregroundStyle(Farbe.leise)
                            Text("Level \(stand.level), Serie: \(stand.serie() == 1 ? "1 Tag" : "\(stand.serie()) Tage")").foregroundStyle(Farbe.leise)
                        }
                    }
                    if !stand.gemerkt.isEmpty {
                        Block(titel: "Gemerkt") {
                            VStack(spacing: 0) { ForEach(stand.gemerkt.compactMap { inhalte.thema($0) }) { ThemenZeile(thema: $0, zeigtKurs: true) }
                                ForEach(gemerkteSeiten) { SeitenZeile(kopf: $0) } }
                        }
                    }
                    if !stand.faeden.isEmpty { faeden }
                    Block(titel: "Abzeichen") { AbzeichenListe(alle: Abzeichen.alle(stand, inhalte)) }
                    Block(titel: "Aussehen") {
                        Picker("Aussehen", selection: $aussehen) { ForEach(Aussehen.allCases, id: \.self) { Text($0.name).tag($0) } }.pickerStyle(.segmented)
                    }
                    Block(titel: "Was dich interessiert") {
                        Text("Daraus kommt dein Thema des Tages.").foregroundStyle(Farbe.leise)
                        InteressenWahl()
                    }
                    Block(titel: "Tiefe der Texte") { StufenWahl() }
                    Block(titel: "Verzeichnis") {
                        if let archiv { Text("\(Zahlen.schreibe(Double(archiv.koepfe.count))) Seiten auf dem iPhone, Wikipedia-Stand \(archiv.stand). Bilder werden mit Internet schärfer nachgeladen.") }
                        else { Text(modell.archivFehler ?? "Lädt noch").foregroundStyle(Farbe.leise) }
                        BildpaketStand()
                        Text("Vorlesestimme: Supertonic 3 von Supertone, Lizenz OpenRAIL-M. Kartenumrisse: Natural Earth. Poster laden beim ersten Ansehen von Wikipedia und TVmaze (CC BY-SA), die Rechte liegen bei den Studios.").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                    }
                    Block(titel: "Mitteilungen") {
                        Toggle("Thema des Tages", isOn: $mitteilungen).tint(Farbe.slimely)
                        if mitteilungen {
                            Picker("Uhrzeit", selection: $stunde) { ForEach(6..<24, id: \.self) { Text("\($0) Uhr").tag($0) } }
                        }
                        if abgelehnt {
                            Text("Mitteilungen sind in den iPhone-Einstellungen für Smartly aus.").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                            if let url = URL(string: UIApplication.openSettingsURLString) { Link("Einstellungen öffnen", destination: url).frame(minHeight: 44) }
                        }
                    }
                    Button("Einführung noch mal ansehen") { introFertig = false }.font(.saira(.body, fett: true)).padding(.horizontal, 18).frame(minHeight: 48).background(Farbe.flaeche, in: .capsule)
                    Block(titel: "3D-Modelle von") {
                        ForEach(inhalte.modelle.values.sorted { $0.titel < $1.titel }, id: \.self) { m in
                            if let url = URL(string: m.quelle) {
                                Link(destination: url) {
                                    Text("\(m.titel): \(m.urheber), \(m.lizenz), \(m.geaendert)").font(.saira(.footnote))
                                        .foregroundStyle(Farbe.leise).multilineTextAlignment(.leading).frame(minHeight: 44)
                                }
                            }
                        }
                    }
                }
                .padding(24)
            }
            .background(Farbe.grund)
            .navigationTitle("Ich")
            .onChange(of: mitteilungen) { _, an in Task { await schalten(an) } }
            .onChange(of: stunde) { Task { await Mitteilungen.planen(inhalte, interessen: modell.stand.interessen) } }
    }

    private var gemerkteSeiten: [Seitenkopf] {
        let t = Set(modell.stand.gemerkt.filter { $0.hasPrefix("w:") }.map { String($0.dropFirst(2)) })
        return t.isEmpty ? [] : archiv?.koepfe.filter { t.contains($0.titel) } ?? []
    }

    private func schalten(_ an: Bool) async {
        if an, await !Mitteilungen.erlaubnis() {
            abgelehnt = true
            mitteilungen = false
            return
        }
        if an { abgelehnt = false }
        await Mitteilungen.planen(inhalte, interessen: modell.stand.interessen)
    }

    private var faeden: some View {
        Block(titel: "Gesprächsfäden") {
            ForEach(modell.stand.faeden, id: \.self) { f in
                HStack {
                    NavigationLink(value: Ziel.thema(f[0])) {
                        Text(f.compactMap { inhalte.thema($0)?.titel }.joined(separator: " › ")).multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 8)
                    Button { modell.stand.fadenLoeschen(f) } label: { Image(systemName: "trash").frame(width: 44, height: 44) }
                        .foregroundStyle(Farbe.leise).accessibilityLabel("Gesprächsfaden löschen")
                }
                Divider()
            }
        }
    }
}

private struct AbzeichenListe: View {
    let alle: [Abzeichen]
    var body: some View {
        LazyVGrid(columns: [.init(.adaptive(minimum: 100), spacing: 12)], spacing: 20) {
            ForEach(alle) { a in
                VStack(spacing: 4) {
                    Slimely(name: a.slimely).frame(height: 64).grayscale(a.erreicht ? 0 : 1).opacity(a.erreicht ? 1 : 0.35)
                    Text(a.titel).font(.saira(.footnote, fett: true)).multilineTextAlignment(.center)
                    Text(a.erreicht ? "Geschafft" : "\(min(a.stand, a.ziel)) von \(a.ziel)").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// Plant die nächsten zwei Wochen lokal vor. Es gibt keinen Server.
enum Mitteilungen {
    static let an = "mitteilungenAn"
    static let stunde = "mitteilungenStunde"

    static func erlaubnis() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    @MainActor static func planen(_ inhalte: Inhalte, interessen: [String]) async {
        let zentrale = UNUserNotificationCenter.current()
        zentrale.removeAllPendingNotificationRequests()
        guard UserDefaults.standard.bool(forKey: an) else { return }
        let uhr = UserDefaults.standard.object(forKey: stunde) as? Int ?? 19
        for tag in 0..<14 {
            guard let d = Calendar.current.date(byAdding: .day, value: tag, to: .now),
                  let zeit = Calendar.current.date(bySettingHour: uhr, minute: 0, second: 0, of: d), zeit > .now else { continue }
            let n = UNMutableNotificationContent()
            let thema = inhalte.themaDesTages(d, interessen: interessen)
            n.title = thema.titel
            n.body = thema.unbekannt ?? thema.kurz
            n.sound = .default
            let wann = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: zeit)
            try? await zentrale.add(.init(identifier: "tag\(tag)", content: n, trigger: UNCalendarNotificationTrigger(dateMatching: wann, repeats: false)))
        }
    }
}
