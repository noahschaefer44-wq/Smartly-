import SmartlyCore
import SwiftUI

/// Dame, Mühle und Vier gewinnt gegen Slimely. Du bist Orange.
struct Brettpartie: View {
    enum Regeln { case dame, muehle, vier }
    let regeln: Regeln
    @Environment(Stationspartie.self) private var station: Stationspartie?
    var body: some View {
        switch regeln {
        case .dame: Partie<Dame, Damebrett>(name: "dame", titel: "Dame", szene: "kultur", neu: { if case let .dame(s)? = station?.spiel.start { s } else { Dame() } }) { Damebrett(partie: $0, ich: $1, gewaehlt: $2, tipp: $3, darf: $4, zieh: $5) }
        case .muehle: Partie<Muehle, Muehlebrett>(name: "muehle", titel: "Mühle", szene: "natur", neu: { if case let .muehle(s)? = station?.spiel.start { s } else { Muehle() } }) { Muehlebrett(partie: $0, ich: $1, gewaehlt: $2, tipp: $3, darf: $4, zieh: $5) }
        case .vier: Partie<VierGewinnt, Vierbrett>(name: "vier", titel: "Vier gewinnt", szene: "videospiele", neu: { if case let .vier(s)? = station?.spiel.start { s } else { VierGewinnt() } }) { Vierbrett(partie: $0, ich: $1, gewaehlt: $2, tipp: $3, darf: $4, zieh: $5) }
        }
    }
}

private struct Partie<S: Zugspiel, Brett: View>: View {
    let name: String, titel: String, szene: String
    let neu: () -> S
    let brett: (S, Int, Binding<Int?>, S.Zug?, Bool, @escaping (S.Zug) -> Void) -> Brett

    @Environment(AppModell.self) private var modell
    @Environment(Stationspartie.self) private var station: Stationspartie?
    @AppStorage("brettStufe") private var stufe = 2
    @State private var spiel: S?
    @State private var vorher: [S] = []
    @State private var gewaehlt: Int?
    @State private var tipp: S.Zug?
    @State private var ich = 1
    @State private var denkt = false
    @State private var lauf = 0

    private struct Stand: Codable { let spiel: S, vorher: [S], ich: Int }

