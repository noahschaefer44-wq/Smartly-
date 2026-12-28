import Foundation
import SmartlyCore

// Sucht Stellungen mit genau einer Lösung und schreibt sie als kleine Lektionen.
// swift run -c release raetsel ../../Content/raetsel/raetsel.txt

var z = Zufall(20261228)
var fertig: [String: [String]] = [:]
let soll = ["schach": 100, "vier": 100, "muehle": 80, "dame": 86]
func voll(_ s: String) -> Bool { fertig[s, default: []].count >= soll[s]! }
func dazu(_ s: String, _ t: String) { if !fertig[s, default: []].contains(t) { fertig[s, default: []].append(t) } }

// MARK: Vier gewinnt
func spalte(_ f: Int) -> String { "\(Array("abcdefg")[f % 7])\(f / 7 + 1)" }
func vier() {
    var g = VierGewinnt()
    let halb = Int.random(in: 4...12, using: &z) * 2
    for _ in 0..<halb where g.ergebnis == nil {
        let l = Vordenker.bewertet(g, tiefe: 3)
        guard let b = l.first else { return }
        g.ziehe(l.filter { $0.wert > b.wert - 12 }.randomElement(using: &z)!.zug)
    }
    guard g.ergebnis == nil, g.dran == 1 else { return }
    let sofort = g.zuege().contains { var h = g; h.ziehe($0); return h.ergebnis == 1 }
    let l = Vordenker.bewertet(g, tiefe: 3).filter { $0.wert > 90_000 }
    guard !sofort, l.count == 1 else { return }
    let ich = l[0].zug, f1 = g.landet(ich)!
    var h = g
    h.ziehe(ich)
    // Er macht die Stelle zu, an der man sonst sofort gewinnt.
    var dreh = h
    dreh = VierGewinnt((0..<6).map { y in String((0..<7).map { x in let v = h.felder[(5 - y) * 7 + x]; return v == 1 ? Character("x") : v == -1 ? "o" : "." }) }, dran: 1)
    let droht = dreh.zuege().filter { var q = dreh; q.ziehe($0); return q.ergebnis == 1 }
    guard let er = droht.randomElement(using: &z) ?? h.zuege().randomElement(using: &z) else { return }
    let f2 = h.landet(er)!
    var k = h
    k.ziehe(er)
    guard k.ergebnis == nil else { return }
    let ende = k.zuege().filter { var q = k; q.ziehe($0); return q.ergebnis == 1 }
    guard let letzt = ende.first else { return }
    let f3 = k.landet(letzt)!
    k.ziehe(letzt)
    let blau = (0..<42).filter { g.felder[$0] == -1 }.map(spalte).joined(separator: " "), orange = (0..<42).filter { g.felder[$0] == 1 }.map(spalte).joined(separator: " ")
    dazu("vier", """
    brett vier
    stand orange \(orange) blau \(blau)
    = Du bist Orange und gewinnst in zwei Zügen.
    tippe \(spalte(f1)) | In welche Spalte wirfst du? | Nach deinem Zug darf Blau nicht alles zumachen können.
    = \(droht.count > 1 ? "Jetzt drohen zwei Stellen auf einmal." : "Jetzt muss Blau etwas tun.")
    setz \(spalte(f1)) orange
    = \(droht.isEmpty ? "Egal, was Blau macht." : "Eine macht Blau zu.")
    setz \(spalte(f2)) blau
    tippe \(ende.map { spalte({ var q = h; q.ziehe(er); return q.landet($0)! }($0)) }.joined(separator: " ")) | Und jetzt? | Dir fehlt nur noch einer.
    = Vier in einer Reihe. Gelöst!
    setz \(spalte(f3)) orange
    mark \(k.reihe.map(spalte).joined(separator: " ")) gelb
    """)
}

