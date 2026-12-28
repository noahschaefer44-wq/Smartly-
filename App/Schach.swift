import SmartlyCore
import SwiftUI

/// Eine Partie gegen Slimely, offline und mit allen Regeln.
struct SchachAnsicht: View {
    @Environment(Stationspartie.self) private var station: Stationspartie?
    @AppStorage("schachStufe") private var stufe = 2
    @State private var spiel = Schachspiel()
    @State private var vorher: [Schachspiel] = []
    @State private var namen: [String] = []
    @State private var gewaehlt: Int?
    @State private var tipp: Schachspiel.Zug?
    @State private var ichWeiss = true
    @State private var denkt = false
    @State private var umwandlung: [Schachspiel.Zug] = []
    @State private var aufgegeben = false

    private var ende: Bool { aufgegeben || spiel.ende != nil }
    private var dran: Bool { spiel.weissAmZug == ichWeiss && !denkt && !ende }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 14) {
                    Slimely(name: "schach").frame(width: 92)
                    Text(satz).font(.saira(.title3, fett: true)).frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(minHeight: 76)
                .accessibilityElement(children: .combine)
                brett
                HStack(spacing: 12) {
                    knopf("Zurück", "arrow.uturn.backward", aus: vorher.isEmpty || denkt) { zurueck() }
                    knopf("Tipp", "lightbulb", aus: !dran) { hilfe() }
                    if station == nil, ende || namen.isEmpty {
                        knopf(ichWeiss ? "Schwarz spielen" : "Weiß spielen", "arrow.up.arrow.down", aus: denkt) { ichWeiss.toggle(); neu() }
                    } else {
                        knopf("Aufgeben", "flag", aus: denkt) { aufgegeben = true }
                    }
                }
                if ende, station == nil { Button("Neue Partie") { neu() }.buttonStyle(HauptKnopf()) }
                if station == nil { Picker("Stärke", selection: $stufe) { Text("Leicht").tag(1); Text("Mittel").tag(2); Text("Schwer").tag(3) }.pickerStyle(.segmented) }
                if !namen.isEmpty { Text(verlauf).font(.saira(.footnote)).foregroundStyle(Farbe.leise).monospacedDigit() }
            }
            .padding(20)
        }
        .background(Farbe.grund)
        .onAppear { if case let .schach(f?)? = station?.spiel.start, namen.isEmpty, let s = Schachspiel(fen: f) { spiel = s } }
        .onChange(of: ende) { _, e in
            guard e, let station else { return }
            if case let .matt(weiss) = spiel.ende, !aufgegeben { station.ende(weiss == ichWeiss) } else { station.ende(false) }
        }
        .navigationTitle("Schach gegen Slimely").navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Der Bauer wird zu", isPresented: .init(get: { !umwandlung.isEmpty }, set: { if !$0 { umwandlung = [] } }), titleVisibility: .visible) {
            ForEach(umwandlung, id: \.self) { z in Button(Schachfigur.namen[Int(z.wird)]) { mein(z) } }
        }
        .task { if UserDefaults.standard.bool(forKey: "schachprobe"), namen.isEmpty { mein(.init(52, 36)) } }
    }

    private var satz: String {
        if aufgegeben { return "Aufgegeben. Nächstes Mal klappt es." }
        switch spiel.ende {
        case let .matt(weiss): return weiss == ichWeiss ? "Schachmatt. Du hast gewonnen." : "Schachmatt. Diesmal gewinne ich."
        case .patt: return "Patt. Niemand kann mehr ziehen, also unentschieden."
        case .wiederholung: return "Dreimal dieselbe Stellung, also unentschieden."
        case .fuenfzigZuege: return "Fünfzig Züge ohne Schlagen, also unentschieden."
        case .zuWenig: return "Zu wenig Figuren für ein Matt, also unentschieden."
        case nil: break
        }
        if denkt { return "Ich überlege kurz." }
        if spiel.imSchach(weiss: ichWeiss) { return "Schach. Du musst deinen König retten." }
        if tipp != nil { return "Ich würde das markierte Feld nehmen." }
        return namen.isEmpty ? (ichWeiss ? "Du hast Weiß und fängst an." : "Du hast Schwarz, ich fange an.") : "Ich habe \(namen.last ?? "") gespielt. Du bist dran."
    }

    private var verlauf: String {
        stride(from: 0, to: namen.count, by: 2).map { "\($0 / 2 + 1). " + namen[$0..<min($0 + 2, namen.count)].joined(separator: " ") }.joined(separator: "  ")
    }

    private var brett: some View {
        let ziele = Set(gewaehlt.map { spiel.zuege(von: $0).map(\.nach) } ?? [])
        return Grid(horizontalSpacing: 0, verticalSpacing: 0) {
            ForEach(0..<8, id: \.self) { r in
                GridRow { ForEach(0..<8, id: \.self) { s in feld(ichWeiss ? r * 8 + s : 63 - r * 8 - s, dunkel: (r + s) % 2 == 1, ziele) } }
            }
        }
        .clipShape(.rect(cornerRadius: 8))
        .sensoryFeedback(.impact(weight: .light), trigger: namen.count)
    }

    private func feld(_ i: Int, dunkel: Bool, _ ziele: Set<Int>) -> some View {
        let f = spiel.felder[i], letzter = spiel.letzter.map { $0.von == i || $0.nach == i } ?? false
        let hell = i == gewaehlt || tipp?.von == i || tipp?.nach == i
        return ZStack {
            Rectangle().fill(hell ? Farbe.orange : letzter ? Farbe.slimely.opacity(0.55) : dunkel ? Color(hell: 0x9DB08A, dunkel: 0x6E8460) : Color(hell: 0xF1EBDD, dunkel: 0xCFC8B8))
            if f != 0 { Schachfigur(figur: f).scaleEffect(1.2) }
            if ziele.contains(i) {
                if f == 0 { Circle().fill(Farbe.text.opacity(0.35)).padding(15) } else { Rectangle().strokeBorder(Farbe.text.opacity(0.6), lineWidth: 3) }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .contentShape(.rect)
        .onTapGesture { tippe(i) }
        .accessibilityElement()
        .accessibilityLabel(feldname(i) + (f == 0 ? ", leer" : ", \(Schachfigur.namen[Int(abs(f))]) \(f > 0 ? "Weiß" : "Schwarz")"))
        .accessibilityAddTraits(i == gewaehlt ? [.isButton, .isSelected] : .isButton)
    }

    private func feldname(_ i: Int) -> String { ["a", "b", "c", "d", "e", "f", "g", "h"][i % 8] + "\(8 - i / 8)" }

    private func knopf(_ t: String, _ bild: String, aus: Bool, _ tat: @escaping () -> Void) -> some View {
        Button(action: tat) {
            VStack(spacing: 4) { Image(systemName: bild); Text(t).font(.saira(.footnote, fett: true)).lineLimit(1).minimumScaleFactor(0.8) }
                .frame(maxWidth: .infinity, minHeight: 56).background(Farbe.flaeche, in: .rect(cornerRadius: 14))
        }
        .disabled(aus).opacity(aus ? 0.45 : 1)
    }

    private func tippe(_ i: Int) {
        guard dran else { return }
        if let v = gewaehlt {
            let z = spiel.zuege(von: v).filter { $0.nach == i }
            if z.count == 1 { mein(z[0]); return }
            if z.count > 1 { umwandlung = z; return }
        }
        gewaehlt = spiel.felder[i] * (ichWeiss ? 1 : -1) > 0 && i != gewaehlt ? i : nil
    }

    private func setze(_ z: Schachspiel.Zug) {
        let n = spiel.name(z)
        vorher.append(spiel)
        guard spiel.ziehe(z) else { vorher.removeLast(); return }
        namen.append(n)
        gewaehlt = nil
        tipp = nil
    }

    private func mein(_ z: Schachspiel.Zug) {
        umwandlung = []
        setze(z)
        gegner()
    }

    private func gegner() {
        guard !ende, spiel.weissAmZug != ichWeiss else { return }
        denkt = true
        let s = spiel, n = station?.spiel.staerke ?? stufe
        Task {
            async let zug = Self.rechne(s, n)
            try? await Task.sleep(for: .milliseconds(450))
            let z = await zug
            denkt = false
            if spiel == s, let z { withAnimation(.snappy) { setze(z) } }
        }
    }

    private func hilfe() {
        denkt = true
        let s = spiel
        Task {
            let z = await Self.rechne(s, 3)
            denkt = false
            if spiel == s { tipp = z; gewaehlt = z?.von }
        }
    }

    @concurrent nonisolated private static func rechne(_ s: Schachspiel, _ stufe: Int) async -> Schachspiel.Zug? {
        var g = SystemRandomNumberGenerator()
        let bis = Date.now.addingTimeInterval(4)
        return s.antwort(stufe: stufe, zufall: &g) { Date.now > bis }
    }

    private func zurueck() {
        aufgegeben = false
        repeat { spiel = vorher.removeLast(); namen.removeLast() } while spiel.weissAmZug != ichWeiss && !vorher.isEmpty
        gewaehlt = nil
        tipp = nil
        gegner()
    }

    private func neu() {
        spiel = Schachspiel(); vorher = []; namen = []; gewaehlt = nil; tipp = nil; aufgegeben = false
        gegner()
    }
}
