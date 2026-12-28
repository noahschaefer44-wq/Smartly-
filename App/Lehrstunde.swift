import SmartlyCore
import SwiftUI

/// Alle Lektionen, einmal gelesen. Eine kaputte Datei nimmt nur sich selbst mit.
enum Lehrbuch {
    static let alle: [Lehrstunde] = {
        guard let o = Bundle.main.url(forResource: "Content", withExtension: nil)?.appending(path: "lektionen"),
              let d = try? FileManager.default.contentsOfDirectory(at: o, includingPropertiesForKeys: nil) else { return [] }
        return d.filter { $0.pathExtension == "txt" }.sorted { $0.path < $1.path }.flatMap { (try? Lehrstunde.lies(String(contentsOf: $0, encoding: .utf8))) ?? [] }
    }()
    static func im(_ kasten: String) -> [Lehrstunde] { alle.filter { $0.kasten == kasten } }
    static func lektion(_ id: String) -> Lehrstunde? { alle.first { $0.id == id } }
}

/// Slimely erklärt am Brett: Jeder Satz bewegt etwas, zwischendurch bist du dran.
struct LehrAnsicht: View {
    let id: String
    @Environment(\.inhalte) private var inhalte
    @Environment(\.dismiss) private var zurueck
    @Environment(\.accessibilityReduceMotion) private var ruhig
    @Environment(AppModell.self) private var modell
    @AppStorage("lektionVorlesen") private var vorlesen = false
    @State private var nr = 0
    @State private var geloest = false
    @State private var falsch = 0
    @State private var daneben: CGPoint?
    @State private var ordnung: [Int] = []
    @State private var gewaehlt: Int?

