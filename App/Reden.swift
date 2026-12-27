import AVFoundation
import OSLog
import SmartlyCore
import Speech
import SwiftUI

/// Wie Slimely klingt. Gilt in Debatten, in der Ecke und beim Vorlesen mit seiner Stimme.
@MainActor @Observable
final class Stimmwahl {
    static let gemeinsam = Stimmwahl()
    var tempo = Schleimstimme.rund(UserDefaults.standard.object(forKey: "slimelyTempo") as? Double ?? 1.2) { didSet { UserDefaults.standard.set(tempo, forKey: "slimelyTempo") } }
    var hoehe = Stimmwahl.gespeicherteHoehe { didSet { UserDefaults.standard.set(hoehe.rawValue, forKey: "slimelyHoehe") } }
    /// Zwei Blasen vor dem ersten und nach dem letzten Satz, nie dazwischen
    var blubbern = UserDefaults.standard.object(forKey: "slimelyBlubbern") as? Bool ?? true { didSet { UserDefaults.standard.set(blubbern, forKey: "slimelyBlubbern") } }
    /// Beim Reden antwortet er immer laut. Das hier gilt fürs Tippen.
    var vorlesen = UserDefaults.standard.object(forKey: "slimelyVorlesen") as? Bool ?? false { didSet { UserDefaults.standard.set(vorlesen, forKey: "slimelyVorlesen") } }

    nonisolated static var gespeicherteHoehe: Schleimstimme.Hoehe { UserDefaults.standard.string(forKey: "slimelyHoehe").flatMap(Schleimstimme.Hoehe.init) ?? .mittel }
}

/// Ein Gespräch mit Slimely: zuhören, überlegen, sprechen, wieder zuhören. Alles auf dem iPhone.
@MainActor @Observable
final class Rede {
    enum Lage { case aus, hoert, denkt, spricht }

    private(set) var lage = Lage.aus
    /// Läuft das Gespräch von allein weiter?
    private(set) var frei = false
    private(set) var gehoert = ""
    private(set) var pegel: Float = 0
    private(set) var hinweis: String?
    /// Was mit einem fertig gesprochenen Satz passiert
    @ObservationIgnored var gesagt: (String) -> Void = { _ in }

    @ObservationIgnored private var lauf = 0
    @ObservationIgnored private var arbeit: Task<Void, Never>?
    @ObservationIgnored private let mikrofon = Mikrofon()
    @ObservationIgnored private var erkennung: SFSpeechRecognitionTask?
    @ObservationIgnored private var erkenner: SFSpeechRecognizer?
    @ObservationIgnored private var mitschrift = Mitschrift()
    @ObservationIgnored private var abschnitt = 0
    @ObservationIgnored private var leereLaeufe = 0
    @ObservationIgnored private var zuletztNeu = Date()
    @ObservationIgnored private var motor: AVAudioEngine?
    @ObservationIgnored private var dehner: AVAudioUnitTimePitch?
    @ObservationIgnored private lazy var ios = AVSpeechSynthesizer()
    private static let protokoll = Logger(subsystem: "app.smartly.lernen", category: "Rede")

    init() {
        #if targetEnvironment(simulator)
        // Nur für Bildschirmfotos, der Simulator hat kein Mikrofon.
        if let t = UserDefaults.standard.string(forKey: "redebild") { frei = true; lage = .hoert; gehoert = t; pegel = 0.5 }
        #endif
    }

    // MARK: Steuerung

    func beginne() {
        hinweis = nil
        frei = true
        hoere()
    }

