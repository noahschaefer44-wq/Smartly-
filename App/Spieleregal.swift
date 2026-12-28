import SmartlyCore
import SwiftUI

/// Alle Spiele als Landschaft übereinander: Jeder Hügel ist eine Welt, und Slimelys Spur zeigt, wie weit du dort bist.
struct Spielebereich: View {
    @Environment(AppModell.self) private var modell
    @AppStorage("letzterPfad") private var letzter = ""

    var body: some View {
        let kaesten = Spielkasten.alle.filter { $0.spiel != nil }
        // Wo man zuletzt war, liegt oben.
        let sortiert = kaesten.filter { $0.id == letzter } + kaesten.filter { $0.id != letzter }
        VStack(spacing: 0) {
            Tagesraetsel().padding(.horizontal, 24).padding(.bottom, 18)
            ForEach(Array(sortiert.enumerated()), id: \.element.id) { i, k in
                NavigationLink(value: Ziel.kasten(k.id)) { Huegel(kasten: k, nr: i, vorher: i == 0 ? nil : sortiert[i - 1].id, zuletzt: k.id == letzter) }
            }
            VStack(spacing: 0) {
                NavigationLink(value: Ziel.kasten("klassiker")) { Zeile(titel: "Mehr Brettspiele", unten: "Risiko, Carcassonne, Schere Stein Papier", slimely: "europa") }
                Divider()
                NavigationLink(value: Ziel.schrank) { Zeile(titel: "Pokale und Schrank", unten: "\(Kleidung.alle.count { modell.stand.hat($0) }) von \(Kleidung.alle.count) Sachen gewonnen", slimely: "rekorde") }
            }
            .padding(.horizontal, 24).padding(.top, 8)
        }
    }
}

/// Jeden Tag eine Stellung mit genau einer Lösung
private struct Tagesraetsel: View {
    @Environment(AppModell.self) private var modell
    var body: some View {
        if let r = Lehrbuch.heute() {
            let f = modell.stand.lektionen, geloest = f.contains(Lehrbuch.raetselkennung()), serie = Lehrbuch.raetselserie(f)
            NavigationLink(value: Ziel.lektion(r.id)) {
                HStack(spacing: 16) {
                    Lehrbild(lektion: r, schritt: geloest ? r.schritte[r.schritte.count - 1] : r.schritte[0]).frame(width: 108).allowsHitTesting(false).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Rätsel des Tages").font(.saira(.title3, fett: true))
                        Text(geloest ? "Gelöst. Morgen kommt das nächste." : "\(r.titel): \(r.schritte[0].satz)").font(.saira(.subheadline)).foregroundStyle(Farbe.leise)
                        if serie > 1 { Text("\(serie) Tage in Folge").font(.saira(.subheadline, fett: true)) }
                    }
                    .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
            }
            .accessibilityElement(children: .combine)
        }
    }
}

private struct Huegel: View {
    let kasten: Spielkasten, nr: Int, vorher: String?, zuletzt: Bool
    @Environment(AppModell.self) private var modell