    var body: some View {
        if let l = Lehrbuch.lektion(id), let k = Spielkasten.alle.first(where: { $0.id == l.kasten }) {
            let s = l.schritte[min(nr, l.schritte.count - 1)]
            VStack(spacing: 0) {
                ProgressView(value: Double(nr + 1), total: Double(l.schritte.count)).tint(Color(ink: k.farbe)).padding(.horizontal, 24).padding(.top, 8)
                    .accessibilityLabel("Schritt \(nr + 1) von \(l.schritte.count)")
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Lehrbild(lektion: l, schritt: s, ziele: geloest ? ziele(s) : [], daneben: daneben) { tippe($0, l, s) }
                            .animation(ruhig ? nil : .spring(duration: 0.75, bounce: 0.18), value: nr)
                            .padding(.top, 16)
                        HStack(alignment: .top, spacing: 10) {
                            Spielschleim(farbe: SlimeTint.blue.color, stimmung: geloest ? .happy : .calm).frame(width: 60)
                            Text(sagt(s)).font(.saira(.title3, fett: true)).frame(maxWidth: .infinity, alignment: .leading)
                                .id(nr).transition(.opacity).fixedSize(horizontal: false, vertical: true)
                        }
                        aufgabe(s)
                    }
                    .padding(.horizontal, 20).padding(.bottom, 20)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .background(Farbe.grund)
            .safeAreaInset(edge: .bottom) { if zeigtKnoepfe(s) { knoepfe(l, k, s) } }
            .navigationTitle(l.titel).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button { vorlesen.toggle(); vorlesen ? lies(s, l) : Hoerer.gemeinsam.stopp() } label: { Image(systemName: vorlesen ? "speaker.wave.2.fill" : "speaker.slash") }
                    .accessibilityLabel(vorlesen ? "Slimely liest vor" : "Vorlesen einschalten")
            }
            .environment(\.akzent, Color(ink: k.farbe))
            .sensoryFeedback(.success, trigger: geloest) { _, n in n }
            .sensoryFeedback(.warning, trigger: falsch)
            .onAppear {
                modell.stand.besucht("l:" + l.id, l.titel)
                if let n = UserDefaults.standard.string(forKey: "lehrschritt").flatMap(Int.init) { nr = min(n, l.schritte.count - 1) }
                if vorlesen { lies(l.schritte[nr], l) }
            }
            .onDisappear { if vorlesen { Hoerer.gemeinsam.stopp() } }
        } else { ContentUnavailableView("Diese Lektion gibt es nicht", systemImage: "book") }
    }

    private func sagt(_ s: Lehrstunde.Schritt) -> String { s.satz }

    private func ziele(_ s: Lehrstunde.Schritt) -> [Lehrstunde.Marke] { if case let .tippe(z, _, _) = s.aufgabe { z } else { [] } }

    @ViewBuilder private func aufgabe(_ s: Lehrstunde.Schritt) -> some View {
        switch s.aufgabe {
        case let .tippe(_, text, tipp):
            VStack(alignment: .leading, spacing: 6) {
                Label(geloest ? "Stimmt" : text, systemImage: geloest ? "checkmark" : "hand.tap").font(.saira(.body, fett: true)).foregroundStyle(geloest ? Farbe.richtig : Farbe.text)
                if falsch > 0, !geloest { Text(tipp).foregroundStyle(Farbe.leise).transition(.opacity) }
            }
            .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Farbe.flaeche, in: .rect(cornerRadius: 14))
        case let .wahl(frage, antworten):
            VStack(alignment: .leading, spacing: 10) {
                Text(frage)
                ForEach(ordnung.isEmpty ? Array(antworten.indices) : ordnung, id: \.self) { i in
                    Button { waehle(i) } label: {
                        HStack {
                            Text(antworten[i]).multilineTextAlignment(.leading)
                            Spacer(minLength: 8)
                            if geloest, i == 0 { Image(systemName: "checkmark").foregroundStyle(Farbe.richtig).accessibilityLabel("richtig") }
                            if gewaehlt == i, i != 0 { Image(systemName: "xmark").foregroundStyle(Farbe.falsch).accessibilityLabel("falsch") }
                        }
                        .padding(.horizontal, 14).padding(.vertical, 10).frame(minHeight: 50).background(Farbe.flaeche, in: .rect(cornerRadius: 14))
                    }
                    .disabled(geloest)
                }
            }
            .onAppear { mische(antworten.count) }.onChange(of: nr) { mische(antworten.count) }
        case nil: EmptyView()
        }
    }

    /// Solange eine Frage offen ist, gehört der Platz unten den Antworten.
    private func zeigtKnoepfe(_ s: Lehrstunde.Schritt) -> Bool { if case .wahl = s.aufgabe { geloest || falsch > 1 } else { true } }

    private func mische(_ n: Int) { ordnung = Array(0..<n).shuffled() }

    private func knoepfe(_ l: Lehrstunde, _ k: Spielkasten, _ s: Lehrstunde.Schritt) -> some View {
        let letzter = nr + 1 >= l.schritte.count
        return HStack(spacing: 12) {
            Button { gehe(nr - 1, l) } label: { Image(systemName: "chevron.left").font(.system(size: 18, weight: .semibold)).frame(width: 56, height: 56).background(Farbe.flaeche, in: .circle) }
                .disabled(nr == 0).opacity(nr == 0 ? 0.35 : 1).accessibilityLabel("Einen Schritt zurück")
            if letzter {
                Button("Fertig") { modell.stand.lektionFertig(l.id); zurueck() }.buttonStyle(HauptKnopf())
            } else {
                if s.aufgabe != nil, !geloest, falsch < 2 {
                    Text("Du bist dran").font(.saira(.body, fett: true)).foregroundStyle(Farbe.leise).frame(maxWidth: .infinity, minHeight: 56).background(Farbe.flaeche, in: .capsule)
                } else {
                    Button(s.aufgabe != nil && !geloest ? "Zeig es mir" : "Weiter") {
                        if s.aufgabe != nil, !geloest { withAnimation { geloest = true } } else { gehe(nr + 1, l) }
                    }
                    .buttonStyle(HauptKnopf())
                }
            }
        }
        .padding(.horizontal, 20).padding(.vertical, 8).background(Farbe.grund)
    }

    private func gehe(_ n: Int, _ l: Lehrstunde) {
        guard l.schritte.indices.contains(n) else { return }
        withAnimation(.easeOut(duration: 0.25)) { nr = n; geloest = false; falsch = 0; gewaehlt = nil; daneben = nil }
        if vorlesen { lies(l.schritte[n], l) }
    }

    private func lies(_ s: Lehrstunde.Schritt, _ l: Lehrstunde) {
        var t = [s.satz]
        switch s.aufgabe { case let .tippe(_, f, _): t.append(f); case let .wahl(f, _): t.append(f); case nil: break }
        Hoerer.gemeinsam.spiele(l.titel, t, aussprache: inhalte.aussprache, leiste: false)
    }

    private func waehle(_ i: Int) {
        guard !geloest else { return }
        withAnimation(.snappy) { gewaehlt = i; if i == 0 { geschafft() } else { falsch += 1 } }
    }

    private func tippe(_ p: CGPoint, _ l: Lehrstunde, _ s: Lehrstunde.Schritt) {
        guard !geloest, case let .tippe(z, _, _) = s.aufgabe else { return }
        withAnimation(.snappy) {
            if l.trifft(p.x, p.y, z) { daneben = nil; geschafft() } else { daneben = p; falsch += 1 }
        }
    }

    private func geschafft() {
        geloest = true
        if falsch == 0 { modell.stand.verdient(3) }
    }
}