    func beende() {
        lauf += 1
        arbeit?.cancel()
        stilleSprache()
        stilleMikrofon()
        frei = false
        lage = .aus
        gehoert = ""
        Tonsitzung.aus()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    /// Antippen: Beim Sprechen fällst du ihm ins Wort, beim Zuhören bist du sofort fertig.
    func tippe() {
        switch lage {
        case .spricht: stilleSprache(); frei ? hoere() : beende()
        case .hoert: fertigGehoert()
        case .denkt, .aus: break
        }
    }

    func ueberlegt() { lauf += 1; arbeit?.cancel(); stilleSprache(); stilleMikrofon(); lage = .denkt }

    /// Spricht eine Antwort und hört danach wieder zu, wenn das Gespräch läuft.
    func antworte(_ text: String, aussprache: [String: String], letzte: Bool = false) {
        guard frei || Stimmwahl.gemeinsam.vorlesen else { lage = .aus; return }
        lauf += 1
        let l = lauf
        arbeit?.cancel()
        stilleSprache()
        stilleMikrofon()
        Hoerer.gemeinsam.stopp()
        lage = .spricht
        arbeit = Task { [weak self] in
            await self?.sprich(text, aussprache: aussprache, l)
            guard let self, l == self.lauf else { return }
            self.stilleSprache()
            if self.frei, !letzte { self.hoere() } else { self.beende() }
        }
    }

    // MARK: Sprechen

    private func sprich(_ text: String, aussprache: [String: String], _ l: Int) async {
        let stuecke = Artikelsaetze.teile(text).flatMap { Vorlesetext.stuecke($0, limit: 180, aussprache: aussprache) }
        guard !stuecke.isEmpty else { return }
        await Tonsitzung.stelle(frei ? .gespraech : .vorlesen)
        guard l == lauf else { return }
        guard StimmMotor.ordner != nil, let (spieler, d) = starte() else { await sprichMitIOS(stuecke, l); return }
        let wahl = Stimmwahl.gemeinsam, zaehler = Zaehler(), wache = Laufwache()
        func plane(_ b: AVAudioPCMBuffer) {
            zaehler.mehr()
            spieler.scheduleBuffer(b, completionCallbackType: .dataPlayedBack) { @Sendable _ in zaehler.weniger() }
            if !spieler.isPlaying { spieler.play() }
        }
        if wahl.blubbern, let b = try? StimmMotor.puffer(Schleimstimme.blasen(rate: StimmMotor.rate, anfang: true)) { plane(b) }
        await withTaskCancellationHandler {
            for (n, s) in stuecke.enumerated() {
                while zaehler.offen >= 3, l == lauf, !Task.isCancelled, motor?.isRunning == true { try? await Task.sleep(for: .milliseconds(80)) }
                guard l == lauf, !Task.isCancelled else { return }
                do {
                    let b = try await StimmMotor.gemeinsam.sprich(s, stimme: StimmMotor.slimely, tempo: 1.05 * StimmMotor.eigenesTempo) { wache.lebt }
                    guard l == lauf else { return }
                    plane(b)
                } catch {
                    guard l == lauf, !Task.isCancelled else { return }
                    Self.protokoll.error("Slimelys Stimme geht nicht: \(error)")
                    await sprichMitIOS(Array(stuecke[n...]), l)
                    return
                }
            }
            if wahl.blubbern, let b = try? StimmMotor.puffer([Float](repeating: 0, count: 2_000) + Schleimstimme.blasen(rate: StimmMotor.rate, anfang: false)) { plane(b) }
            // Der Regler wirkt sofort, auch mitten im Satz.
            while zaehler.offen > 0, l == lauf, !Task.isCancelled, motor?.isRunning == true {
                d.rate = Float(wahl.tempo / StimmMotor.eigenesTempo)
                try? await Task.sleep(for: .milliseconds(60))
            }
        } onCancel: { wache.stopp() }
    }

    private func starte() -> (AVAudioPlayerNode, AVAudioUnitTimePitch)? {
        guard let f = AVAudioFormat(standardFormatWithSampleRate: StimmMotor.rate, channels: 1) else { return nil }
        let m = AVAudioEngine(), s = AVAudioPlayerNode(), d = AVAudioUnitTimePitch()
        let aus = m.outputNode.outputFormat(forBus: 0)
        guard aus.sampleRate > 0, aus.channelCount > 0 else { return nil }
        d.rate = Float(Stimmwahl.gemeinsam.tempo / StimmMotor.eigenesTempo)
        m.attach(s)
        m.attach(d)
        m.connect(s, to: d, format: f)
        m.connect(d, to: m.mainMixerNode, format: f)
        m.prepare()
        guard (try? m.start()) != nil else { return nil }
        motor = m
        dehner = d
        return (s, d)
    }

    func tempoGeaendert() { dehner?.rate = Float(Stimmwahl.gemeinsam.tempo / StimmMotor.eigenesTempo) }

    private func sprichMitIOS(_ stuecke: [String], _ l: Int) async {
        for s in stuecke {
            guard l == lauf, !Task.isCancelled else { return }
            let a = AVSpeechUtterance(string: s)
            a.voice = AVSpeechSynthesisVoice(language: "de-DE")
            a.rate = min(0.62, AVSpeechUtteranceDefaultSpeechRate * Float(0.9 + (Stimmwahl.gemeinsam.tempo - 1) * 0.5))
            ios.speak(a)
        }
        try? await Task.sleep(for: .milliseconds(200))
        while ios.isSpeaking, l == lauf, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(80)) }
    }

    private func stilleSprache() {
        motor?.stop()
        motor = nil
        dehner = nil
        ios.stopSpeaking(at: .immediate)
    }

    // MARK: Zuhören

    private func hoere() {
        lauf += 1
        let l = lauf
        arbeit?.cancel()
        stilleSprache()
        stilleMikrofon()
        Hoerer.gemeinsam.stopp()
        gehoert = ""
        mitschrift = Mitschrift()
        leereLaeufe = 0
        lage = .hoert
        UIApplication.shared.isIdleTimerDisabled = true
        arbeit = Task { [weak self] in
            guard let self else { return }
            do {
                guard await Self.darfMikrofon() else { throw Problem("Smartly darf das Mikrofon nicht benutzen. Du kannst es in den iPhone-Einstellungen unter Smartly erlauben.") }
                guard await Self.darfErkennen() else { throw Problem("Die Spracherkennung ist aus. Du kannst sie in den iPhone-Einstellungen unter Smartly erlauben.") }
                let e = try await Self.deutsch()
                guard l == self.lauf else { return }
                self.erkenner = e
                self.neuerAbschnitt(l)
                await Tonsitzung.stelle(.gespraech)
                guard l == self.lauf else { return }
                do { try self.mikrofon.start() } catch {
                    // Direkt nach dem Umschalten vom Sprechen passt das Tonformat manchmal kurz nicht.
                    try await Task.sleep(for: .milliseconds(250))
                    guard l == self.lauf else { return }
                    try self.mikrofon.start()
                }
            } catch {
                guard l == self.lauf, !Task.isCancelled else { return }
                self.beende()
                self.hinweis = (error as? Problem)?.text ?? "Das Mikrofon ist gerade nicht verfügbar. Vielleicht benutzt es eine andere App."
                return
            }
            await self.warteAufStille(l)
        }
    }

    private func warteAufStille(_ l: Int) async {
        let start = Date()
        var laut = Date(), grund: Float = 0.2
        zuletztNeu = start
        while l == lauf, lage == .hoert, !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(50))
            guard l == lauf else { return }
            let p = mikrofon.pegel, jetzt = Date()
            pegel += (p - pegel) * (p > pegel ? 0.5 : 0.2)
            grund += (p - grund) * (p < grund ? 0.2 : 0.006)
            if p > grund + 0.14 { laut = jetzt }
            if gehoert.isEmpty {
                guard jetzt.timeIntervalSince(start) > 12 else { continue }
                beende()
                hinweis = "Ich habe nichts gehört. Tipp aufs Mikrofon, wenn du weiterreden willst."
                return
            }
            let geduld = Gespraechspause.geduld(gehoert), still = jetzt.timeIntervalSince(zuletztNeu)
            if still > geduld, jetzt.timeIntervalSince(laut) > geduld || still > geduld + 1.6 { fertigGehoert(); return }
        }
    }

    private func fertigGehoert() {
        let t = gehoert.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        lauf += 1
        arbeit?.cancel()
        stilleMikrofon()
        lage = .denkt
        gesagt(t)
    }

    private func neuerAbschnitt(_ l: Int) {
        guard let erkenner else { return }
        abschnitt += 1
        let a = abschnitt
        let bitte = SFSpeechAudioBufferRecognitionRequest()
        bitte.requiresOnDeviceRecognition = true
        bitte.shouldReportPartialResults = true
        bitte.addsPunctuation = true
        bitte.taskHint = .dictation
        bitte.contextualStrings = ["Slimely"]
        mikrofon.ziel(bitte)
        erkennung = Self.erkenne(bitte, mit: erkenner) { [weak self] text, segment, zuEnde in
            guard let self, l == self.lauf, a == self.abschnitt, self.lage == .hoert else { return }
            if let text, !text.isEmpty {
                self.mitschrift.nimm(text, abschnittZuEnde: segment)
                self.leereLaeufe = 0
                if self.mitschrift.text != self.gehoert { self.gehoert = self.mitschrift.text; self.zuletztNeu = Date() }
            }
            guard zuEnde else { return }
            // iOS beendet einen Lauf auch von sich aus. Dann nahtlos weiter.
            self.mitschrift.laufZuEnde()
            self.leereLaeufe += 1
            if self.leereLaeufe > 5 { self.beende(); self.hinweis = "Die Spracherkennung ist ausgefallen. Versuch es noch mal."; return }
            Task {
                try? await Task.sleep(for: .milliseconds(self.leereLaeufe > 1 ? 300 : 10))
                if l == self.lauf, self.lage == .hoert { self.neuerAbschnitt(l) }
            }
        }
    }

    private func stilleMikrofon() {
        abschnitt += 1
        mikrofon.stopp()
        erkennung?.cancel()
        erkennung = nil
        pegel = 0
    }

    // iOS ruft die Rückrufe auf fremden Threads auf, deshalb nichts davon auf dem MainActor.
    private nonisolated static func erkenne(_ b: SFSpeechAudioBufferRecognitionRequest, mit e: SFSpeechRecognizer, melde: @escaping @MainActor @Sendable (String?, Bool, Bool) -> Void) -> SFSpeechRecognitionTask {
        e.recognitionTask(with: b) { r, fehler in
            let text = r?.bestTranscription.formattedString, segment = r?.speechRecognitionMetadata != nil, ende = r?.isFinal == true || fehler != nil
            Task { @MainActor in melde(text, segment, ende) }
        }
    }
    private nonisolated static func darfMikrofon() async -> Bool {
        await withCheckedContinuation { k in AVAudioApplication.requestRecordPermission { k.resume(returning: $0) } }
    }
    private nonisolated static func darfErkennen() async -> Bool {
        await withCheckedContinuation { k in SFSpeechRecognizer.requestAuthorization { k.resume(returning: $0 == .authorized) } }
    }
    private static func deutsch() async throws -> SFSpeechRecognizer {
        let fehlt = Problem("Die deutsche Offline-Erkennung fehlt noch. Schalte in den Einstellungen unter Allgemein, Tastatur die Diktierfunktion für Deutsch ein und warte kurz im WLAN.")
        guard let e = SFSpeechRecognizer(locale: Locale(identifier: "de-DE")) else { throw fehlt }
        for _ in 0..<10 where !e.supportsOnDeviceRecognition || !e.isAvailable { try? await Task.sleep(for: .milliseconds(100)) }
        guard e.supportsOnDeviceRecognition else { throw fehlt }
        return e
    }

    private struct Problem: Error { let text: String; init(_ t: String) { text = t } }
}

