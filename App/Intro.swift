import SmartlyCore
import SwiftUI

/// Beim ersten Start: Slimely stellt sich vor, fragt nach Themen und zeigt, was wo ist.
struct Intro: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell
    @AppStorage("introFertig") private var fertig = false
    @AppStorage(Mitteilungen.an) private var mitteilungen = false
    @State private var seite = UserDefaults.standard.integer(forKey: "introseite")

    private static let wege: [(String, String, String)] = [
        ("sun.max", "Heute", "Dein Thema des Tages und was an diesem Tag früher passiert ist."),
        ("square.grid.2x2", "Entdecken", "Alle Bereiche und die Suche. Die Uhr oben zeigt deinen Verlauf."),
        ("bubble.left.and.bubble.right", "Slimely", "Hier redest und debattierst du mit mir und lernst, bei neuen Themen mitzureden."),
        ("globe.europe.africa", "Karte", "Wo etwas passiert ist. Tipp auf ein Land."),
        ("puzzlepiece", "Spielen", "Quiz, Mythen, Schach und mehr."),
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                if seite < 2 { Button("Überspringen") { schluss() }.foregroundStyle(Farbe.leise).frame(minHeight: 44) }
            }
            .padding(.horizontal, 24)
            LebenderSlimely(stimmung: seite == 2 ? .happy : .calm).frame(height: seite == 0 ? 230 : 130).padding(.top, seite == 0 ? 60 : 0)
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    switch seite {
                    case 0:
                        Text("Hallo, ich bin Slimely.").font(.saira(.largeTitle, fett: true)).accessibilityAddTraits(.isHeader)
                        Text("Ich habe \(inhalte.schnellkurse.isEmpty ? "viel" : "mehr als 57.000 Seiten") gelesen und erzähle gern davon. Du kannst mich antippen und ziehen, das kitzelt nur.").font(.saira(.title3))
                    case 1:
                        Text("Was interessiert dich?").font(.saira(.largeTitle, fett: true)).accessibilityAddTraits(.isHeader)
                        Text("Daraus suche ich dein Thema des Tages. Du kannst das später unter „Ich“ ändern.").foregroundStyle(Farbe.leise)
                        InteressenWahl()
                    default:
                        Text("So findest du alles").font(.saira(.largeTitle, fett: true)).accessibilityAddTraits(.isHeader)
                        ForEach(Self.wege, id: \.1) { w in
                            HStack(alignment: .top, spacing: 16) {
                                Image(systemName: w.0).font(.title3).foregroundStyle(Farbe.slimely).frame(width: 32)
                                VStack(alignment: .leading, spacing: 2) { Text(w.1).font(.saira(.body, fett: true)); Text(w.2).foregroundStyle(Farbe.leise) }
                            }
                            .accessibilityElement(children: .combine)
                        }
                        Toggle("Jeden Tag ein Fakt als Mitteilung", isOn: $mitteilungen).tint(Farbe.slimely).padding(.top, 8)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(24)
            }
            Button(seite == 2 ? "Fertig" : "Weiter") { if seite == 2 { schluss() } else { withAnimation(.snappy) { seite += 1 } } }
                .buttonStyle(HauptKnopf()).padding(.horizontal, 24).padding(.bottom, 12)
        }
        .font(.saira(.body)).foregroundStyle(Farbe.text).background(Farbe.grund)
        .buttonStyle(RuhigerKnopf())
        .onChange(of: mitteilungen) { _, an in
            guard an else { return }
            Task { if await Mitteilungen.erlaubnis() { await Mitteilungen.planen(inhalte, interessen: modell.stand.interessen) } else { mitteilungen = false } }
        }
    }

    private func schluss() { fertig = true }
}

struct InteressenWahl: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(AppModell.self) private var modell
    var body: some View {
        LazyVGrid(columns: [.init(.adaptive(minimum: 150), spacing: 8)], spacing: 8) {
            ForEach(inhalte.bereiche.sorted { $0.titel < $1.titel }) { b in
                let an = modell.stand.interessen.contains(b.id)
                Button {
                    if an { modell.stand.interessen.removeAll { $0 == b.id } } else { modell.stand.interessen.append(b.id) }
                } label: {
                    HStack {
                        Text(b.titel).font(.saira(.subheadline, fett: true)).multilineTextAlignment(.leading)
                        Spacer(minLength: 4)
                        if an { Image(systemName: "checkmark") }
                    }
                    .padding(12).frame(maxWidth: .infinity, minHeight: 60)
                    .foregroundStyle(an ? .white : Farbe.text).background(an ? Farbe.bereich(b.id) : Farbe.flaeche, in: .rect(cornerRadius: 14))
                }
                .accessibilityAddTraits(an ? .isSelected : [])
            }
        }
    }
}