/// Das Brett einer Lektion mit allen Steinen. Bewegt wird über die Kennung der Steine.
struct Lehrbild: View {
    let lektion: Lehrstunde
    let schritt: Lehrstunde.Schritt
    var ziele: [Lehrstunde.Marke] = []
    var daneben: CGPoint?
    var tippe: (CGPoint) -> Void = { _ in }

    var body: some View {
        GeometryReader { r in
            let k = r.size.width / 100
            ZStack(alignment: .topLeading) {
                grund
                ForEach(schritt.marken.filter { $0.b == 0 }, id: \.self) { m in feldmarke(m, k).transition(.opacity) }
                ForEach(schritt.steine) { s in
                    Steinbild(stein: s, k: k).position(x: s.x * k, y: s.y * k).zIndex(ebene(s))
                        .transition(.scale(scale: 0.4).combined(with: .opacity))
                }
                ForEach(schritt.marken.filter { $0.b > 0 }, id: \.self) { m in
                    RoundedRectangle(cornerRadius: 3 * k).stroke(farbe(m.farbe), lineWidth: 1.1 * k).frame(width: (m.b + 3.4) * k, height: (m.h + 3.4) * k).position(x: m.x * k, y: m.y * k).zIndex(8).transition(.opacity)
                }
                ForEach(schritt.pfeile, id: \.self) { p in
                    Pfeilform(von: CGPoint(x: p.vonX * k, y: p.vonY * k), nach: CGPoint(x: p.nachX * k, y: p.nachY * k), kopf: 3.6 * k)
                        .stroke(farbe(p.farbe), style: .init(lineWidth: 1.3 * k, lineCap: .round, lineJoin: .round)).zIndex(9).transition(.opacity).allowsHitTesting(false)
                }
                ForEach(ziele, id: \.self) { m in
                    Circle().stroke(Farbe.richtig, lineWidth: 1.1 * k).frame(width: 13 * k, height: 13 * k).position(x: m.x * k, y: m.y * k).zIndex(10).transition(.scale.combined(with: .opacity))
                }
                if let d = daneben {
                    Image(systemName: "xmark").font(.system(size: 6 * k, weight: .bold)).foregroundStyle(Farbe.falsch).position(x: d.x * k, y: d.y * k).zIndex(11)
                }
            }
            .contentShape(.rect)
            .onTapGesture { p in tippe(CGPoint(x: p.x / k, y: p.y / k)) }
        }
        .aspectRatio(100 / lektion.brett.hoehe, contentMode: .fit)
        .clipShape(.rect(cornerRadius: 14))
        .accessibilityElement(children: .ignore).accessibilityLabel(beschreibung)
        .accessibilityActions { ForEach(ziele.isEmpty ? tippziele : [], id: \.self) { z in Button("Auf \(z.feld) tippen") { tippe(CGPoint(x: z.x, y: z.y)) } } }
    }