/// Zählt, wie viele Tonstücke noch nicht zu Ende gespielt sind.
private final class Zaehler: @unchecked Sendable {
    private let schloss = NSLock()
    private var n = 0
    var offen: Int { schloss.withLock { n } }
    func mehr() { schloss.withLock { n += 1 } }
    func weniger() { schloss.withLock { n -= 1 } }
}

/// Umschalten dauert, deshalb auf eigener Reihe.
enum Tonsitzung {
    enum Zweck { case vorlesen, gespraech }
    private static let reihe = DispatchQueue(label: "smartly.ton", qos: .userInitiated)

    static func stelle(_ z: Zweck) async {
        await withCheckedContinuation { (k: CheckedContinuation<Void, Never>) in
            reihe.async {
                let s = AVAudioSession.sharedInstance()
                switch z {
                case .vorlesen: try? s.setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
                // Im Gespräch bleibt die Sitzung gleich, sonst knackt es bei jedem Wechsel.
                case .gespraech where s.category != .playAndRecord: try? s.setCategory(.playAndRecord, mode: .default, options: [.duckOthers, .defaultToSpeaker, .allowBluetoothHFP])
                case .gespraech: break
                }
                try? s.setActive(true)
                k.resume()
            }
        }
    }

    @MainActor static func aus() {
        guard Hoerer.gemeinsam.titel == nil else { return }
        reihe.async { try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }
    }
}

