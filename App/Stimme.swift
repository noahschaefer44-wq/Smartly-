import AVFoundation
import MediaPlayer
import OnnxRuntimeBindings
import SmartlyCore
import OSLog
import SwiftUI

/// Neuronale Stimme, die ganz auf dem iPhone rechnet: Supertonic 3 von Supertone.
/// Der Motor stammt aus Timely. Stimme M3 ist Slimely, sie wird nur etwas höher abgelesen.
/// Alles an den Modellen läuft auf `reihe`.
final class StimmMotor: @unchecked Sendable {
    static let gemeinsam = StimmMotor()
    static let rate = 44_100.0
    static let slimely = "M3"
    /// Bis hierhin spricht das Modell selbst schneller. Den Rest macht der fertige Ton, sonst verschluckt es Silben.
    static let eigenesTempo = 1.15
    static let stimmen: [(id: String, name: String)] = [(slimely, "Slimely"), ("M1", "Mann, klar"), ("M2", "Mann, ruhig"), ("F3", "Frau, klar"), ("F1", "Frau, hell"), ("F5", "Frau, warm")]
    /// Die Stimme kommt nach dem ersten Start per WLAN. Bis alle Teile da sind, spricht iOS.
    static var ordner: URL? {
        let teile = ["onnx/unicode_indexer.json", "onnx/duration_predictor.onnx", "onnx/text_encoder.onnx", "onnx/vocoder.onnx", "onnx/vector_estimator.onnx"] + stimmen.map { "voice_styles/\($0.id).json" }
        guard teile.allSatisfy({ Nachladen.ort("Stimme/" + $0) != nil }) else { return nil }
        return Nachladen.ort("Stimme/" + teile[4])?.deletingLastPathComponent().deletingLastPathComponent()
    }

    enum Fehler: Error { case fehlt, modell, abgebrochen }

    private let reihe = DispatchQueue(label: "smartly.stimme", qos: .userInitiated)
    private var teile: Teile?
    private var benutzt = Date()

    private init() {
        _ = NotificationCenter.default.addObserver(forName: UIApplication.didReceiveMemoryWarningNotification, object: nil, queue: nil) { [weak self] _ in self?.freigeben() }
    }

    func freigeben() { reihe.async { self.teile = nil } }

    func sprich(_ text: String, stimme: String, tempo: Double, weiter: @escaping @Sendable () -> Bool) async throws -> AVAudioPCMBuffer {
        try await withCheckedThrowingContinuation { k in
            reihe.async { k.resume(with: Result { try self.rechne(text, stimme: stimme, tempo: tempo, weiter: weiter) }) }
        }
    }

    private func rechne(_ text: String, stimme: String, tempo: Double, weiter: () -> Bool) throws -> AVAudioPCMBuffer {
        guard weiter() else { throw Fehler.abgebrochen }
        if teile?.stimme != stimme {
            guard let o = Self.ordner else { throw Fehler.fehlt }
            teile = try Teile(ordner: o, stimme: stimme)
        }
        guard let teile else { throw Fehler.fehlt }
        let hoehe = stimme == Self.slimely ? Stimmwahl.gespeicherteHoehe.faktor : 1
        // Bei Hitze weniger Rechenschritte. Man hört es kaum, das iPhone merkt es deutlich.
        let heiss = ProcessInfo.processInfo.thermalState.rawValue >= ProcessInfo.ThermalState.serious.rawValue
        let werte = try autoreleasepool { try teile.sprich(text, schritte: heiss ? 5 : 8, tempo: Float(tempo / hoehe), weiter: weiter) }
        benutzt = Date()
        reihe.asyncAfter(deadline: .now() + 120) { [weak self] in
            if let self, Date().timeIntervalSince(self.benutzt) > 118 { self.teile = nil }
        }
        let pause = Int(Self.rate * (text.last == "," ? 0.05 : 0.16) / tempo)
        return try Self.puffer(werte.map { tanh($0 * 1.6) * 0.9 }, pause: pause, hoehe: hoehe)
    }

    static func puffer(_ roh: [Float], pause: Int = 0, hoehe: Double = 1) throws -> AVAudioPCMBuffer {
        let werte = Schleimstimme.hebe(roh, hoehe)
        guard !werte.isEmpty, let f = AVAudioFormat(standardFormatWithSampleRate: Self.rate, channels: 1),
              let b = AVAudioPCMBuffer(pcmFormat: f, frameCapacity: AVAudioFrameCount(werte.count + pause)), let aus = b.floatChannelData?[0] else { throw Fehler.modell }
        b.frameLength = AVAudioFrameCount(werte.count + pause)
        for i in werte.indices { aus[i] = werte[i] }
        for i in werte.count..<werte.count + pause { aus[i] = 0 }
        return b
    }