    var body: some View {
        let s = spiel ?? neu()
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Spielsatz(satz: satz(s))
                brett(s, ich, $gewaehlt, tipp, s.dran == ich && !denkt && s.ergebnis == nil) { mein($0) }
                    .clipShape(.rect(cornerRadius: 12))
                    .sensoryFeedback(.impact(weight: .light), trigger: vorher.count)
                HStack(spacing: 10) {
                    Spielknopf(titel: "Zurück", bild: "arrow.uturn.backward", aus: denkt || !vorher.contains { $0.dran == ich }) { zurueck() }
                    Spielknopf(titel: "Tipp", bild: "lightbulb", aus: denkt || s.dran != ich || s.ergebnis != nil) { hilfe() }
                    if station == nil { Spielknopf(titel: ich == 1 ? "Als Zweiter" : "Als Erster", bild: "arrow.up.arrow.down", aus: denkt) { ich = -ich; anfang() } }
                }
                if s.ergebnis != nil, station == nil { Button("Neue Partie") { anfang() }.buttonStyle(HauptKnopf()) }
                if station == nil { Staerkewahl(stufe: $stufe) }
            }
            .padding(20)
        }
        .background(Farbe.grund)
        .navigationTitle(titel).navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard spiel == nil else { return }
            if station == nil, let a = Spielstand.lies(Stand.self, name) { spiel = a.spiel; vorher = a.vorher; ich = a.ich } else { spiel = neu() }
            if UserDefaults.standard.bool(forKey: "spielprobe") { probe() }
            gegner()
        }
        .onDisappear { lauf += 1; denkt = false }
    }

    private func satz(_ s: S) -> String {
        if let e = s.ergebnis { return e == 0 ? "Unentschieden. Keiner hat einen Fehler gemacht." : e == ich ? "Du hast gewonnen." : "Diesmal gewinne ich." }
        if denkt { return "Ich überlege kurz." }
        if tipp != nil { return "Das Markierte würde ich spielen." }
        if let m = s as? Muehle {
            if m.setzt(m.dran) { return "Setz einen Stein. Du hast noch \(m.hand[ich == 1 ? 0 : 1])." }
            if m.springt(m.dran) { return "Nur noch drei Steine. Du darfst springen." }
        }
        if let d = s as? Dame, d.zuege().contains(where: { !$0.schlaegt.isEmpty }) { return "Du kannst schlagen, also musst du auch." }
        return vorher.isEmpty ? "Du fängst an." : "Du bist dran."
    }

    private func mein(_ z: S.Zug) {
        guard var s = spiel, s.dran == ich else { return }
        vorher.append(s)
        s.ziehe(z)
        withAnimation(.spring(duration: 0.4, bounce: 0.2)) { spiel = s; gewaehlt = nil; tipp = nil }
        fertig(s)
        gegner()
    }

    private func gegner() {
        guard let s = spiel, s.dran != ich, s.ergebnis == nil else { return }
        denkt = true
        let n = station?.spiel.staerke ?? stufe, l = lauf
        Task {
            async let zug = Self.rechne(s, n)
            try? await Task.sleep(for: .milliseconds(600))
            let z = await zug
            guard l == lauf else { return }
            denkt = false
            guard spiel == s, let z else { return }
            var t = s
            t.ziehe(z)
            vorher.append(s)
            withAnimation(.spring(duration: 0.5, bounce: 0.2)) { spiel = t }
            fertig(t)
        }
    }

    private func fertig(_ s: S) {
        if let station { if let e = s.ergebnis { station.ende(e == ich) }; return }
        if s.ergebnis != nil {
            Spielstand.sichere(Optional<Stand>.none, name)
            if s.ergebnis == ich { modell.stand.spielGewonnen() }
        } else { Spielstand.sichere(Stand(spiel: s, vorher: Array(vorher.suffix(40)), ich: ich), name) }
    }

    private func hilfe() {
        guard let s = spiel else { return }
        denkt = true
        let l = lauf
        Task {
            let z = await Self.rechne(s, 3)
            guard l == lauf else { return }
            denkt = false
            if spiel == s { withAnimation { tipp = z } }
        }
    }

    private func zurueck() {
        guard let i = vorher.lastIndex(where: { $0.dran == ich }) else { return }
        withAnimation(.spring(duration: 0.35)) { spiel = vorher[i]; vorher.removeSubrange(i...); gewaehlt = nil; tipp = nil }
    }

    private func anfang() {
        lauf += 1
        denkt = false
        withAnimation { spiel = neu(); vorher = []; gewaehlt = nil; tipp = nil }
        Spielstand.sichere(Optional<Stand>.none, name)
        gegner()
    }

    /// Ein paar Züge für das Bildschirmfoto
    private func probe() {
        var s = neu(), z = Zufall(5)
        for _ in 0..<(s is VierGewinnt ? 12 : 14) where s.ergebnis == nil { if let q = s.zuege().randomElement(using: &z) { s.ziehe(q) } }
        spiel = s
        ich = s.dran
    }

    @concurrent nonisolated private static func rechne(_ s: S, _ n: Int) async -> S.Zug? { Vordenker.zug(s, stufe: n) }
}

/// Du bist Orange, egal ob du anfängst.
private func ton(_ seite: Int, ich: Int) -> UInt32 { Spielfarbe.zahlen[seite == ich ? 0 : 1] }

private struct Damebrett: View {
    let partie: Dame
    let ich: Int
    @Binding var gewaehlt: Int?
    let tipp: Dame.Zug?
    let darf: Bool
    let zieh: (Dame.Zug) -> Void

