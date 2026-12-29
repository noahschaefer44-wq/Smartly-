# Smartly, Arbeitsregeln

- Antworten auf Deutsch, kurz. Nutzer arbeitet meist vom iPhone aus, gebaut wird über GitHub Actions.
- Vor Oberflächen die Skills anti-ai-slop und ios-design-guidelines laden, danach unslop, am Ende antialgorithm.
- Aussehen wie Timely: Farben und Schrift nur aus `App/Stil.swift`.
- Jeder Bereich hat seine Farbe (`Farbe.bereich`), Seiten beginnen mit `Farbkopf`. Alles muss auch dunkel und mit „Tastenformen“ stimmen, nie `.white` als Hintergrund.
- Listen laufen über `Seitenliste`/`Eintragsliste` und sind umschaltbar. Jede neue Seitenart meldet sich mit `besucht` beim Verlauf.
- Schnellkurse („Mitreden“): Quelle in `tools/inhalt/schnellkurse/*.txt`, dann `baue.py`. In der App nie „larpen“ schreiben.
- Slimely spricht lieb und ruhig. Was er beim Debattieren im Hinterkopf hat, steht in `wiki`/`wissen` der Debatte und erscheint nirgends in der App.
- Logik gehört in `SmartlyCore` und bekommt einen Test. `App` zeigt nur an.
- Neue Inhalte nach `INHALTE.md`, immer mit `pruefe` kontrollieren.
- Zielgerät iPhone 17 Pro mit iOS 26.1. Das lokale Modell hat dort 4.096 Token für alles zusammen, Budget in `Debattentext`.
- Die KI liefert nie Fakten, sie formuliert nur vorbereitete Argumente um.
- Jeder Film und jede Serie braucht ein Poster. Ins Projekt kommt nur die Adresse (`Content/poster.json`, Weg in `tools/archiv/poster/LIESMICH.md`), nie das Bild.
- Liedtexte und Tondateien kommen nicht ins Projekt. Hörproben lädt die App über die Apple-Kennung in `lieder.json`, volle Texte zeigt Apple Music. Gemeinfreie Texte dürfen in `original` stehen.
- Keine IPA bauen, bis der Nutzer es ausdrücklich sagt. Vorher nur `swift test`, `pruefe` und bei Bedarf Bildschirmfotos.
- App höchstens 2 bis 5 GB, das meiste liegt auf dem Gerät.
- Die IPA bleibt unter 500 MB. Drin sind alle Texte und die Vorschaubilder der bekanntesten Seiten, der Rest (Bilder, 3D-Modelle, Stimme, rund 1,5 GB) steht in `Content/nachladen.json` und lädt im WLAN nach (`App/Nachladen.swift`). Ändert sich eine Datei im Zweig `wissen`, dort Commit, Größe und Prüfsumme nachziehen. Bilder sind AVIF (`tools/archiv/kleiner.py`), Texte xz-Blöcke (`tools/archiv/buendeln.py`).
- Slimely trägt je Bereich Farbe und Gegenstand (`Schleim/Szenen.swift`), Themen wie Raumfahrt oder Panzer haben eigene Szenen über Wörter im Titel. Zeichnungen in `Schleim/SzenenListe.swift` (Kurzschrift `InkEngine.fein`), Bewegung in `SlimeSzene.buehne`, Gel-Look in `App/Schleim.swift`. Er hat schwebende Fäustlinge, benutzt beim Antippen seinen Gegenstand und zerfließt beim Bereichswechsel. Kacheln in „Entdecken“ bleiben neutral, dort bewegt sich immer nur einer, Farbe hat dort nur Slimely.

- Das Archiv (`Wissen`) und die Stimme liegen nicht in Git, `tools/pakete.sh` holt beide. Neu bauen: `tools/archiv/LIESMICH.md`.
- Keine Dosierungen, Kuren oder Selbstbehandlung, keine Bauanleitungen für Waffen, keine Bezugsquellen für Drogen.
- Umstrittenes offen von beiden Seiten zeigen. Was klar belegt ist, als belegt nennen, Einwände trotzdem.

- „Spielen“ hat drei Teile: Spiele, Playbook, Quiz (`App/Ueben.swift`). Je Spiel ein Weg mit Schleimspur durch eine eigene Welt (`App/Pfad.swift`, Welten in `Schleim/Welten.swift`), drei Stufen, Tore mit Quiz, Quick Matches, Bosse (`Spiele/Lernpfad.swift`, `App/Station.swift`). Bosse geben Hüte, Extras und Pokale her (`Schleim/Kleidung.swift`).
- Playbook (`App/Playbook.swift`, `Spiele/Playbook.swift`, `Content/playbook.txt`): 8 Decks, 50 Sammelkarten. Namen und Überschriften englisch und gängig (Anchoring, Steelman), Texte deutsch. Keine erklärenden deutschen Überschriften wie „Jemand sieht es anders“. Drei Sterne je Karte: Play (Fall), Spot it (Szenen erkennen), Real Life (Aufgabe). Je Deck ein Boss, dazu Ränge und „Daily Mind Game“. Zahlen aus Studien nur, wenn sie belegt sind.
- Regeln und Gegner liegen in `SmartlyCore/Spiele`, alle Spiele sind `Codable` und merken sich die Partie. „Schleimhausen“ und „Neuland“ haben eigene Bretter, Namen, Preise und Karten. Nie das Brett oder die Karten von Monopoly oder Catan nachzeichnen. Poker nur mit Spielchips.
- Meldungen der Spiele nennen den Menschen „Du“, `Anrede.du` macht daraus richtige Sätze. Neues Verb dort eintragen, der Test meldet fehlende.
- Quizfragen stehen allein: `pruefe` meldet Fragen, die man ohne die Seite nicht versteht.
- Tests mit `swift test -c release -Xswiftc -enable-testing`, ohne `-c release` dauern die Partien viel zu lang.

## Offen

1. Auf dem echten iPhone prüfen: Nachladen bei geschlossener App, wie flüssig Slimely läuft, Ladezeit des Archivs, Stimme, lokale KI, Gespräch per Mikrofon (`App/Reden.swift`: Pausen, ins Wort fallen, Kopfhörer)
2. Aktuelle Seiten mit „Stand Dezember 2026“ ab und zu auffrischen (Politik, KI, Raumfahrt, Klima)
3. Mehr Top-Seiten: Regeln und Werkzeuge in `tools/inhalt/top`, dann `top.py`, jede Seite von jemand anderem gegenprüfen lassen
4. Schärfere Bilder für offline
