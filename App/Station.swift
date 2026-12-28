import SmartlyCore
import SwiftUI

/// Hängt über der Umgebung an einer Partie, die auf dem Weg liegt. Die Spiele fragen hier nach Anfang und Stärke und melden das Ende.
@Observable final class Stationspartie {
    let spiel: Stationsspiel
    let start: Stationsspiel.Start
    private(set) var gewonnen: Bool?
    init(_ s: Stationsspiel) { spiel = s; start = s.start() }
    func ende(_ g: Bool) { if gewonnen == nil { gewonnen = g } }
}

/// Kurze Partie oder Endgegner: erst der Auftrag, dann das Spiel, dann die Beute.
struct StationsAnsicht: View {
    let station: Lernpfad.Station
    @Environment(AppModell.self) private var modell
    @Environment(\.dismiss) private var zurueck
    @State private var partie: Stationspartie?
    @State private var versuch = 0
    @State private var beute: Kleidung?

    private var kasten: Spielkasten? { Spielkasten.alle.first { station.id.contains(":\($0.id):") } }

    var body: some View {
        if let k = kasten, let vorlage = Stationsspiel(id: station.id), let spiel = k.spiel {
            Group {
                if let p = partie {
                    SpielAnsicht(spiel: spiel).environment(p).id(versuch)
                        .overlay(alignment: .bottom) { if let g = p.gewonnen { ergebnis(g, k).transition(.move(edge: .bottom).combined(with: .opacity)) } }
                        .animation(.spring(duration: 0.5, bounce: 0.2), value: p.gewonnen)
                } else { auftrag(vorlage, k) }
            }
            .background(Farbe.grund)
            .environment(\.akzent, Color(ink: k.farbe))
            .navigationBarTitleDisplayMode(.inline)
            .fullScreenCover(item: $beute, onDismiss: { zurueck() }) { Beute(stueck: $0, kasten: k, pokal: station.stufe == 2) }
        }
    }

    private func auftrag(_ s: Stationsspiel, _ k: Spielkasten) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Spacer(minLength: 0)
            Group { if s.boss { Gegnerbild(station: s.id, farbe: s.farbe) } else { Slimely(name: k.szene) } }.frame(maxWidth: .infinity).frame(height: 240)
            Text(s.boss ? "Endgegner" : s.titel).font(.saira(.largeTitle, fett: true)).padding(.top, 20)
            Text(s.auftrag).font(.saira(.title3))
            if s.boss, let b = Kleidung.alle.first(where: { $0.station == s.id }) {
                Text((modell.stand.hat(b) ? "Geschlagen hast du ihn schon." : "Wenn du gewinnst, gehört dir: \(b.name)") + (station.stufe == 2 && !modell.stand.hat(b) ? " und der Pokal." : modell.stand.hat(b) ? "" : ".")).foregroundStyle(Farbe.leise)
            }
            Spacer(minLength: 0)
            Button("Los geht’s") { starte() }.buttonStyle(HauptKnopf())
        }
        .padding(24).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Weltboden.farbe(k.id, station.stufe).ignoresSafeArea())
        .navigationTitle(k.titel)
        .onAppear { if UserDefaults.standard.bool(forKey: "stationsprobe") { starte() }; if UserDefaults.standard.bool(forKey: "beuteprobe") { beute = Kleidung.alle.first { $0.station == station.id } } }
    }

    private func starte() {
        guard let s = Stationsspiel(id: station.id) else { return }
        versuch += 1
        withAnimation(.smooth) { partie = Stationspartie(s) }
    }

    private func ergebnis(_ g: Bool, _ k: Spielkasten) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                if station.art == .endgegner { Gegnerbild(station: station.id, farbe: partie?.spiel.farbe ?? 0, besiegt: g).frame(width: 96) } else { Spielschleim(farbe: SlimeTint.blue.color, stimmung: g ? .happy : .calm).frame(width: 72) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(g ? "Gewonnen" : "Diesmal nicht").font(.saira(.title2, fett: true))
                    Text(g ? (station.art == .endgegner ? "Er gibt sich geschlagen." : "Station geschafft.") : "Du kannst es gleich noch einmal versuchen.").foregroundStyle(Farbe.leise)
                }
            }
            if g {
                Button(station.art == .endgegner && !schonDa ? "Beute abholen" : "Weiter") { gewonnen() }.buttonStyle(HauptKnopf())
            } else {
                Button("Noch mal") { starte() }.buttonStyle(HauptKnopf())
                HStack {
                    Button("Zurück zum Weg") { zurueck() }.frame(maxWidth: .infinity, minHeight: 44)
                    if station.art == .kurz, versuch > 1 { Button("Trotzdem weiter") { modell.stand.lektionFertig(station.id); zurueck() }.frame(maxWidth: .infinity, minHeight: 44) }
                }
                .font(.saira(.body, fett: true))
            }
        }
        .padding(20).background(Farbe.grund, in: .rect(cornerRadius: 24)).shadow(color: .black.opacity(0.18), radius: 18, y: 6).padding(12)
        .sensoryFeedback(g ? .success : .warning, trigger: partie?.gewonnen)
    }

    private var schonDa: Bool { modell.stand.lektionen.contains(station.id) }

    private func gewonnen() {
        let neu = !schonDa
        modell.stand.lektionFertig(station.id)
        modell.stand.spielGewonnen()
        if neu, station.art == .endgegner, let b = Kleidung.alle.first(where: { $0.station == station.id }) {
            modell.stand.zieheAn(b)
            beute = b
        } else { zurueck() }
    }
}

