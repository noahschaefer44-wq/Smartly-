import Foundation

/// Findet Fehler in neuen Inhalten, bevor sie in der App landen.
public enum Pruefung {
    public static func fehler(_ i: Inhalte) -> [String] {
        var f: [String] = []
        func doppelt(_ ids: [String], _ wo: String) {
            for (id, n) in Dictionary(ids.map { ($0, 1) }, uniquingKeysWith: +) where n > 1 { f.append("\(wo): „\(id)“ gibt es \(n)-mal") }
        }
        func thema(_ id: String, _ wo: String) { if i.thema(id) == nil { f.append("\(wo): Thema „\(id)“ fehlt") } }
        func quellen(_ q: [Quelle], _ wo: String) {
            doppelt(q.map(\.id), "\(wo), Quellen")
            for x in q where !x.url.hasPrefix("https://") || URL(string: x.url) == nil { f.append("\(wo): Quelle „\(x.id)“ ohne gültige Adresse") }
        }
        func antworten(_ a: [String], _ wo: String) {
            if a.count < 3 || Set(a).count != a.count { f.append("\(wo): zu wenige oder doppelte Antworten") }
        }

        doppelt(i.themen.map(\.id) + i.vertiefungen.values.flatMap { $0.lektionen.map(\.id) }, "Themen und Lektionen")
        doppelt(i.bereiche.map(\.id), "Bereiche")
        doppelt(i.bereiche.flatMap { $0.kurse.map(\.id) }, "Kurse")
        for t in i.themen {
            antworten(t.antworten, t.id)
            if halb(t), !gelesen.contains(t.id) { f.append("\(t.id): „\(t.frage)“ versteht man ohne die Seite nicht. Umformulieren, oder in `gelesen` eintragen.") }
            if t.kurz.count > 320 { f.append("\(t.id): Kurztext zu lang (\(t.kurz.count) Zeichen)") }
            if i.netz.nachbarn(t.id).count < 2 { f.append("\(t.id): weniger als 2 Denksprünge") }
            if t.wikiURL == nil { f.append("\(t.id): Wikipedia-Titel ergibt keine Adresse") }
        }
        if let a = i.themen.first {
            let e = i.netz.entfernungen(ab: a.id)
            for t in i.themen where e[t.id] == nil { f.append("\(t.id): über Denksprünge nicht erreichbar") }
        }
        for s in i.spruenge {
            thema(s.a, "Sprung"); thema(s.b, "Sprung")
            if s.a == s.b { f.append("Sprung: „\(s.a)“ führt zu sich selbst") }
        }
        doppelt(i.spruenge.map { [$0.a, $0.b].sorted().joined(separator: " – ") }, "Sprünge")

        for v in i.vertiefungen.values {
            thema(v.id, "Vertiefung")
            quellen(v.quellen, v.id)
            let q = Set(v.quellen.map(\.id))
            var genutzt: Set<String> = []
            for l in v.lektionen {
                if !l.schritte.contains(where: \.istAufgabe) { f.append("\(l.id): keine Aufgabe") }
                for (n, s) in l.schritte.enumerated() {
                    let wo = "\(l.id), Schritt \(n + 1)"
                    genutzt.formUnion(s.quellen)
                    for x in s.quellen where !q.contains(x) { f.append("\(wo): Quelle „\(x)“ fehlt") }
                    switch s.inhalt {
                    case let .auswahl(_, a, r, _):
                        if !a.indices.contains(r) { f.append("\(wo): richtige Antwort liegt außerhalb") }
                        antworten(a, wo)
                    case let .karte(_, _, _, h):
                        for id in h where i.europa.land(id) == nil { f.append("\(wo): Land „\(id)“ fehlt auf der Karte") }
                    case let .tippen(_, land, _):
                        if i.europa.land(land) == nil { f.append("\(wo): Land „\(land)“ fehlt auf der Karte") }
                    case let .modell(_, _, _, teil):
                        if i.motorTeile[teil] == nil { f.append("\(wo): Modellteil „\(teil)“ gibt es nicht") }
                    case let .text(_, t), let .bild(_, t, _):
                        if t.count > 320 { f.append("\(wo): Text zu lang (\(t.count) Zeichen)") }
                    default: break
                    }
                }
            }
            for x in q.subtracting(genutzt) { f.append("\(v.id): Quelle „\(x)“ wird nie benutzt") }
        }
        for s in i.seiten.values {
            thema(s.id, "Seite")
            quellen(s.quellen, s.id)
            for p in s.verwandt ?? [] { if let t = p.thema { thema(t, "\(s.id), Verwandtschaft") } }
            for m in s.modelle ?? [] where i.modelle[m] == nil { f.append("\(s.id): 3D-Modell „\(m)“ ohne Herkunft") }
            for x in s.fragen ?? [] { antworten(x.antworten, s.id) }
        }
        for l in i.lieder { thema(l.thema, "Lied „\(l.titel)“") }
        doppelt(i.lieder.map(\.id), "Lieder")
        for p in i.partien {
            thema(p.thema, "Partie")
            for z in p.zuege where Brett.feld(z.von) == nil || Brett.feld(z.nach) == nil { f.append("\(p.id): Zug \(z.name) ungültig") }
        }

        doppelt(i.kataloge.map(\.id), "Kataloge")
        for k in i.kataloge {
            if !i.bereiche.contains(where: { $0.id == k.bereich }) { f.append("Katalog \(k.id): Bereich „\(k.bereich)“ fehlt") }
            doppelt(k.eintraege.map(\.id), "Katalog \(k.id)")
            for e in k.eintraege where e.text.isEmpty || e.titel.isEmpty || Weiterlesen.wikipedia(e.wiki) == nil { f.append("Katalog \(k.id): \(e.id) unvollständig") }
        }
        let kurse = Set(i.bereiche.flatMap { $0.kurse.map(\.id) })
        for k in kurse where i.begriffe[k] == nil { f.append("Kurs \(k): keine Fachbegriffe") }
        for k in i.begriffe.keys where !kurse.contains(k) { f.append("Fachbegriffe: Kurs „\(k)“ fehlt") }
        for t in i.profi.keys { thema(t, "Profi-Text") }

        doppelt(i.debatten.map(\.id), "Debatten")
        for d in i.debatten {
            thema(d.thema, "Debatte \(d.id)")
            quellen(d.quellen, "Debatte \(d.id)")
            if d.pro.count < 3 || d.contra.count < 3 { f.append("Debatte \(d.id): mindestens 3 Argumente je Seite") }
            for (a, gegen) in d.pro.map({ ($0, d.contra) }) + d.contra.map({ ($0, d.pro) }) where !gegen.contains(where: { $0.id == a.konter }) {
                f.append("Debatte \(d.id): \(a.id) kontert mit unbekanntem „\(a.konter)“")
            }
            for s in Haltung.allCases {
                let t = Debattentext.tokenSchaetzung(Debattentext.anweisung(d, seite: s)) + Debattentext.maxZeichenVerlauf * 2 / 5 + 850 + Debattentext.maxAntwortToken
                if t > 4_096 { f.append("Debatte \(d.id): zu lang für die lokale KI (\(t) Token)") }
            }
        }

        doppelt(i.schnellkurse.map(\.id), "Schnellkurse")
        for k in i.schnellkurse {
            if k.saetze.count < 3 || k.woerter.count < 4 || k.fragen.isEmpty || k.patzer.isEmpty { f.append("Schnellkurs \(k.id): zu wenig Karten") }
            if Set(k.woerter.map(\.heisst)).count != k.woerter.count { f.append("Schnellkurs \(k.id): zwei Wörter mit derselben Bedeutung") }
            for w in k.woerter where w.sprache.count != 5 || w.laut.isEmpty { f.append("Schnellkurs \(k.id): „\(w.wort)“ ohne Aussprache") }
        }
        for (tag, l) in i.jahrestage where tag.count != 5 || l.isEmpty || l.contains(where: { $0.jahr > 2026 || $0.satz.isEmpty }) { f.append("Jahrestag \(tag) prüfen") }

        doppelt(i.routen.map(\.id), "Routen")
        for r in i.routen where r.orte.count < 2 || r.orte.contains(where: { abs($0.breite) > 90 || abs($0.laenge) > 180 }) { f.append("Route \(r.id): Orte prüfen") }
        for (t, p) in i.top where p.abschnitte.isEmpty || p.abschnitte.contains(where: { $0.text.isEmpty || $0.titel.isEmpty }) || (p.ausfuehrlich && p.quellen.isEmpty) { f.append("Top-Seite \(t): leer oder ohne Quelle") }
        doppelt(i.mythen.map(\.id), "Mythen")
        let bereiche = Set(i.bereiche.map(\.id))
        for b in i.mythen.map(\.bereich) + i.routen.map(\.bereich) where !bereiche.contains(b) { f.append("Bereich „\(b)“ fehlt") }
        return f.sorted()
    }

