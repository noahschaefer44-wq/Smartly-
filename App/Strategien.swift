import SmartlyCore
import SwiftUI

/// „Was ist gerade los?“ Slimely fragt, du antwortest mit deiner Lage und landest in einem Fall, den du selbst entscheidest.
struct Strategiebereich: View {
    @Environment(AppModell.self) private var modell
    /// Wie weit jede Antwort vom linken Rand entfernt ist, wie Nachrichten im Chat
    private static let luecken: [Double] = [56, 24, 72, 96, 40, 64, 32]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .bottom, spacing: 4) {
                Wegslimely().frame(width: 128)
                Text("Was ist gerade los?").font(.saira(.title2, fett: true)).padding(.horizontal, 18).padding(.vertical, 14)
                    .background(Farbe.flaeche, in: UnevenRoundedRectangle(topLeadingRadius: 20, bottomLeadingRadius: 4, bottomTrailingRadius: 20, topTrailingRadius: 20)).padding(.bottom, 34)
            }
            .padding(.leading, 8)
            ForEach(Array(Lebenslage.alle.enumerated()), id: \.element.id) { i, l in
                let fertig = l.faelle.count { modell.stand.lektionen.contains($0) }
                NavigationLink(value: Ziel.lage(l.id)) {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(l.titel).font(.saira(.title3, fett: true))
                            Text(fertig == 0 ? l.unten : "\(fertig) von \(l.faelle.count) entschieden").font(.saira(.footnote)).opacity(0.92)
                        }
                        .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        Slimely(name: l.szene).frame(width: 76)
                    }
                    .foregroundStyle(.white).padding(.leading, 18).padding(.trailing, 10).padding(.vertical, 8)
                    .background(Color(ink: l.farbe), in: UnevenRoundedRectangle(topLeadingRadius: 20, bottomLeadingRadius: 20, bottomTrailingRadius: 4, topTrailingRadius: 20))
                }
                .padding(.leading, Self.luecken[i % Self.luecken.count])
            }
        }
        .padding(.trailing, 16).padding(.bottom, 24)
    }
}

struct LageAnsicht: View {
    let id: String
    @Environment(AppModell.self) private var modell
    var body: some View {
        if let l = Lebenslage.alle.first(where: { $0.id == id }) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 4) {
                        Slimely(name: l.szene).frame(height: 132).frame(maxWidth: .infinity)
                        Text(l.titel).font(.saira(.largeTitle, fett: true)).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                        Text("Such dir aus, was am besten passt. Du entscheidest und siehst, was daraus wird.").opacity(0.92)
                    }
                    .foregroundStyle(.white).padding(24).frame(maxWidth: .infinity, alignment: .leading).background(Color(ink: l.farbe).padding(.top, -600))
                    ForEach(l.faelle.compactMap { Lehrbuch.lektion($0) }) { x in
                        let fertig = modell.stand.lektionen.contains(x.id)
                        NavigationLink(value: Ziel.lektion(x.id)) {
                            HStack(spacing: 14) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(x.unten).font(.saira(.title3, fett: true))
                                    Text(fertig ? "Heißt: \(x.titel)" : "\(x.minuten) min").font(.saira(.subheadline)).foregroundStyle(Farbe.leise)
                                }
                                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 0)
                                Image(systemName: fertig ? "checkmark.circle.fill" : "chevron.right").foregroundStyle(fertig ? Color(ink: l.farbe) : Farbe.leise).accessibilityLabel(fertig ? "entschieden" : "")
                            }
                            .padding(.horizontal, 24).padding(.vertical, 18).contentShape(.rect)
                        }
                        Divider().padding(.leading, 24)
                    }
                }
                .padding(.bottom, 24)
            }
            .background(Farbe.grund)
            .navigationTitle("").navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color(ink: l.farbe), for: .navigationBar).toolbarBackground(.visible, for: .navigationBar).toolbarColorScheme(.dark, for: .navigationBar)
        }
    }
}