/// Der große Moment: Slimely hat etwas Neues an.
private struct Beute: View {
    let stueck: Kleidung, kasten: Spielkasten, pokal: Bool
    @Environment(AppModell.self) private var modell
    @Environment(\.dismiss) private var zu
    @Environment(\.accessibilityReduceMotion) private var ruhig
    @State private var da = false
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Spacer(minLength: 0)
            ZStack(alignment: .bottom) {
                TimelineView(.animation(minimumInterval: 1 / 30, paused: ruhig)) { t in
                    Canvas { g, size in
                        var m = SlimeSzene.Moment(farbe: modell.stand.schleim.color)
                        m.tragt = da || ruhig ? [stueck.code] : []
                        m.stimmung = .calm
                        if !ruhig { m.zeit = t.date.timeIntervalSinceReferenceDate; m.aktion = t.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3.4) }
                        g.buehne(SlimeSzene.buehne(SlimeSzene["frei"], m), size)
                    }
                }
                .frame(height: 290)
                if pokal { Ding(code: Kleidung.pokal(kasten.id), unten: 176).frame(width: 120).offset(x: 120, y: 8).scaleEffect(da || ruhig ? 1 : 0.2, anchor: .bottom) }
            }
            .frame(maxWidth: .infinity)
            Text("Das gehört jetzt dir").padding(.top, 20)
            Text(stueck.name + (pokal ? " und der Pokal" : "")).font(.saira(.largeTitle, fett: true))
            Text("Slimely hat es gleich angezogen. Wechseln kannst du im Schrank unter „Slimely“.").opacity(0.9)
            Spacer(minLength: 0)
            Button { zu() } label: { Text("Weiter").font(.saira(.body, fett: true)).foregroundStyle(Color(ink: kasten.farbe)).frame(maxWidth: .infinity, minHeight: 56).background(.white, in: .capsule) }
        }
        .buttonStyle(RuhigerKnopf()).font(.saira(.body)).foregroundStyle(.white).padding(24).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color(ink: kasten.farbe).ignoresSafeArea())
        .onAppear { withAnimation(.spring(duration: 0.7, bounce: 0.4).delay(0.5)) { da = true } }
        .sensoryFeedback(.success, trigger: da)
    }
}

/// Das Quiz am Tor. Wer es schafft, überspringt alles davor.
struct TorAnsicht: View {
    let kasten: String, stufe: Int
    @Environment(AppModell.self) private var modell
    @Environment(\.dismiss) private var zurueck
    @State private var fragen: [Lernpfad.Torfrage] = []
    @State private var nr = 0
    @State private var richtig: [Bool] = []
    @State private var ordnung: [Int] = []
    @State private var antwort: Int?
    @State private var daneben: CGPoint?
    @State private var folge: String?

    private var ziel: Int { fragen.count >= 5 ? fragen.count - 1 : fragen.count }

    var body: some View {
        let farbe = Color(ink: Spielkasten.alle.first { $0.id == kasten }?.farbe ?? 0x3A4252)
        Group {
            if fragen.isEmpty { Color.clear } else if nr < fragen.count, let l = Lehrbuch.lektion(fragen[nr].lektion) { frage(l, l.schritte[fragen[nr].schritt], farbe) } else { schluss }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity).background(Farbe.grund)
        .navigationTitle("Tor zu „\(Lernpfad.stufen[stufe])“").navigationBarTitleDisplayMode(.inline)
        .environment(\.akzent, farbe)
        .onAppear { if fragen.isEmpty { neu() } }
        .sensoryFeedback(trigger: richtig.count) { a, b in b <= a ? nil : richtig.last == true ? .success : .warning }
    }