    var body: some View {
        let alle = darf ? partie.zuege() : []
        let ziele = Set(alle.filter { $0.von == gewaehlt }.map(\.nach)), kann = Set(alle.map(\.von))
        GeometryReader { r in
            let f = r.size.width / 8
            ZStack(alignment: .topLeading) {
                Brettgrund(art: .felder)
                ForEach(Array(markiert.union(partie.letzter.map { Set([$0.von, $0.nach]) } ?? [])), id: \.self) { i in
                    Rectangle().fill((markiert.contains(i) ? Farbe.orange : Color.white).opacity(markiert.contains(i) ? 0.85 : 0.3)).frame(width: f, height: f).position(ort(i, f))
                }
                ForEach(0..<64, id: \.self) { i in
                    if partie.felder[i] != 0 {
                        let s = partie.felder[i] > 0 ? 1 : -1
                        Spielstein(farbe: ton(s, ich: ich), dame: abs(partie.felder[i]) == 2).frame(width: f * 0.8)
                            .overlay { if i == gewaehlt { Circle().stroke(Farbe.text, lineWidth: 3) } }
                            .scaleEffect(kann.contains(i) && gewaehlt == nil ? 1.05 : 1).position(ort(i, f)).transition(.scale.combined(with: .opacity))
                    }
                }
                ForEach(Array(ziele), id: \.self) { i in Circle().fill(Farbe.richtig).frame(width: f * 0.32).position(ort(i, f)) }
            }
            .contentShape(.rect)
            .onTapGesture { p in tippe(Int(p.y / f) * 8 + Int(p.x / f), alle) }
            .accessibilityElement(children: .ignore).accessibilityLabel("Damebrett")
            .accessibilityActions { ForEach(alle, id: \.self) { z in Button("\(name(z.von)) nach \(name(z.nach))") { zieh(z) } } }
        }
        .aspectRatio(1, contentMode: .fit)
    }
    private var markiert: Set<Int> { tipp.map { Set($0.weg) } ?? [] }
    private func ort(_ i: Int, _ f: Double) -> CGPoint { CGPoint(x: (Double(i % 8) + 0.5) * f, y: (Double(i / 8) + 0.5) * f) }
    private func name(_ i: Int) -> String { ["a", "b", "c", "d", "e", "f", "g", "h"][i % 8] + "\(8 - i / 8)" }
    private func tippe(_ i: Int, _ alle: [Dame.Zug]) {
        if let g = gewaehlt, let z = alle.filter({ $0.von == g && $0.nach == i }).max(by: { $0.schlaegt.count < $1.schlaegt.count }) { zieh(z); return }
        gewaehlt = alle.contains { $0.von == i } && gewaehlt != i ? i : nil
    }
}

private struct Muehlebrett: View {
    let partie: Muehle
    let ich: Int
    @Binding var gewaehlt: Int?
    let tipp: Muehle.Zug?
    let darf: Bool
    let zieh: (Muehle.Zug) -> Void
    /// Zug, der eine Mühle schließt: Jetzt fehlt noch, welcher Stein weg soll.
    @State private var schliesst: (von: Int?, nach: Int)?

    var body: some View {
        VStack(spacing: 12) {
            GeometryReader { r in
                let k = r.size.width / 100
                ZStack(alignment: .topLeading) {
                    Brettgrund(art: .muehle)
                    ForEach(0..<24, id: \.self) { i in
                        if hell(i) { Circle().fill(Farbe.richtig.opacity(0.85)).frame(width: (partie.felder[i] == 0 ? 6 : 13) * k).position(ort(i, k)) }
                        if tippt(i) { Circle().fill(Farbe.orange).frame(width: 13 * k).position(ort(i, k)) }
                    }
                    ForEach(0..<24, id: \.self) { i in
                        let s = schliesst?.nach == i ? Int8(partie.dran) : schliesst?.von == i ? 0 : partie.felder[i]
                        if s != 0 {
                            Spielstein(farbe: ton(Int(s), ich: ich)).frame(width: 10 * k).overlay { if i == gewaehlt { Circle().stroke(Farbe.text, lineWidth: 3) } }
                                .position(ort(i, k)).transition(.scale.combined(with: .opacity))
                        }
                    }
                }
                .contentShape(.rect)
                .onTapGesture { p in
                    let i = (0..<24).min { abstand($0, p, k) < abstand($1, p, k) }!
                    if abstand(i, p, k) < 9 * k { tippe(i) }
                }
                .accessibilityElement(children: .ignore).accessibilityLabel("Mühlebrett")
                .accessibilityActions { ForEach(darf ? Array(partie.zuege().prefix(24)) : [], id: \.self) { z in Button(sprich(z)) { zieh(z) } } }
            }
            .aspectRatio(1, contentMode: .fit)
            HStack {
                vorrat(ich)
                Spacer()
                if schliesst != nil { Text("Mühle. Nimm einen Stein weg.").font(.saira(.subheadline, fett: true)) }
                Spacer()
                vorrat(-ich)
            }
            .frame(minHeight: 24)
        }
        .onChange(of: partie) { schliesst = nil }
    }