    private final class Teile {
        let stimme: String
        private let umgebung: ORTEnv
        private let dauer, leser, schaetzer, ton: ORTSession
        private let zeichen: [Int64]
        private let stilText, stilDauer: ORTValue
        private let block = 512 * 6, kanaele = 24 * 6

        private struct Stil: Decodable {
            struct Teil: Decodable { let data: [[[Float]]]; let dims: [Int] }
            let style_ttl: Teil, style_dp: Teil
        }

        init(ordner: URL, stimme: String) throws {
            self.stimme = stimme
            let u = try ORTEnv(loggingLevel: .error)
            umgebung = u
            let o = try ORTSessionOptions()
            try o.setIntraOpNumThreads(2)
            func lade(_ n: String) throws -> ORTSession { try ORTSession(env: u, modelPath: ordner.appending(path: "onnx/\(n).onnx").path, sessionOptions: o) }
            dauer = try lade("duration_predictor")
            leser = try lade("text_encoder")
            schaetzer = try lade("vector_estimator")
            ton = try lade("vocoder")
            zeichen = try JSONDecoder().decode([Int64].self, from: Data(contentsOf: ordner.appending(path: "onnx/unicode_indexer.json")))
            let s = try JSONDecoder().decode(Stil.self, from: Data(contentsOf: ordner.appending(path: "voice_styles/\(stimme).json")))
            stilText = try Self.werte(s.style_ttl.data.flatMap { $0.flatMap { $0 } }, [1, s.style_ttl.dims[1], s.style_ttl.dims[2]])
            stilDauer = try Self.werte(s.style_dp.data.flatMap { $0.flatMap { $0 } }, [1, s.style_dp.dims[1], s.style_dp.dims[2]])
        }

        func sprich(_ text: String, schritte: Int, tempo: Float, weiter: () -> Bool) throws -> [Float] {
            // Das Modell kennt Buchstaben und Akzente nur getrennt.
            let t = "<de>\(text)</de>".decomposedStringWithCompatibilityMapping
            let nummern = t.unicodeScalars.map { $0.value < zeichen.count ? zeichen[Int($0.value)] : -1 }
            let ids = try ORTValue(tensorData: Self.daten(nummern), elementType: .int64, shape: [1, NSNumber(value: nummern.count)])
            let maske = try Self.werte([Float](repeating: 1, count: nummern.count), [1, 1, nummern.count])
            let laenge = try Self.zahlen(lauf(dauer, ["text_ids": ids, "style_dp": stilDauer, "text_mask": maske], "duration"))
            guard let l = laenge.first, l.isFinite, l > 0 else { throw Fehler.modell }
            let anzahl = Int(min(l / tempo, 40) * Float(StimmMotor.rate))
            guard anzahl > 0 else { throw Fehler.modell }
            let gelesen = try lauf(leser, ["text_ids": ids, "style_ttl": stilText, "text_mask": maske], "text_emb")
            let breite = (anzahl + block - 1) / block
            var form = (0..<kanaele * breite).map { _ in sqrt(-2 * log(Float.random(in: 0.0001...1))) * cos(2 * .pi * Float.random(in: 0...1)) }
            let formMaske = try Self.werte([Float](repeating: 1, count: breite), [1, 1, breite])
            let alle = try Self.werte([Float(schritte)], [1])
            for s in 0..<schritte {
                guard weiter() else { throw Fehler.abgebrochen }
                form = try Self.zahlen(lauf(schaetzer, [
                    "noisy_latent": Self.werte(form, [1, kanaele, breite]), "text_emb": gelesen, "style_ttl": stilText, "latent_mask": formMaske,
                    "text_mask": maske, "current_step": Self.werte([Float(s)], [1]), "total_step": alle,
                ], "denoised_latent"))
                guard form.count == kanaele * breite else { throw Fehler.modell }
            }
            return try Array(Self.zahlen(lauf(ton, ["latent": Self.werte(form, [1, kanaele, breite])], "wav_tts")).prefix(anzahl))
        }