    var body: some View {
        let f = modell.stand.lektionen
        if let p = Lernpfad.zu(kasten.id) {
            let stufe = p.hier(f)?.stufe ?? 2, welt = Spielwelt[kasten.id], anteil = Double(p.geschafft(f)) / Double(p.laenge)
            GeometryReader { r in
                let b = r.size.width
                let punkte = (0...6).map { i -> CGPoint in let t = Double(i) / 6; return CGPoint(x: 30 + t * (b - 96), y: 142 + 9 * sin(t * 7 + Double(nr))) }
                let spur = Spur(punkte: punkte, quer: true), ich = punkt(punkte, anteil)
                ZStack(alignment: .topLeading) {
                    Weltboden.farbe(kasten.id, stufe)
                    Welle(phase: Double(nr) * 1.9).fill(vorher.map { boden($0, f) } ?? Farbe.grund).frame(height: 30).offset(y: -1)
                    ForEach(Array(welt.dinge[stufe].prefix(3).enumerated()), id: \.offset) { i, c in
                        Ding(code: c).frame(width: [74.0, 62, 56][i]).position(x: b * [0.9, 0.7, 0.54][i], y: [82.0, 94, 74][i])
                    }
                    Schleimspur(spur: spur, bis: anteil, farbe: modell.stand.schleim.color, breit: 16)
                    Ding(code: Kleidung.pokal(kasten.id), unten: 176).frame(width: 50).saturation(p.pokal(f) ? 1 : 0).opacity(p.pokal(f) ? 1 : 0.4).position(x: b - 36, y: 142)
                    Spielschleim(farbe: modell.stand.schleim.color).frame(width: 52).position(x: ich.x, y: ich.y - 14)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(kasten.titel).font(.saira(.title2, fett: true))
                        Text(unten(p, f)).font(.saira(.subheadline)).foregroundStyle(Farbe.leise)
                    }
                    .frame(maxWidth: b * 0.62, alignment: .leading).multilineTextAlignment(.leading).padding(.leading, 24).padding(.top, 38)
                }
            }
            .frame(height: 178).clipped().contentShape(.rect)
            .accessibilityElement(children: .ignore).accessibilityAddTraits(.isButton)
            .accessibilityLabel("\(kasten.titel). \(unten(p, f)). \(p.geschafft(f)) von \(p.laenge) Stationen geschafft")
        }
    }

    private func boden(_ k: String, _ f: Set<String>) -> Color { Weltboden.farbe(k, Lernpfad.zu(k)?.hier(f)?.stufe ?? 2) }
    private func unten(_ p: Lernpfad, _ f: Set<String>) -> String {
        guard let h = p.hier(f) else { return "Alles geschafft" }
        return p.geschafft(f) == 0 && h.stufe == 0 ? kasten.unten : "\(Lernpfad.stufen[h.stufe]), als Nächstes: \(h.titel)"
    }
    private func punkt(_ l: [CGPoint], _ t: Double) -> CGPoint {
        let i = min(l.count - 2, Int(t * Double(l.count - 1))), r = t * Double(l.count - 1) - Double(i)
        return CGPoint(x: l[i].x + (l[i + 1].x - l[i].x) * r, y: l[i].y + (l[i + 1].y - l[i].y) * r)
    }
}

/// Führt zum Weg durch ein Spiel, zu den Lagen oder zu den Lektionen ohne Partie.
struct KastenAnsicht: View {
    let id: String
    @Environment(AppModell.self) private var modell

    var body: some View {
        if let k = Spielkasten.alle.first(where: { $0.id == id }) {
            if let p = Lernpfad.zu(k.id) { PfadAnsicht(kasten: k, pfad: p) } else if k.id == "klassiker" { liste(k) } else {
                ScrollView { Strategiebereich().padding(.top, 12) }.background(Farbe.grund).navigationTitle("Strategien").navigationBarTitleDisplayMode(.inline)
            }
        } else { ContentUnavailableView("Dieses Spiel gibt es nicht", systemImage: "shippingbox") }
    }

    private func liste(_ k: Spielkasten) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Lehrbuch.im(k.id)) { x in
                    NavigationLink(value: Ziel.lektion(x.id)) {
                        HStack(spacing: 14) {
                            Lehrbild(lektion: x, schritt: x.vorschau).frame(width: 104).clipShape(.rect(cornerRadius: 8)).allowsHitTesting(false).accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(x.titel).font(.saira(.title3, fett: true))
                                Text(x.unten).foregroundStyle(Farbe.leise)
                            }
                            .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                            if modell.stand.lektionen.contains(x.id) { Image(systemName: "checkmark.circle.fill").foregroundStyle(Farbe.richtig).accessibilityLabel("geschafft") }
                        }
                        .padding(.vertical, 12).contentShape(.rect)
                    }
                    Divider()
                }
            }
            .padding(24)
        }
        .background(Farbe.grund).navigationTitle(k.titel)
    }
}

struct SpielAnsicht: View {
    let spiel: Spielkasten.Spiel
    var body: some View {
        switch spiel {
        case .schach: SchachAnsicht()
        case .dame: Brettpartie(regeln: .dame)
        case .muehle: Brettpartie(regeln: .muehle)
        case .vier: Brettpartie(regeln: .vier)
        case .schleimhausen: SchleimhausenAnsicht()
        case .neuland: NeulandAnsicht()
        case .poker: PokerAnsicht()
        }
    }
}

