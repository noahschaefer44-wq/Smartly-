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
| `kataloge/<id>.json` | Nachschlagewerk mit Gruppen und kurzen Einträgen, `profi` ist der tiefere Text |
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