        private func lauf(_ s: ORTSession, _ ein: [String: ORTValue], _ aus: String) throws -> ORTValue {
            guard let v = try s.run(withInputs: ein, outputNames: [aus], runOptions: nil)[aus] else { throw Fehler.modell }
            return v
        }
        private static func daten<T>(_ w: [T]) -> NSMutableData { w.withUnsafeBytes { NSMutableData(bytes: $0.baseAddress, length: $0.count) } }
        private static func werte(_ w: [Float], _ form: [Int]) throws -> ORTValue { try ORTValue(tensorData: daten(w), elementType: .float, shape: form.map { NSNumber(value: $0) }) }
        private static func zahlen(_ v: ORTValue) throws -> [Float] { (try v.tensorData() as Data).withUnsafeBytes { Array($0.bindMemory(to: Float.self)) } }
    }
}

/// Hörmodus. Rechnet immer zwei Sätze voraus und läuft im Hintergrund weiter.
@MainActor @Observable
final class Hoerer: NSObject, AVSpeechSynthesizerDelegate {
    static let gemeinsam = Hoerer()

    private(set) var titel: String?
    /// Aus, wenn eine Seite selbst zeigt, dass gesprochen wird. Dann spricht auch Slimely und nicht die Lesestimme.
    private(set) var zeigtLeiste = true
    private(set) var stuecke: [String] = []
    private(set) var stelle = 0
    private(set) var laeuft = false
    private(set) var laedt = false
    var tempo = UserDefaults.standard.object(forKey: "hoerTempo") as? Double ?? 1.2 { didSet {
            UserDefaults.standard.set(tempo, forKey: "hoerTempo")
            // Der fertige Ton wird sofort schneller, ohne den Satz neu zu beginnen.
            if eigeneStimme { dehner.rate = Float(tempo / StimmMotor.eigenesTempo) } else if titel != nil, laeuft { ab(stelle) }
        }
    }
    var stimme = UserDefaults.standard.string(forKey: "hoerStimme") ?? "M1" { didSet { UserDefaults.standard.set(stimme, forKey: "hoerStimme"); if titel != nil, laeuft { ab(stelle) } } }

    @ObservationIgnored private var motor: AVAudioEngine?
    @ObservationIgnored private var spieler = AVAudioPlayerNode()
    @ObservationIgnored private let dehner = AVAudioUnitTimePitch()
    private static let protokoll = Logger(subsystem: "app.smartly.lernen", category: "Stimme")
    @ObservationIgnored private var arbeit: Task<Void, Never>?
    @ObservationIgnored private var lauf = 0
    @ObservationIgnored private var offen = 0
    @ObservationIgnored private let ios = AVSpeechSynthesizer()

    var eigeneStimme: Bool { StimmMotor.ordner != nil }

    override private init() {
        super.init()
        ios.delegate = self
        let z = MPRemoteCommandCenter.shared()
        z.playCommand.addTarget { _ in MainActor.assumeIsolated { Hoerer.gemeinsam.weiter() }; return .success }
        z.pauseCommand.addTarget { _ in MainActor.assumeIsolated { Hoerer.gemeinsam.pause() }; return .success }
        z.nextTrackCommand.addTarget { _ in MainActor.assumeIsolated { Hoerer.gemeinsam.springe(1) }; return .success }
        z.previousTrackCommand.addTarget { _ in MainActor.assumeIsolated { Hoerer.gemeinsam.springe(-1) }; return .success }
    }

    func spiele(_ titel: String, _ absaetze: [String], aussprache: [String: String], leiste: Bool = true) {
        stopp()
        zeigtLeiste = leiste
        let s = absaetze.flatMap { Artikelsaetze.teile($0) }.flatMap { Vorlesetext.stuecke($0, limit: 220, aussprache: aussprache) }
        guard !s.isEmpty else { return }
        self.titel = titel
        stuecke = s
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try? AVAudioSession.sharedInstance().setActive(true)
        ab(0)
    }

    func umschalten() { laeuft ? pause() : weiter() }

    func pause() {
        guard laeuft else { return }
        laeuft = false
        spieler.pause()
        ios.pauseSpeaking(at: .word)
        melde()
    }

    func weiter() {
        guard titel != nil, !laeuft else { return }
        if motor?.isRunning == true { laeuft = true; spieler.play(); melde() }
        else if ios.isPaused { laeuft = true; ios.continueSpeaking(); melde() }
        else { ab(stelle) }
    }

    func springe(_ n: Int) { ab(min(max(0, stelle + n), max(0, stuecke.count - 1))) }