// MARK: Mühle
func punkt(_ i: Int) -> String { let p = Muehle.punkte[i]; return "\(Array("abcdefg")[p.x])\(7 - p.y)" }
func muehle() {
    var f = [Int8](repeating: 0, count: 24)
    let plaetze = Array(0..<24).shuffled(using: &z), a = Int.random(in: 4...6, using: &z), b = Int.random(in: 4...6, using: &z)
    for i in 0..<a { f[plaetze[i]] = 1 }
    for i in 0..<b { f[plaetze[a + i]] = -1 }
    let g = Muehle(felder: f, dran: 1)
    guard !(0..<24).contains(where: { g.istMuehle($0) }), !g.zuege().contains(where: { $0.nimmt != nil }) else { return }
    /// Nach diesem Zug kann man im nächsten sicher eine Mühle schließen, ohne vorher selbst eine zu kassieren.
    func klappt(_ m: Muehle.Zug) -> Bool {
        var h = g
        h.ziehe(m)
        let er = h.zuege()
        return !er.isEmpty && er.allSatisfy { e in if e.nimmt != nil { return false }; var k = h; k.ziehe(e); return k.zuege().contains { $0.nimmt != nil } }
    }
    let l = g.zuege().filter(klappt)
    guard l.count == 1, let ich = l.first else { return }
    var h = g
    h.ziehe(ich)
    let er = Vordenker.bewertet(h, tiefe: 3)[0].zug
    var k = h
    k.ziehe(er)
    let zu = k.zuege().filter { $0.nimmt != nil }, letzt = zu[0]
    let reihe = Muehle.muehlen.first { $0.contains(letzt.nach) && $0.allSatisfy { $0 == letzt.nach || ($0 != letzt.von && k.felder[$0] == 1) } }!
    dazu("muehle", """
    brett muehle
    stand orange \((0..<24).filter { f[$0] == 1 }.map(punkt).joined(separator: " ")) blau \((0..<24).filter { f[$0] == -1 }.map(punkt).joined(separator: " "))
    = Du bist Orange. Zieh so, dass Blau deine Mühle nicht mehr verhindern kann.
    mark \(punkt(ich.von!)) gelb
    tippe \(punkt(ich.nach)) | Wohin geht der markierte Stein? | Danach sollte es zwei Wege zur Mühle geben oder einen, an den Blau nicht herankommt.
    = So steht er richtig.
    zug \(punkt(ich.von!)) \(punkt(ich.nach))
    = Blau zieht und kann nichts dagegen tun.
    zug \(punkt(er.von!)) \(punkt(er.nach))
    tippe \(Set(zu.map(\.nach)).sorted().map(punkt).joined(separator: " ")) | Wo schließt du die Mühle? | Zwei stehen schon in einer Linie.
    = Mühle. Und ein Stein von Blau ist weg.
    zug \(punkt(letzt.von!)) \(punkt(letzt.nach))
    weg \(punkt(letzt.nimmt!))
    mark \(reihe.map(punkt).joined(separator: " ")) gruen
    """)
}