// MARK: Pokale und Schrank

/// Regal mit sieben Pokalen, darunter alles zum Anziehen
struct SchrankAnsicht: View {
    @Environment(AppModell.self) private var modell
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                Wegslimely().frame(maxWidth: .infinity).frame(height: 190)
                Block(titel: "Pokale") { VStack(spacing: 14) { brett(Array(Spielwelt.kaesten.prefix(4))); brett(Array(Spielwelt.kaesten.dropFirst(4))) } }
                Kleiderschrank()
            }
            .padding(24)
        }
        .background(Farbe.grund).navigationTitle("Pokale und Schrank").navigationBarTitleDisplayMode(.inline)
    }

    private func brett(_ l: [String]) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: 0) {
                ForEach(l, id: \.self) { k in
                    let da = modell.stand.lektionen.contains("boss:\(k):2")
                    Ding(code: Kleidung.pokal(k), unten: 176).frame(width: 74).saturation(da ? 1 : 0).opacity(da ? 1 : 0.28).frame(maxWidth: .infinity)
                        .accessibilityHidden(false).accessibilityLabel("\(Spielkasten.alle.first { $0.id == k }?.titel ?? k): \(da ? "Pokal gewonnen" : "noch kein Pokal")")
                }
            }
            RoundedRectangle(cornerRadius: 3).fill(Color(ink: 0x96683F)).frame(height: 10)
            HStack(spacing: 0) { ForEach(l, id: \.self) { k in Text(Spielkasten.alle.first { $0.id == k }?.titel ?? k).font(.saira(.footnote)).foregroundStyle(Farbe.leise).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity) } }.padding(.top, 6).accessibilityHidden(true)
        }
    }
}

struct Kleiderschrank: View {
    @Environment(AppModell.self) private var modell
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            reihe("Hüte", .hut, modell.stand.hut)
            reihe("Zum Umhängen", .kleid, modell.stand.kleid)
        }
    }

    private func reihe(_ titel: String, _ platz: Kleidung.Platz, _ an: String?) -> some View {
        let alle = Kleidung.alle.filter { $0.platz == platz }, meine = alle.filter { modell.stand.hat($0) }, fehlt = alle.filter { !modell.stand.hat($0) }
        return Block(titel: titel) {
            if meine.isEmpty { Text("Hier hängt noch nichts. Endgegner tragen, was dir fehlt.").foregroundStyle(Farbe.leise) }
            LazyVGrid(columns: [.init(.adaptive(minimum: 96), spacing: 8)], spacing: 8) {
                ForEach(meine) { k in
                    Button { zieh(k, an == k.id) } label: { kachel(k, an: an == k.id, da: true) }.accessibilityAddTraits(an == k.id ? .isSelected : [])
                }
                ForEach(fehlt) { k in kachel(k, an: false, da: false) }
            }
        }
    }

    private func kachel(_ k: Kleidung, an: Bool, da: Bool) -> some View {
        VStack(spacing: 4) {
            SlimeStill(look: SlimeLook(color: modell.stand.schleimfarbe.color, tragt: [k.code])).frame(height: 76).saturation(da ? 1 : 0).opacity(da ? 1 : 0.3)
            Text(k.name).font(.saira(.footnote, fett: an)).foregroundStyle(da ? Farbe.text : Farbe.leise).lineLimit(1).minimumScaleFactor(0.75)
        }
        .padding(8).frame(maxWidth: .infinity).background(an ? Farbe.flaeche : .clear, in: .rect(cornerRadius: 14))
        .accessibilityElement(children: .ignore).accessibilityLabel(k.name + (da ? "" : ", noch nicht gewonnen"))
    }

    private func zieh(_ k: Kleidung, _ aus: Bool) {
        withAnimation(.snappy) {
            if !aus { modell.stand.zieheAn(k) } else if k.platz == .hut { modell.stand.hut = nil } else { modell.stand.kleid = nil }
        }
    }
}