    func stopp() {
        if titel != nil { Self.protokoll.notice("Vorlesen beendet bei Satz \(self.stelle + 1)") }
        lauf += 1
        arbeit?.cancel()
        spieler.stop()
        motor?.stop()
        motor = nil
        ios.stopSpeaking(at: .immediate)
        titel = nil
        stuecke = []
        stelle = 0
        laeuft = false
        laedt = false
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    private func ab(_ n: Int) {
        lauf += 1
        let l = lauf
        arbeit?.cancel()
        spieler.stop()
        ios.stopSpeaking(at: .immediate)
        stelle = n
        offen = 0
        laeuft = true
        melde()
        guard eigeneStimme, starte() else { sprichMitIOS(l); return }
        dehner.rate = Float(tempo / StimmMotor.eigenesTempo)
        laedt = true
        arbeit = Task { [weak self] in
            var i = n
            while let self, l == self.lauf, i < self.stuecke.count {
                if self.offen >= 3 { try? await Task.sleep(for: .milliseconds(120)); continue }
                let wache = Laufwache()
                do {
                    let b = try await withTaskCancellationHandler {
                        try await StimmMotor.gemeinsam.sprich(self.stuecke[i], stimme: self.stimme, tempo: 1.05 * StimmMotor.eigenesTempo) { wache.lebt }
                    } onCancel: { wache.stopp() }
                    guard l == self.lauf else { return }
                    if self.laedt { Self.protokoll.notice("Erster Satz fertig: \(Double(b.frameLength) / StimmMotor.rate, format: .fixed(precision: 1)) s Ton") }
                    self.laedt = false
                    self.offen += 1
                    let nr = i
                    self.spieler.scheduleBuffer(b, completionCallbackType: .dataPlayedBack) { _ in
                        Task { @MainActor in Hoerer.gemeinsam.gespielt(nr, l) }
                    }
                    if self.laeuft, !self.spieler.isPlaying { self.spieler.play() }
                    i += 1
                } catch {
                    guard l == self.lauf, !Task.isCancelled else { return }
                    self.laedt = false
                    Self.protokoll.error("Eigene Stimme geht nicht: \(error)")
                    self.sprichMitIOS(l)
                    return
                }
            }
        }
    }

    private func gespielt(_ n: Int, _ l: Int) {
        guard l == lauf else { return }
        Self.protokoll.notice("Satz \(n + 1) von \(self.stuecke.count) gesprochen")
        offen -= 1
        if n + 1 < stuecke.count { stelle = n + 1; melde() } else { stopp() }
    }

    private func starte() -> Bool {
        if motor?.isRunning == true { return true }
        guard let f = AVAudioFormat(standardFormatWithSampleRate: StimmMotor.rate, channels: 1) else { return false }
        let m = AVAudioEngine()
        let ausgang = m.outputNode.outputFormat(forBus: 0)
        guard ausgang.sampleRate > 0, ausgang.channelCount > 0 else { return false }
        spieler = AVAudioPlayerNode()
        m.attach(spieler)
        m.attach(dehner)
        m.connect(spieler, to: dehner, format: f)
        m.connect(dehner, to: m.mainMixerNode, format: f)
        m.prepare()
        guard (try? m.start()) != nil else { return false }
        motor = m
        return true
    }

    /// Notlösung, wenn die eigene Stimme fehlt oder nicht lädt
    private func sprichMitIOS(_ l: Int) {
        guard l == lauf, stuecke.indices.contains(stelle) else { return }
        let a = AVSpeechUtterance(string: stuecke[stelle])
        a.voice = AVSpeechSynthesisVoice(language: "de-DE")
        a.rate = min(0.62, AVSpeechUtteranceDefaultSpeechRate * Float(0.9 + (tempo - 1) * 0.5))
        ios.speak(a)
    }

    nonisolated func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish u: AVSpeechUtterance) {
        Task { @MainActor in
            guard self.titel != nil else { return }
            if self.stelle + 1 < self.stuecke.count { self.stelle += 1; self.melde(); self.sprichMitIOS(self.lauf) } else { self.stopp() }
        }
    }

    private func melde() {
        guard let titel else { return }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [MPMediaItemPropertyTitle: titel, MPMediaItemPropertyArtist: "Smartly", MPNowPlayingInfoPropertyPlaybackRate: laeuft ? 1.0 : 0.0]
    }
}

final class Laufwache: @unchecked Sendable {
    private let schloss = NSLock()
    private var an = true
    var lebt: Bool { schloss.withLock { an } }
    func stopp() { schloss.withLock { an = false } }
}