    /// Kurze Fragen, die schon jemand gelesen hat und die auch allein im Quiz verständlich sind.
    private static let gelesen: Set = ["911", "thompson", "panzer", "manhattan", "fehlschluesse", "tempolimit", "geheimdienste", "kunstdiebstahl", "dna", "mafia", "cybercrime", "denkfehler",
        "uhrwerk", "ki", "teslavs", "vulkane", "urknall", "go", "griechische-goetter", "nordische-goetter", "rolex", "fluesse", "mietrecht", "wikinger", "franz-revolution"]

    /// Im Quiz steht die Frage allein. „Wie lang war die erste Verleihung?“ sagt dort niemandem etwas:
    /// kurz, mit „die“ oder „er“, und kein Wort aus dem Titel der Seite.
    static func halb(_ t: Thema) -> Bool {
        guard t.frage.count <= 46 else { return false }
        let worte = t.frage.split { !$0.isLetter && !$0.isNumber }.map(String.init)
        let titel = t.titel.split { !$0.isLetter && !$0.isNumber }.filter { $0.count > 3 || $0 == $0.uppercased() }.map { $0.lowercased().prefix(5) }
        if worte.contains(where: { w in titel.contains { w.lowercased().contains($0) } }) { return false }
        let zeigt: Set = ["der", "die", "das", "den", "dem", "im", "zur", "zum", "beim", "er", "ihn", "dieser"]
        return worte.contains { zeigt.contains($0.lowercased()) } || !worte.dropFirst().contains { $0.first?.isUppercase == true }
    }

    /// Was an Bildern, Modellen und Karten noch fehlt, als Liste zum Abarbeiten.
    public static func offeneMedien(_ i: Inhalte, bilder: Set<String>) -> [(Thema, Medium)] {
        i.themen.compactMap { t in
            if bilder.contains(t.id) || i.seiten[t.id]?.modelle != nil || !i.lieder(zu: t.id).isEmpty { return nil }
            switch t.werkzeug {
            case .motor, .schach, .europakarte: return nil
            default: return (t, t.typ.medium)
            }
        }
    }
}
