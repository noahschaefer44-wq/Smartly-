import AVFoundation
import SmartlyCore
import SwiftUI

/// Spielt die offiziellen Hörproben aus dem Apple-Katalog (meist 30 Sekunden). Braucht Internet.
@MainActor @Observable
final class Hoerprobe {
    static let gemeinsam = Hoerprobe()

    private(set) var laeuft: Int?
    private(set) var laedt: Int?
    private(set) var fehler: Int?
    private(set) var seiten: [Int: URL] = [:]
    @ObservationIgnored private var spieler: AVPlayer?
    @ObservationIgnored private var ende: Task<Void, Never>?

    private struct Antwort: Decodable {
        struct Titel: Decodable { let previewUrl: URL?; let trackViewUrl: URL? }
        let results: [Titel]
    }

    func umschalten(_ nummer: Int) async {
        if laeuft == nummer { stopp(); return }
        stopp()
        laedt = nummer
        fehler = nil
        do {
            let (daten, _) = try await URLSession.shared.data(from: URL(string: "https://itunes.apple.com/lookup?id=\(nummer)&country=de")!)
            let titel = try JSONDecoder().decode(Antwort.self, from: daten).results.first
            guard laedt == nummer else { return }
            laedt = nil
            seiten[nummer] = titel?.trackViewUrl
            guard let url = titel?.previewUrl else { fehler = nummer; return }
            try? AVAudioSession.sharedInstance().setCategory(.playback)
            let stueck = AVPlayerItem(url: url)
            let s = AVPlayer(playerItem: stueck)
            spieler = s
            s.play()
            laeuft = nummer
            ende = Task { [weak self] in
                for await _ in NotificationCenter.default.notifications(named: AVPlayerItem.didPlayToEndTimeNotification, object: stueck) {
                    self?.stopp()
                    break
                }
            }
        } catch {
            if laedt == nummer { laedt = nil; fehler = nummer }
        }
    }

    func stopp() {
        ende?.cancel()
        spieler?.pause()
        spieler = nil
        laeuft = nil
        laedt = nil
    }
}

struct LiederBlock: View {
    let lieder: [Lied]
    @State private var probe = Hoerprobe.gemeinsam

    var body: some View {
        Block(titel: "Reinhören") {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(lieder) { l in
                    HStack(alignment: .top, spacing: 14) {
                        if let n = l.apple {
                            Button { Task { await probe.umschalten(n) } } label: {
                                Group {
                                    if probe.laedt == n { ProgressView().tint(Farbe.grund) }
                                    else { Image(systemName: probe.laeuft == n ? "stop.fill" : "play.fill") }
                                }
                                .frame(width: 48, height: 48).foregroundStyle(Farbe.grund).background(Farbe.text, in: .circle)
                            }
                            .accessibilityLabel(probe.laeuft == n ? "\(l.titel) anhalten" : "\(l.titel) anhören")
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(l.titel).font(.saira(.body, fett: true))
                            Text(l.von).font(.saira(.footnote)).foregroundStyle(Farbe.leise)
                            Text(l.worum).padding(.top, 4)
                            if let n = l.apple {
                                if probe.fehler == n {
                                    Text("Die Hörprobe lädt gerade nicht. Bist du online?").font(.saira(.footnote)).foregroundStyle(Farbe.falsch)
                                }
                                Link(destination: probe.seiten[n] ?? URL(string: "https://music.apple.com/de/song/\(n)")!) {
                                    Text("Ganzes Lied und Text in Apple Music").font(.saira(.footnote)).underline().foregroundStyle(Farbe.leise)
                                        .frame(minHeight: 44)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 12)
                    Divider()
                }
            }
        }
        .onDisappear { probe.stopp() }
    }
}