struct HoerKnopf: View {
    let titel: String
    let text: () -> [String]
    @Environment(Hoerer.self) private var hoerer
    @Environment(\.inhalte) private var inhalte

    var body: some View {
        let an = hoerer.titel == titel
        Button(an ? "Vorlesen beenden" : "Vorlesen", systemImage: an ? "stop.fill" : "headphones") {
            an ? hoerer.stopp() : hoerer.spiele(titel, text(), aussprache: inhalte.aussprache)
        }
        .task { if UserDefaults.standard.bool(forKey: "hoeren"), !an { hoerer.spiele(titel, text(), aussprache: inhalte.aussprache) } }
    }
}

/// Kleiner Spieler über der Tableiste, solange etwas vorgelesen wird
struct HoerLeiste: View {
    @Environment(Hoerer.self) private var hoerer
    @State private var offen = false

    var body: some View {
        if let t = hoerer.titel, hoerer.zeigtLeiste {
            HStack(spacing: 4) {
                Button { offen = true } label: {
                    HStack(spacing: 10) {
                        Slimely(name: "reden").frame(width: 38, height: 38)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(t).font(.saira(.subheadline, fett: true)).lineLimit(1)
                            Text(hoerer.laedt ? "Stimme lädt" : "Satz \(hoerer.stelle + 1) von \(hoerer.stuecke.count)").font(.saira(.footnote)).foregroundStyle(Farbe.leise).monospacedDigit()
                        }
                        Spacer(minLength: 0)
                    }
                    .contentShape(.rect)
                }
                Button { hoerer.umschalten() } label: { Image(systemName: hoerer.laeuft ? "pause.fill" : "play.fill").frame(width: 44, height: 44) }
                    .accessibilityLabel(hoerer.laeuft ? "Pause" : "Weiter")
                Button { hoerer.stopp() } label: { Image(systemName: "xmark").frame(width: 44, height: 44) }.accessibilityLabel("Beenden")
            }
            .foregroundStyle(Farbe.text)
            .padding(.leading, 12).padding(.trailing, 6).frame(height: 58)
            .background(Farbe.grund, in: .rect(cornerRadius: 18))
            .overlay { RoundedRectangle(cornerRadius: 18).stroke(Farbe.linie, lineWidth: 1) }
            .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
            .padding(.horizontal, 12)
            .sheet(isPresented: $offen) { HoerBlatt().presentationDetents([.medium, .large]).presentationDragIndicator(.visible) }
        }
    }
}

struct HoerBlatt: View {
    @Environment(Hoerer.self) private var hoerer
    @Environment(\.dismiss) private var zu

    var body: some View {
        @Bindable var h = hoerer
        VStack(spacing: 20) {
            Text(hoerer.titel ?? "").font(.saira(.title3, fett: true)).multilineTextAlignment(.center)
            ScrollView {
                Text(hoerer.stuecke.indices.contains(hoerer.stelle) ? hoerer.stuecke[hoerer.stelle] : "").font(.saira(.title2)).multilineTextAlignment(.center).frame(maxWidth: .infinity)
            }
            ProgressView(value: Double(hoerer.stelle), total: Double(max(1, hoerer.stuecke.count))).tint(Farbe.slimely).accessibilityHidden(true)
            HStack(spacing: 32) {
                Button { hoerer.springe(-1) } label: { Image(systemName: "backward.fill").font(.title2).frame(width: 56, height: 56) }.accessibilityLabel("Satz zurück")
                Button { hoerer.umschalten() } label: {
                    Image(systemName: hoerer.laeuft ? "pause.fill" : "play.fill").font(.title).foregroundStyle(.white).frame(width: 72, height: 72).background(Farbe.text, in: .circle)
                }
                .accessibilityLabel(hoerer.laeuft ? "Pause" : "Weiter")
                Button { hoerer.springe(1) } label: { Image(systemName: "forward.fill").font(.title2).frame(width: 56, height: 56) }.accessibilityLabel("Satz vor")
            }
            TempoRegler(tempo: $h.tempo)
            if hoerer.eigeneStimme {
                Picker("Stimme", selection: $h.stimme) { ForEach(StimmMotor.stimmen, id: \.id) { Text($0.name).tag($0.id) } }
            }
        }
        .foregroundStyle(Farbe.text)
        .padding(24)
        .onChange(of: hoerer.titel) { _, t in if t == nil { zu() } }
    }
}
