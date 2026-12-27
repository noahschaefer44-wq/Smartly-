import SmartlyCore
import SwiftUI

/// Ein Jahr wählen und sehen, was damals geschah, gebaut wurde, wer geboren wurde und wer starb.
struct ZeitmaschineAnsicht: View {
    @Environment(\.archiv) private var archiv
    @Environment(\.inhalte) private var inhalte
    @State private var jahr: Int
    @State private var getippt = ""
    @State private var fragt = false

    init(jahr: Int) { _jahr = State(initialValue: jahr) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                HStack {
                    Button { jahr -= 1 } label: { Image(systemName: "chevron.left").font(.title2).frame(width: 56, height: 72) }.accessibilityLabel("Ein Jahr zurück")
                    Button { getippt = ""; fragt = true } label: {
                        Text(Jahreszahl.text(jahr)).font(.saira(.largeTitle, fett: true)).monospacedDigit().contentTransition(.numericText(value: Double(jahr))).frame(maxWidth: .infinity)
                    }
                    .accessibilityHint("Jahr eintippen")
                    Button { jahr = min(2026, jahr + 1) } label: { Image(systemName: "chevron.right").font(.title2).frame(width: 56, height: 72) }.accessibilityLabel("Ein Jahr vor")
                }
                .background(Farbe.flaeche, in: .rect(cornerRadius: 18))
                Slider(value: Binding(get: { Double(max(1000, jahr)) }, set: { jahr = Int($0) }), in: 1000...2026).tint(Farbe.slimely).accessibilityLabel("Jahr").accessibilityValue(Jahreszahl.text(jahr))
                if let archiv {
                    let j = archiv.imJahr(jahr)
                    let autos = j.geschehen.filter { archiv.rubriken[$0.rubrik].bereich == "autos" }
                    let rest = j.geschehen.filter { archiv.rubriken[$0.rubrik].bereich != "autos" }
                    gruppe("Damals", rest, 14)
                    gruppe("Neu auf der Straße", autos, 6)
                    gruppe("Geboren", j.geboren, 6)
                    gruppe("Gestorben", j.gestorben, 6)
                    if j.leer { Text("Zu diesem Jahr steht nichts im Verzeichnis.").foregroundStyle(Farbe.leise) }
                } else { ProgressView().frame(maxWidth: .infinity) }
            }
            .padding(20)
            .animation(.snappy(duration: 0.2), value: jahr)
        }
        .background(Farbe.grund)
        .navigationTitle("Zeitmaschine").navigationBarTitleDisplayMode(.inline)
        .alert("Welches Jahr?", isPresented: $fragt) {
            TextField("Zum Beispiel 1969", text: $getippt).keyboardType(.numbersAndPunctuation)
            Button("Hinspringen") { if let j = Int(getippt), (-3500...2026).contains(j) { jahr = j } }
            Button("Abbrechen", role: .cancel) {}
        } message: { Text("Vor Christus mit Minus, also -44.") }
    }

    @ViewBuilder private func gruppe(_ titel: String, _ s: [Seitenkopf], _ n: Int) -> some View {
        if !s.isEmpty { Block(titel: titel) { LazyVStack(spacing: 0) { ForEach(s.prefix(n)) { SeitenZeile(kopf: $0) } } } }
    }
}