    private func neu() {
        var z = SystemRandomNumberGenerator()
        fragen = Lernpfad.zu(kasten)?.tor(stufe, aus: Lehrbuch.im(kasten), zufall: &z) ?? []
        (nr, richtig, antwort, daneben, folge) = (0, [], nil, nil, nil)
        mische()
    }
    private func mische() {
        guard nr < fragen.count, let l = Lehrbuch.lektion(fragen[nr].lektion), case let .wahl(_, a) = l.schritte[fragen[nr].schritt].aufgabe else { return }
        ordnung = Array(a.indices).shuffled()
    }
    private var beantwortet: Bool { richtig.count > nr }

    private func frage(_ l: Lehrstunde, _ s: Lehrstunde.Schritt, _ farbe: Color) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 8) {
                    ForEach(fragen.indices, id: \.self) { i in
                        Image(systemName: i < richtig.count ? (richtig[i] ? "checkmark.circle.fill" : "xmark.circle.fill") : "circle").foregroundStyle(i < richtig.count ? (richtig[i] ? Farbe.richtig : Farbe.falsch) : Farbe.leise)
                    }
                    Spacer()
                    Text("\(ziel) von \(fragen.count) öffnen das Tor").font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                }
                .accessibilityElement(children: .ignore).accessibilityLabel("Frage \(nr + 1) von \(fragen.count), \(richtig.count { $0 }) richtig")
                Lehrbild(lektion: l, schritt: s, ziele: beantwortet ? ziele(s) : [], daneben: daneben) { tippe($0, l, s) }
                if let t = s.tor, !t.isEmpty { Text(t).font(.saira(.title3, fett: true)).fixedSize(horizontal: false, vertical: true) }
                switch s.aufgabe {
                case let .tippe(_, text, _): Label(text, systemImage: "hand.tap").font(.saira(.body, fett: true)).padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Farbe.flaeche, in: .rect(cornerRadius: 14))
                case let .wahl(f, a): Antworten(frage: f, antworten: a, ordnung: ordnung, falsch: antwort.map { $0 == 0 ? [] : [$0] } ?? [], geloest: beantwortet) { waehle($0, s) }
                case nil: EmptyView()
                }
                if let folge { Text(folge).fixedSize(horizontal: false, vertical: true) }
            }
            .padding(20)
        }
        .id(nr)
        .safeAreaInset(edge: .bottom) {
            if beantwortet { Button(nr + 1 == fragen.count ? "Zum Ergebnis" : "Weiter") { withAnimation(.snappy) { nr += 1; antwort = nil; daneben = nil; folge = nil }; mische() }.buttonStyle(HauptKnopf()).padding(.horizontal, 20).padding(.vertical, 8).background(Farbe.grund) }
        }
    }

    private func ziele(_ s: Lehrstunde.Schritt) -> [Lehrstunde.Marke] { if case let .tippe(z, _, _) = s.aufgabe { z } else { [] } }

    private func waehle(_ i: Int, _ s: Lehrstunde.Schritt) {
        guard !beantwortet else { return }
        withAnimation(.snappy) { antwort = i; folge = s.folgen[i]?.satz; richtig.append(i == 0) }
    }
    private func tippe(_ p: CGPoint, _ l: Lehrstunde, _ s: Lehrstunde.Schritt) {
        guard !beantwortet, case let .tippe(z, _, tipp) = s.aufgabe else { return }
        let r = l.trifft(p.x, p.y, z)
        withAnimation(.snappy) { if !r { daneben = p; folge = tipp }; richtig.append(r) }
    }

    private var schluss: some View {
        let gut = richtig.count { $0 }, offen = gut >= ziel
        return VStack(alignment: .leading, spacing: 8) {
            Spacer(minLength: 0)
            Spielschleim(farbe: modell.stand.schleim.color, stimmung: offen ? .happy : .calm).frame(maxWidth: .infinity).frame(height: 190)
            Text(offen ? "Das Tor ist offen" : "Noch bleibt es zu").font(.saira(.largeTitle, fett: true)).padding(.top, 20)
            Text(offen ? "\(gut) von \(fragen.count) richtig. Du kannst direkt bei „\(Lernpfad.stufen[stufe])“ weitermachen. Alles davor bleibt für dich da." : "\(gut) von \(fragen.count) richtig, \(ziel) brauchst du. Beim nächsten Mal kommen andere Fragen.").foregroundStyle(Farbe.leise)
            Spacer(minLength: 0)
            Button(offen ? "Durchs Tor" : "Noch mal versuchen") { if offen { modell.stand.lektionFertig("tor:\(kasten):\(stufe)"); zurueck() } else { neu() } }.buttonStyle(HauptKnopf())
            if !offen { Button("Zurück zum Weg") { zurueck() }.font(.saira(.body, fett: true)).frame(maxWidth: .infinity, minHeight: 44) }
        }
        .padding(24).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}