    private func vorrat(_ s: Int) -> some View {
        HStack(spacing: -8) { ForEach(0..<partie.hand[s > 0 ? 0 : 1], id: \.self) { _ in Spielstein(farbe: ton(s, ich: ich)).frame(width: 18) } }.accessibilityHidden(true)
    }
    private func ort(_ i: Int, _ k: Double) -> CGPoint { let p = Muehle.punkte[i]; return CGPoint(x: (8 + Double(p.x) * 14) * k, y: (8 + Double(p.y) * 14) * k) }
    private func abstand(_ i: Int, _ p: CGPoint, _ k: Double) -> Double { let o = ort(i, k); return hypot(o.x - p.x, o.y - p.y) }
    private func tippt(_ i: Int) -> Bool { tipp.map { $0.von == i || $0.nach == i || $0.nimmt == i } ?? false }
    private func hell(_ i: Int) -> Bool {
        guard darf else { return false }
        if schliesst != nil { return partie.nehmbar(von: partie.dran).contains(i) }
        if let g = gewaehlt { return partie.wege().contains { $0.von == g && $0.nach == i } }
        return false
    }
    private func sprich(_ z: Muehle.Zug) -> String {
        func n(_ i: Int) -> String { let p = Muehle.punkte[i]; return ["a", "b", "c", "d", "e", "f", "g"][p.x] + "\(7 - p.y)" }
        return (z.von.map { n($0) + " nach " } ?? "Setzen auf ") + n(z.nach) + (z.nimmt.map { ", nimmt " + n($0) } ?? "")
    }
    private func tippe(_ i: Int) {
        guard darf else { return }
        if let s = schliesst {
            if partie.nehmbar(von: partie.dran).contains(i) { schliesst = nil; zieh(.init(von: s.von, nach: s.nach, nimmt: i)) } else if i == s.nach { withAnimation { schliesst = nil } }
            return
        }
        let von = partie.setzt(partie.dran) ? nil : gewaehlt
        if partie.wege().contains(where: { $0.von == von && $0.nach == i }) {
            if partie.schliesst(von, i), !partie.nehmbar(von: partie.dran).isEmpty { withAnimation(.snappy) { schliesst = (von, i); gewaehlt = nil } } else { zieh(.init(von: von, nach: i, nimmt: nil)) }
        } else { gewaehlt = Int(partie.felder[i]) == partie.dran && !partie.setzt(partie.dran) && gewaehlt != i ? i : nil }
    }
}

private struct Vierbrett: View {
    let partie: VierGewinnt
    let ich: Int
    @Binding var gewaehlt: Int?
    let tipp: Int?
    let darf: Bool
    let zieh: (Int) -> Void

    var body: some View {
        GeometryReader { r in
            let b = r.size.width / 7, h = r.size.height / 6
            ZStack(alignment: .topLeading) {
                Brettgrund(art: .vier)
                if let tipp { RoundedRectangle(cornerRadius: 8).stroke(Farbe.orange, lineWidth: 4).frame(width: b, height: r.size.height).position(x: (Double(tipp) + 0.5) * b, y: r.size.height / 2) }
                ForEach(0..<42, id: \.self) { i in
                    if partie.felder[i] != 0 {
                        let zeile = Double(i / 7)
                        Spielstein(farbe: ton(Int(partie.felder[i]), ich: ich)).frame(width: b * 0.86)
                            .overlay { if partie.reihe.contains(i) { Circle().stroke(.white, lineWidth: 4) } else if partie.letzter == i { Circle().fill(.white).frame(width: b * 0.16) } }
                            .position(x: (Double(i % 7) + 0.5) * b, y: (5.5 - zeile) * h)
                            .transition(.offset(y: -(6 - zeile) * h))
                    }
                }
            }
            .contentShape(.rect)
            .onTapGesture { p in let x = min(6, max(0, Int(p.x / b))); if darf, partie.zuege().contains(x) { zieh(x) } }
            .accessibilityElement(children: .ignore).accessibilityLabel("Vier gewinnt")
            .accessibilityActions { ForEach(darf ? partie.zuege() : [], id: \.self) { x in Button("Spalte \(x + 1)") { zieh(x) } } }
        }
        .aspectRatio(100 / 86, contentMode: .fit)
    }
}
