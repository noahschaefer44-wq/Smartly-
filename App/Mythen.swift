import SmartlyCore
import SwiftUI

/// Mythos oder wahr: nach links heißt Mythos, nach rechts wahr. Die Knöpfe tun dasselbe.
struct MythenAnsicht: View {
    @Environment(\.inhalte) private var inhalte
    @Environment(\.accessibilityReduceMotion) private var ruhig
    @State private var runde: Mythenrunde?
    @State private var zug: CGFloat = 0
    @State private var geloest: (karte: Mythos, richtig: Bool)?

    var body: some View {
        VStack(spacing: 24) {
            if let r = runde {
                ProgressView(value: Double(r.antworten.count), total: Double(r.karten.count)).tint(Farbe.slimely).accessibilityLabel("\(r.antworten.count) von \(r.karten.count)")
                if let g = geloest { aufloesung(g.karte, g.richtig) }
                else if let k = r.aktuelle { frage(k) }
                else { ende(r) }
            }
        }
        .padding(24).frame(maxWidth: .infinity, maxHeight: .infinity).background(Farbe.grund)
        .navigationTitle("Mythos oder wahr").navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(trigger: geloest?.karte.id) { _, n in n == nil ? nil : geloest?.richtig == true ? .success : .error }
        .onAppear { if runde == nil { neu() } }
    }

    private func neu() {
        var z = SystemRandomNumberGenerator()
        runde = Mythenrunde(inhalte.mythen, zufall: &z)
        geloest = nil
        zug = 0
    }

    private func antworte(_ wahr: Bool) {
        guard let k = runde?.aktuelle else { return }
        let r = runde?.antworte(wahr) ?? false
        withAnimation(ruhig ? nil : .snappy) { geloest = (k, r); zug = 0 }
    }

    private func frage(_ k: Mythos) -> some View {
        VStack(spacing: 24) {
            VStack(spacing: 20) {
                Slimely(name: inhalte.bereiche.first { $0.id == k.bereich }?.slimely ?? "s00").frame(height: 130)
                Text(k.aussage).font(.saira(.title, fett: true)).multilineTextAlignment(.center).minimumScaleFactor(0.7)
            }
            .padding(24).frame(maxWidth: .infinity, maxHeight: .infinity).background(Farbe.flaeche, in: .rect(cornerRadius: 28))
            .overlay(alignment: zug > 0 ? .topLeading : .topTrailing) {
                Text(zug > 0 ? "Wahr" : "Mythos").font(.saira(.title2, fett: true)).foregroundStyle(zug > 0 ? Farbe.richtig : Farbe.falsch).padding(24).opacity(min(1, abs(zug) / 80))
            }
            .offset(x: zug).rotationEffect(.degrees(ruhig ? 0 : zug / 22))
            .gesture(DragGesture().onChanged { zug = $0.translation.width }.onEnded { w in
                if abs(w.translation.width) > 100 { antworte(w.translation.width > 0) } else { withAnimation(.snappy) { zug = 0 } }
            })
            HStack(spacing: 12) {
                Button { antworte(false) } label: { Label("Mythos", systemImage: "arrow.left") }.buttonStyle(HauptKnopf())
                Button { antworte(true) } label: { Label("Wahr", systemImage: "arrow.right") }.buttonStyle(HauptKnopf())
            }
        }
    }

    private func aufloesung(_ k: Mythos, _ richtig: Bool) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(richtig ? "Richtig" : "Leider nicht").font(.saira(.title2, fett: true)).foregroundStyle(richtig ? Farbe.richtig : Farbe.falsch)
            Text(k.aussage).font(.saira(.title3, fett: true))
            Text(k.wahr ? "Das stimmt." : "Das ist ein Mythos.").foregroundStyle(Farbe.leise)
            ScrollView { Text(k.erklaerung).font(.saira(.title3)).lineSpacing(3).frame(maxWidth: .infinity, alignment: .leading) }
            Button("Weiter") { withAnimation(ruhig ? nil : .snappy) { geloest = nil } }.buttonStyle(HauptKnopf())
        }
    }

    private func ende(_ r: Mythenrunde) -> some View {
        VStack(spacing: 16) {
            Slimely(name: "s01").frame(height: 180)
            Text("\(r.richtig) von \(r.karten.count) richtig").font(.saira(.title, fett: true))
            Text("Raten bringt im Schnitt \(r.karten.count / 2).").foregroundStyle(Farbe.leise)
            Button("Neue Runde") { neu() }.buttonStyle(HauptKnopf())
        }
        .frame(maxHeight: .infinity)
    }
}