    private var tippziele: [Lehrstunde.Marke] { if case let .tippe(z, _, _) = schritt.aufgabe { z } else { [] } }
    private var beschreibung: String {
        let t = schritt.steine.map(\.text).filter { !$0.isEmpty }
        return "Bild zur Lektion" + (t.isEmpty ? "" : ": " + t.joined(separator: ", "))
    }

    @ViewBuilder private var grund: some View {
        switch lektion.brett {
        case .schach, .dame: Brettgrund(art: .felder)
        case .muehle: Brettgrund(art: .muehle)
        case .vier: Brettgrund(art: .vier)
        case .immo: Brettgrund(art: .immo)
        case .siedler:
            let s = Siedler(namen: ["A", "B"], ziel: 10, saat: lektion.insel)
            Inselgrund(land: s.land, haefen: s.haefen)
        case .karte: Brettgrund(art: .karte(lektion.gelaende))
        case .tafel: if lektion.gelaende.isEmpty { Brettgrund(art: .tafel) } else { Brettgrund(art: .karte(lektion.gelaende)) }
        }
    }

    private func farbe(_ n: String) -> Color { Color(ink: Lehrstunde.farben[n] ?? 0xF2C14B) }

    /// Große Kästen nach hinten, Figuren und Schrift nach vorn
    private func ebene(_ s: Lehrstunde.Stein) -> Double {
        switch s.art { case .kasten: 2 - s.b * s.h / 10_000; case .slime: 6; case .wort: 7; case .strasse: 3; case .nebel: 6; default: 4 }
    }

    @ViewBuilder private func feldmarke(_ m: Lehrstunde.Marke, _ k: Double) -> some View {
        let c = farbe(m.farbe)
        switch lektion.brett {
        case .schach, .dame: Rectangle().fill(c.opacity(0.72)).frame(width: 12.5 * k, height: 12.5 * k).position(x: m.x * k, y: m.y * k)
        case .immo:
            let r = Immobilien.rahmen(Int(m.feld) ?? 0)
            RoundedRectangle(cornerRadius: k).fill(c.opacity(0.6)).overlay { RoundedRectangle(cornerRadius: k).strokeBorder(c, lineWidth: 0.8 * k) }
                .frame(width: r.b * k, height: r.h * k).position(x: m.x * k, y: m.y * k)
        case .siedler where m.feld.hasPrefix("h"):
            Sechseck().stroke(c, lineWidth: 1.5 * k).frame(width: Siedler.kante * 1.55 * k, height: Siedler.kante * 1.8 * k).position(x: m.x * k, y: m.y * k)
        default: Circle().fill(c.opacity(0.7)).frame(width: 13 * k, height: 13 * k).position(x: m.x * k, y: m.y * k)
        }
    }
}

struct Sechseck: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.addLines([CGPoint(x: r.midX, y: r.minY), CGPoint(x: r.maxX, y: r.minY + r.height / 4), CGPoint(x: r.maxX, y: r.maxY - r.height / 4),
                    CGPoint(x: r.midX, y: r.maxY), CGPoint(x: r.minX, y: r.maxY - r.height / 4), CGPoint(x: r.minX, y: r.minY + r.height / 4)])
        p.closeSubpath()
        return p
    }
}