// MARK: Dame
func feld(_ i: Int) -> String { "\(Array("abcdefgh")[i % 8])\(8 - i / 8)" }
func dame() {
    var g = Dame()
    for _ in 0..<(Int.random(in: 9...24, using: &z) * 2) where g.ergebnis == nil {
        let l = Vordenker.bewertet(g, tiefe: 2)
        guard let b = l.first else { return }
        g.ziehe(l.filter { $0.wert > b.wert - 25 }.randomElement(using: &z)!.zug)
    }
    guard g.ergebnis == nil, g.dran == 1, g.zuege().allSatisfy({ $0.schlaegt.isEmpty }), g.zuege().count > 2 else { return }
    let l = Vordenker.bewertet(g, tiefe: 5), jetzt = g.wert()
    guard l[0].wert > jetzt + 130, l[0].wert < 90_000, l[1].wert < l[0].wert - 90 else { return }
    let ich = l[0].zug
    var h = g
    h.ziehe(ich)
    let er = Vordenker.bewertet(h, tiefe: 4)
    guard let e = er.first?.zug, !e.schlaegt.isEmpty else { return }
    var k = h
    k.ziehe(e)
    guard let n = Vordenker.bewertet(k, tiefe: 3).first?.zug, n.schlaegt.count > e.schlaegt.count else { return }
    func steine(_ v: Int8, _ name: String) -> String { let l = (0..<64).filter { g.felder[$0] == v }.map(feld); return l.isEmpty ? "" : " \(name) " + l.joined(separator: " ") }
    func ziehe(_ q: Dame.Zug, _ stein: Int8) -> String { "zug \(feld(q.von)) \(feld(q.nach))" + (stein == 1 && q.nach < 8 || stein == -1 && q.nach > 55 ? " dame" : "") + q.schlaegt.map { "\nweg \(feld($0))" }.joined() }
    let nehmen = Set(k.zuege().filter { $0.schlaegt.count == n.schlaegt.count }.map(\.nach)).sorted().map(feld).joined(separator: " ")
    dazu("dame", """
    brett dame
    stand\(steine(1, "orange"))\(steine(2, "orange:koenigin"))\(steine(-1, "blau"))\(steine(-2, "blau:koenigin"))
    = Du bist Orange. Gib \(e.schlaegt.count == 1 ? "einen Stein" : "etwas") her und hol dir mehr zurück.
    mark \(feld(ich.von)) gelb
    tippe \(feld(ich.nach)) | Wohin geht der markierte Stein? | Blau muss schlagen, wenn er kann. Wo steht er danach?
    = Ein Opfer.
    \(ziehe(ich, g.felder[ich.von]))
    = Blau muss schlagen.
    \(ziehe(e, h.felder[e.von]))
    tippe \(nehmen) | Wo landest du am Ende deiner Sprünge? | \(n.schlaegt.count == 1 ? "Ein Sprung reicht." : "Es sind \(["", "", "zwei", "drei", "vier", "fünf"][min(5, n.schlaegt.count)]) Sprünge in einem Zug.")
    = \(["", "Einer", "Zwei", "Drei", "Vier", "Fünf"][min(5, n.schlaegt.count)]) auf einmal. Das hat sich gelohnt.
    \(ziehe(n, k.felder[n.von]))
    """)
}

