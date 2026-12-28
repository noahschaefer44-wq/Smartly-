import Foundation

/// Die Spiele schreiben mit, was passiert, und kennen nur Namen. Der Mensch heißt dort „Du“,
/// hier wird aus „Du kauft“ ein richtiger Satz.
public enum Anrede {
    static let tun = [
        "kauft": "kaufst", "bietet": "bietest", "steigt": "steigst", "baut": "baust", "reißt": "reißt", "beleiht": "beleihst", "löst": "löst", "zahlt": "zahlst", "ist": "bist",
        "kommt": "kommst", "würfelt": "würfelst", "bleibt": "bleibst", "muss": "musst", "zieht:": "ziehst:", "sitzt": "sitzt", "ersteigert": "ersteigerst", "lehnt": "lehnst",
        "gründet": "gründest", "wirft": "wirfst", "schickt": "schickst", "spielt": "spielst", "hat": "hast", "tauscht": "tauschst", "nimmt": "nimmst", "will": "willst", "und": "und",
    ]
    static let auch = ["bekommt": "bekommst", "gewinnt": "gewinnst", "tauschen": "tauscht", "ist": "bist"]

    public static func du(_ satz: String) -> String {
        var w = satz.components(separatedBy: " ")
        guard w.count > 1 else { return satz }
        if w[0] == "Du" {
            if w[1] == "zieht:" { return "Du ziehst: " + w.dropFirst(2).joined(separator: " ") }
            if let t = tun[w[1]] { w[1] = t }
            for i in 2..<max(2, w.count) { if let t = auch[w[i].trimmingCharacters(in: .punctuationCharacters)] { w[i] = t + w[i].filter { $0.isPunctuation } } }
        } else {
            for i in 1..<w.count where w[i].trimmingCharacters(in: .punctuationCharacters) == "Du" {
                let zeichen = w[i].filter { $0.isPunctuation }
                // „an dich“, aber „nimmt dir“, „geben dir“ und „Slimely und du tauschen“
                w[i] = (w[i - 1] == "an" ? "dich" : w[i - 1] == "und" ? "du" : "dir") + zeichen
            }
            if satz.contains(" und Du tauschen") { w[w.count - 1] = "tauscht." }
        }
        return w.joined(separator: " ")
    }
}
