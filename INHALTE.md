# Inhalte schreiben

Prüfen: `swift run --package-path SmartlyCore pruefe Content Assets/Bilder`
Fehlende Bilder neu auflisten: dasselbe mit `--medien > MEDIEN.md`

## Dateien in `Content`

| Datei | Was |
| --- | --- |
| `themen.json` | Bereich › Kurs › Thema. Je Thema: id, titel, typ, kurz, unbekannt, frage, antworten (die erste ist richtig), wiki, werkzeug |
| `spruenge.json` | Denksprünge. `a` und `b` sind Themen, `satz` muss in beide Richtungen passen |
| `seiten/<id>.json` | Ausgeschriebene Seite: steckbrief, zeitstrahl, aufbau, varianten, gut, schlecht, unbekannt, geschichte, verwandt, fragen, original, modelle, quellen. Alles freiwillig |
| `vertiefung/<id>.json` | Lektionen Schritt für Schritt |
| `debatten/<id>.json` | Mindestens drei Argumente je Seite, `konter` nennt das stärkste Gegenargument |
| `lieder.json` | Lied, Interpret, worum es geht, Kennung im Apple-Katalog |
| `partien.json` | Schachpartien zum Nachspielen |
| `kataloge/<id>.json` | Nachschlagewerk mit Gruppen und kurzen Einträgen, `profi` ist der tiefere Text. Freiwillig: `abschnitte`, `pro`, `contra` |
| `mythen.json` | Aussage, wahr oder nicht, Erklärung, Bereich |
| `routen.json` | Weg auf der Weltkarte mit Stationen, `artikel` ist der Titel im Archiv |
| `aussprache.json` | Wie die Stimme Namen spricht, zum Beispiel Peugeot: Pöschoh |
| `welt.json`, `deutschland.json` | Umrisse der Karten |
| `fachbegriffe.json` | Fachbegriffe je Kurs |
| `profi.json` | Profi-Text je Thema |

Bilder: `Assets/Bilder/<id>.jpg` oder `.png`. Sie erscheinen dann automatisch oben auf der Seite.

## Schrittarten in Lektionen

`text`, `modell`, `karte`, `zeitstrahl`, `bild`, `auswahl`, `tippen`, `reihenfolge`. Muster: `vertiefung/motor.json`. Jede Lektion braucht mindestens eine Aufgabe.

## Regeln

- Kurze Sätze, per du, höchstens 320 Zeichen je Kurztext.
- Jedes Thema hat mindestens zwei Denksprünge, ausgeschriebene Seiten sechs, davon zwei in einen anderen Bereich.
- Die Kurztexte sind eine Grundfassung. Beim Ausschreiben jede Zahl mit einer wirklich gelesenen Quelle belegen.
- Politik und Konflikte: jede Seite so darstellen, dass ihre Anhänger zustimmen würden. Keine Gewaltbilder.
- Verschwörungen nie ohne Widerlegung. Nicht verurteilte Personen nicht als schuldig nennen.
- Waffen: Geschichte, Bauart, Erkennen und Recht wie im Museum. Keine Anleitungen zum Bauen, Umbauen oder Beschaffen. Opfer und Folgen mitnennen.
- Alkohol, Tabak, Drogen, Doping, Medikamente: Wirkung, Beleglage, Risiko und Rechtslage. Keine Dosierungen, keine Bezugsquellen, keine Herstellung.
- Aussehen und Körper: nichts empfehlen, was verletzt oder hungern lässt.

## Kataloge aus Text

`tools/inhalt/texte/*.txt`, eingebaut mit `tools/inhalt/neu.py`:

```
@id|bereich|Titel|slimely-Bild
#Gruppe
Titel|zweite Zeile|Text|Profi-Text|Wikipedia-Titel
~Überschrift|Zusätzlicher Abschnitt
+ spricht dafür
- spricht dagegen
```

`tools/archiv/zahlencheck.py` vergleicht die Zahlen in den Texten mit dem Wikipedia-Artikel.

## Lektionen und Fälle unter „Spielen“

Quelle: `Content/lektionen/<schachtel>.txt`, gelesen von `Lehrstunde.lies`. Die Fläche ist 100 breit, Karten und Tafeln sind 80 hoch.

    @kennung | schachtel | Titel | Unterzeile
    brett schach            (schach, dame, muehle, vier, immo, siedler, karte, tafel)
    stand 6k1/5ppp/8/8/8/8/5PPP/3R2K1      (Schach als FEN, sonst: stand orange a1 b2 blau c3)
    = Ein Satz von Slimely, höchstens 230 Zeichen. Damit beginnt ein Schritt.
    zug d1 d8               Stein bewegen, schlagen inklusive
    setz e4 N / weg e4      Figur, Stein, Haus, Siedlung hinstellen oder wegnehmen
    mark a1 b2 gruen        nur in diesem Schritt
    pfeil a1 h8 rot         nur in diesem Schritt
    tippe d8 | Aufgabe | Hinweis
    wahl Frage | richtig | falsch | falsch
    folge 1 | Was passiert, wenn man die zweite Antwort nimmt
    folge 0 | Was passiert, wenn man daneben tippt
    tor | Einleitung, mit der die Aufgabe allein stehen kann

Auf Tafeln und Karten: `kasten id x,y b,h farbe | Text`, `kreis`, `truppe`, `slime id x,y größe farbe | Name`, `wort id x,y höhe farbe | Text`, `karte id x,y Ah`, `wuerfel id x,y 5`. Ändern mit `geh`, `gross`, `farbe`, `text`, `zeig`. Gelände: `fluss`, `meer`, `wald`, `berg`, `hang`, `stadt`.

Die ersten Schritte zeigen, danach macht man mit. Jede Lektion braucht mindestens fünf Schritte und eine Aufgabe. Du bist Orange, Slimely ist Blau.

### Folgen, Tore, Wege

- Jede falsche Antwort braucht eine `folge` (Nummer der Antwort ab 0, die richtige ist 0). Befehle danach (`geh`, `farbe`, `kasten` …) bewegen nur das Bild dieser Folge, beim nächsten `=` geht es vom alten Stand weiter. Höchstens 170 Zeichen. Bei Tippaufgaben auf Schach, Vier gewinnt, Insel und Straßenbrett rechnet die App die Folge selbst aus.
- `tor` steht unter Aufgaben, die im Quiz vor einer Stufe vorkommen dürfen. Der Satz muss ohne die Lektion verständlich sein.
- Welche Lektion in welche Stufe gehört, steht in `Lernpfad.plan`. Ein Test meldet, was fehlt.
- `militaer`, `denken` und `debattieren` sind die Fälle zum Playbook: Du-Form, sofort eine Entscheidung, danach die Folge. Titel = gängiger englischer Name, Unterzeile = ein deutscher Satz, der sagt, worum es geht.
- `Content/playbook.txt`: Deck (`*`), Karten (`@` Kennung des Falls) mit `bild` (Kurzschrift, 200 × 200), zwei `szene` und einer `mission`. Szenen müssen innerhalb des Decks eindeutig sein.
- `Content/raetsel/raetsel.txt` erzeugt `tools/raetsel`, nicht von Hand ändern.