struct Pfeilform: Shape {
    let von: CGPoint, nach: CGPoint, kopf: Double
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: von)
        p.addLine(to: nach)
        let w = atan2(nach.y - von.y, nach.x - von.x)
        for d in [2.6, -2.6] {
            p.move(to: nach)
            p.addLine(to: CGPoint(x: nach.x + cos(w + d) * kopf, y: nach.y + sin(w + d) * kopf))
        }
        return p
    }
}

private struct Steinbild: View {
    let stein: Lehrstunde.Stein
    let k: Double
    private var ton: UInt32 { Lehrstunde.farben[stein.farbe] ?? 0x9AA0A8 }

    var body: some View {
        let b = stein.b * k, h = stein.h * k
        switch stein.art {
        case let .schach(f): Schachfigur(figur: f).frame(width: 12 * k, height: 12 * k).scaleEffect(1.25)
        case .scheibe, .dame: Spielstein(farbe: ton).frame(width: b)
        case .koenigin: Spielstein(farbe: ton, dame: true).frame(width: b)
        case .kasten: schrift(4.2).frame(width: b, height: h).background(Color(ink: ton), in: .rect(cornerRadius: min(2.4 * k, h / 3)))
        case .kreis: schrift(4).frame(width: b, height: h).background(Color(ink: ton), in: .ellipse)
        case .truppe:
            schrift(3.4).frame(width: b, height: h).background(Color(ink: ton), in: .rect(cornerRadius: 0.8 * k))
                .overlay { RoundedRectangle(cornerRadius: 0.8 * k).strokeBorder(.black.opacity(0.35), lineWidth: 0.5 * k) }.rotationEffect(.degrees(stein.dreh))
        case .slime:
            Spielschleim(farbe: ton).frame(width: b * 1.05)
                .overlay(alignment: .bottom) { if !stein.text.isEmpty { Text(stein.text).font(.custom("Saira-SemiBold", fixedSize: 3.9 * k)).foregroundStyle(Farbe.text).fixedSize().offset(y: 5.4 * k) } }
        case .wort:
            Text(stein.text).font(.custom("Saira-SemiBold", fixedSize: stein.h * k)).foregroundStyle(stein.farbe == "schwarz" ? Farbe.text : Color(ink: ton)).multilineTextAlignment(.center)
                .lineLimit(2).minimumScaleFactor(0.6).frame(width: max(10, b))
        case let .spielkarte(c): Kartenbild(karte: c).frame(width: b)
        case .rueckseite: Kartenbild(karte: nil).frame(width: b)
        case let .wuerfel(n): Wuerfelbild(augen: n, farbe: Color(ink: ton), punkt: Spielfarbe.schrift(auf: ton)).frame(width: b)
        case let .haus(n): Hausbild(anzahl: n, farbe: ton).frame(width: 7.4 * k)
        case .siedlung: Siedlungsbild(farbe: ton, stadt: false).frame(width: 6 * k, height: 6 * k)
        case .stadt: Siedlungsbild(farbe: ton, stadt: true).frame(width: 9 * k, height: 7.4 * k)
        case .strasse: Capsule().fill(Color(ink: ton)).overlay { Capsule().strokeBorder(.white, lineWidth: 0.35 * k) }.frame(width: Siedler.kante * 0.76 * k, height: 2.3 * k).rotationEffect(.degrees(stein.dreh))
        case .nebel: Image(systemName: "cloud.fog.fill").font(.system(size: 9 * k)).foregroundStyle(Color(ink: 0x3E424B)).shadow(color: .white.opacity(0.7), radius: 1)
        }
    }

    private func schrift(_ g: Double) -> some View {
        Text(stein.text).font(.custom("Saira-SemiBold", fixedSize: g * k)).foregroundStyle(Spielfarbe.schrift(auf: ton)).multilineTextAlignment(.center)
            .lineLimit(3).minimumScaleFactor(0.5).padding(.horizontal, 0.8 * k)
    }
}