// MARK: Schach
func fen(_ g: Schachspiel) -> String {
    (0..<8).map { r in
        var o = "", leer = 0
        for c in 0..<8 { let v = g.felder[r * 8 + c]; if v == 0 { leer += 1 } else { if leer > 0 { o += "\(leer)"; leer = 0 }; let b = String(Array("pnbrqk")[Int(abs(v)) - 1]); o += v > 0 ? b.uppercased() : b } }
        return o + (leer > 0 ? "\(leer)" : "")
    }.joined(separator: "/")
}
func gewoehnlich(_ q: Schachspiel.Zug, _ g: Schachspiel) -> Bool {
    let f = abs(g.felder[q.von])
    if f == 6, abs(q.von % 8 - q.nach % 8) > 1 { return false }
    if f == 1, q.von % 8 != q.nach % 8, g.felder[q.nach] == 0 { return false }
    return q.wird == 0 || q.wird == 5 && g.weissAmZug
}
func matt(_ g: Schachspiel) -> [Schachspiel.Zug] { g.zuege.filter { var h = g; h.ziehe($0); if case .matt? = h.ende { return true }; return false } }
func fuehre(_ q: Schachspiel.Zug) -> String { "zug \(feld(q.von)) \(feld(q.nach))" + (q.wird == 5 ? " dame" : "") }
var einzuegig = 0
func schach() {
    var g = Schachspiel()
    let laenge = Int.random(in: 14...70, using: &z)
    for i in 0..<laenge {
        guard g.ende == nil else { return }
        let l = g.zuege
        // Weiß spielt überlegt, Schwarz schwach: So entstehen Angriffe.
        let q = g.weissAmZug || i % 6 == 1 ? g.antwort(stufe: 1, zufall: &z) : l.randomElement(using: &z)
        guard let q else { return }
        g.ziehe(q)
        guard g.weissAmZug, i > 12, g.ende == nil else { continue }
        // Für die Aufgabe zählt nur, was man sieht: ohne Rochade und en passant.
        guard let s = Schachspiel(fen: fen(g) + " w - - 0 1") else { continue }
        let m = matt(s)
        if m.count == 1, einzuegig < 55, gewoehnlich(m[0], s) {
            einzuegig += 1
            let figur = ["", "Bauer", "Springer", "Läufer", "Turm", "Dame", "König"][Int(abs(s.felder[m[0].von]))]
            dazu("schach", """
            brett schach
            stand \(fen(s))
            = Du bist Weiß und setzt in einem Zug matt.
            tippe \(feld(m[0].nach)) | Tippe auf das Feld, auf dem deine Figur mattsetzt. | \(figur == "Dame" ? "Deine Dame macht es." : "Dein \(figur) macht es.")
            = Schachmatt. Der König hat kein Feld mehr.
            \(fuehre(m[0]))
            mark \(feld(m[0].nach)) gruen
            """)
            return
        }
        guard m.isEmpty, fertig["schach", default: []].count - einzuegig < 45 else { continue }
        // Matt in zwei: erst nur Schachgebote ansehen, dann prüfen, ob es wirklich der einzige Weg ist.
        func zwingt(_ q: Schachspiel.Zug) -> Bool { var h = s; h.ziehe(q); let e = h.zuege; return !e.isEmpty && e.allSatisfy { r in var k = h; k.ziehe(r); return !matt(k).isEmpty } }
        let gebote = s.zuege.filter { var h = s; h.ziehe($0); return h.imSchach(weiss: false) && h.zuege.count <= 4 && h.zuege.count > 0 }
        guard let ich = gebote.first(where: zwingt), gewoehnlich(ich, s), s.zuege.filter(zwingt).count == 1 else { continue }
        var h = s
        h.ziehe(ich)
        guard let er = h.zuege.filter({ gewoehnlich($0, h) }).randomElement(using: &z) else { continue }
        var k = h
        k.ziehe(er)
        let e = matt(k).filter { gewoehnlich($0, k) }
        guard let letzt = e.first else { continue }
        let figur = ["", "Bauern", "Springer", "Läufer", "Turm", "Dame", "König"][Int(abs(s.felder[ich.von]))]
        dazu("schach", """
        brett schach
        stand \(fen(s))
        = Du bist Weiß und setzt in zwei Zügen matt.
        tippe \(feld(ich.nach)) | Wohin geht dein erster Zug? | Fang mit einem Schach an. \(figur == "Dame" ? "Nimm die Dame." : "Nimm den \(figur).")
        = Schach. Schwarz \(h.zuege.count == 1 ? "hat nur einen Zug" : "hat kaum Auswahl").
        \(fuehre(ich))
        = So weicht er aus.
        \(fuehre(er))
        tippe \(Set(e.map(\.nach)).sorted().map(feld).joined(separator: " ")) | Und jetzt matt. | Welche Figur kommt dem König am nächsten, ohne geschlagen zu werden?
        = Schachmatt.
        \(fuehre(letzt))
        mark \(feld(letzt.nach)) gruen
        """)
        return
    }
}

let los = Date()
for (n, f) in [("vier", vier), ("muehle", muehle), ("dame", dame), ("schach", schach)] {
    var k = 0
    while !voll(n), k < 4_000_000, Date().timeIntervalSince(los) < 3000 { f(); k += 1 }
    FileHandle.standardError.write("\(n) \(fertig[n, default: []].count) nach \(k) Versuchen, \(Int(Date().timeIntervalSince(los))) s\n".data(using: .utf8)!)
}
// Ein Spiel nach dem anderen, damit kein Tag dem vorigen gleicht
var aus = ["# Rätsel des Tages. Erzeugt mit tools/raetsel, bitte nicht von Hand ändern."], nr = 0
let namen = ["schach": "Schach", "vier": "Vier gewinnt", "muehle": "Mühle", "dame": "Dame"]
while fertig.values.contains(where: { !$0.isEmpty }) {
    for n in ["vier", "schach", "muehle", "dame"] where !(fertig[n, default: []].isEmpty) {
        nr += 1
        aus.append("\n@tag-\(nr) | raetsel | \(namen[n]!) | \(n)\n" + fertig[n]!.removeFirst())
    }
}
try (aus.joined(separator: "\n") + "\n").write(toFile: CommandLine.arguments[1], atomically: true, encoding: .utf8)