private final class Mikrofon: @unchecked Sendable {
    private let schloss = NSLock()
    private var bitte: SFSpeechAudioBufferRecognitionRequest?
    private var gemessen: Float = 0
    private var motor: AVAudioEngine?

    enum Fehler: Error { case format }
    var pegel: Float { schloss.withLock { gemessen } }

    func ziel(_ neu: SFSpeechAudioBufferRecognitionRequest?) {
        let alt = schloss.withLock { defer { bitte = neu }; return bitte }
        alt?.endAudio()
    }

    func start() throws {
        let m = AVAudioEngine(), ein = m.inputNode, f = ein.outputFormat(forBus: 0)
        // Passen die Formate nicht zusammen, wäre das Anzapfen ein Absturz.
        guard f.sampleRate > 0, f.channelCount > 0, ein.inputFormat(forBus: 0).sampleRate == f.sampleRate else { throw Fehler.format }
        let nimm: @Sendable (AVAudioPCMBuffer, AVAudioTime) -> Void = { [weak self] b, _ in self?.nimm(b) }
        ein.installTap(onBus: 0, bufferSize: 1024, format: f, block: nimm)
        m.prepare()
        do { try m.start() } catch { ein.removeTap(onBus: 0); throw error }
        motor = m
    }

    func stopp() {
        ziel(nil)
        motor?.inputNode.removeTap(onBus: 0)
        motor?.stop()
        motor = nil
        schloss.withLock { gemessen = 0 }
    }

