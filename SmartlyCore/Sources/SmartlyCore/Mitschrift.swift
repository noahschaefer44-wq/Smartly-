import Foundation

/// Setzt das Gehörte aus mehreren Erkennungsabschnitten zusammen (aus Timely übernommen).
/// iOS fängt nach einer Sprechpause manchmal wieder bei null an, der alte Text darf dabei nicht verloren gehen.
public struct Mitschrift: Sendable {
    private var frueher: [String] = []
    private var abschnitte: [String] = []
    private var jetzt = ""
    private var abschnittZuEnde = false

    public init() {}

    public var text: String { (frueher + abschnitte + [jetzt]).filter { !$0.isEmpty }.joined(separator: " ") }

    public mutating func nimm(_ neu: String, abschnittZuEnde ende: Bool) {
        let neu = neu.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !neu.isEmpty else { return }
        let bisher = Self.woerter((abschnitte + [jetzt]).joined(separator: " ")), w = Self.woerter(neu)
        if !abschnitte.isEmpty, w.count >= bisher.count, Self.deckung(bisher, in: w) >= 0.75 {
            // Doch wieder der Gesamttext
            abschnitte = []
        } else {
            let alt = Self.woerter(jetzt)
            let vonVorn = abschnittZuEnde ? w.count < alt.count || Self.deckung(alt, in: w) < 0.6 : alt.count >= 4 && w.count * 2 <= alt.count
            if !alt.isEmpty, vonVorn { abschnitte.append(jetzt) }
        }
        jetzt = neu
        abschnittZuEnde = ende
    }

    /// Ein Erkennungslauf ist zu Ende, der nächste beginnt leer.
    public mutating func laufZuEnde() {
        frueher += abschnitte + [jetzt]
        abschnitte = []; jetzt = ""; abschnittZuEnde = false
    }

    private static func woerter(_ t: String) -> [String] { t.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init) }

    private static func deckung(_ alt: [String], in neu: [String]) -> Double {
        guard !alt.isEmpty else { return 0 }
        var topf = Dictionary(neu.prefix(alt.count + 2).map { ($0, 1) }, uniquingKeysWith: +), n = 0
        for w in alt where topf[w, default: 0] > 0 { topf[w]! -= 1; n += 1 }
        return Double(n) / Double(alt.count)
    }
}