    private func nimm(_ b: AVAudioPCMBuffer) {
        guard let x = b.floatChannelData?[0], b.frameLength > 0 else { return }
        var summe: Float = 0
        for i in 0..<Int(b.frameLength) { let w = x[i * b.stride]; summe += w * w }
        let db = 10 * log10(max(summe / Float(b.frameLength), 1e-10))
        let r = schloss.withLock { gemessen = min(1, max(0, (db + 52) / 40)); return bitte }
        r?.append(b)
    }
}

// MARK: Oberfläche

struct TempoRegler: View {
    @Binding var tempo: Double

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text("Tempo")
                Spacer()
                Text(tempo.formatted(.number.precision(.fractionLength(1)).locale(Locale(identifier: "de_DE"))) + "×").monospacedDigit().foregroundStyle(Farbe.leise)
            }
            .accessibilityHidden(true)
            Slider(value: $tempo, in: Schleimstimme.tempo, step: 0.1) { Text("Sprechtempo") }.tint(Farbe.slimely)
                .accessibilityValue(tempo.formatted(.number.precision(.fractionLength(1))) + "-fach")
        }
    }
}

/// Untere Leiste für Debatte und Ecke: tippen, reden oder Slimelys Stimme einstellen
struct Redeleiste: View {
    let platzhalter: String
    @Binding var eingabe: String
    let gesperrt: Bool
    let rede: Rede
    var fokus: FocusState<Bool>.Binding
    let senden: (String) -> Void
    @State private var regler = UserDefaults.standard.bool(forKey: "reglerbild")
    @Environment(\.accessibilityReduceMotion) private var ruhig
    @Environment(\.scenePhase) private var phase

    private var text: String { eingabe.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(spacing: 12) {
            if let h = rede.hinweis { Text(h).font(.saira(.footnote)).foregroundStyle(Farbe.leise).frame(maxWidth: .infinity, alignment: .leading) }
            if regler { stimme }
            if rede.frei { gespraech } else { tippen }
        }
        .padding(12).background(Farbe.grund)
        .onDisappear { rede.beende() }
        // Im Hintergrund soll das Mikrofon nie weiterlaufen.
        .onChange(of: phase) { _, p in if p == .background { rede.beende() } }
    }

    private var stimme: some View {
        @Bindable var w = Stimmwahl.gemeinsam
        return VStack(spacing: 12) {
            TempoRegler(tempo: $w.tempo).onChange(of: w.tempo) { rede.tempoGeaendert() }
            Picker("Stimmhöhe", selection: $w.hoehe) { ForEach(Schleimstimme.Hoehe.allCases, id: \.self) { Text($0.name).tag($0) } }.pickerStyle(.segmented)
            Toggle("Auch beim Tippen laut antworten", isOn: $w.vorlesen)
            Toggle("Blubbern am Anfang und Ende", isOn: $w.blubbern)
        }
        .font(.saira(.subheadline)).tint(Farbe.slimely)
        .padding(16).background(Farbe.flaeche, in: .rect(cornerRadius: 18))
    }

    private var stimmKnopf: some View {
        Button { withAnimation(ruhig ? nil : .snappy) { regler.toggle() } } label: {
            Image(systemName: regler ? "chevron.down" : "speaker.wave.2").frame(width: 48, height: 48)
        }
        .foregroundStyle(Farbe.text).accessibilityLabel(regler ? "Stimme einklappen" : "Slimelys Stimme einstellen")
    }

    private var tippen: some View {
        HStack(alignment: .bottom, spacing: 4) {
            if rede.lage == .spricht {
                Button { rede.tippe() } label: { Image(systemName: "stop.fill").frame(width: 48, height: 48) }.foregroundStyle(Farbe.text).accessibilityLabel("Slimely stoppen")
            } else { stimmKnopf }
            TextField(platzhalter, text: $eingabe, axis: .vertical).lineLimit(1...5).focused(fokus)
                .padding(12).frame(minHeight: 48).background(Farbe.flaeche, in: .rect(cornerRadius: 24)).padding(.trailing, 4)
            Button {
                if text.isEmpty { fokus.wrappedValue = false; rede.beginne() } else { let t = text; eingabe = ""; senden(t) }
            } label: {
                Image(systemName: text.isEmpty ? "mic.fill" : "arrow.up").contentTransition(.symbolEffect(.replace))
                    .frame(width: 48, height: 48).foregroundStyle(Farbe.grund).background(Farbe.text.opacity(gesperrt ? 0.35 : 1), in: .circle)
            }
            .disabled(gesperrt).accessibilityLabel(text.isEmpty ? "Mit Slimely reden" : "Senden")
        }
    }

    private var gespraech: some View {
        HStack(spacing: 12) {
            Button { rede.tippe() } label: {
                HStack(spacing: 12) {
                    Slimely(name: rede.lage == .spricht ? "reden" : "s00").frame(width: 64, height: 64)
                        .scaleEffect(ruhig || rede.lage != .hoert ? 1 : 1 + CGFloat(rede.pegel) * 0.18, anchor: .bottom)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(rede.lage == .hoert ? "Ich höre zu" : rede.lage == .denkt ? "Ich überlege" : "Ich rede").font(.saira(.body, fett: true))
                        Text(rede.lage == .hoert ? (rede.gehoert.isEmpty ? "Red einfach los" : rede.gehoert) : rede.lage == .spricht ? "Tipp mich an, um mir ins Wort zu fallen" : "")
                            .font(.saira(.subheadline)).foregroundStyle(Farbe.leise).lineLimit(3).truncationMode(.head).multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint(rede.lage == .hoert ? "Doppeltippen, wenn du fertig bist" : "")
            stimmKnopf
            Button { rede.beende() } label: { Image(systemName: "xmark").frame(width: 48, height: 48).background(Farbe.flaeche, in: .circle) }
                .foregroundStyle(Farbe.text).accessibilityLabel("Gespräch beenden")
        }
        .frame(minHeight: 72)
    }
}
