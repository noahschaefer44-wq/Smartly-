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
- GitHub nimmt je Datei höchstens 2 GiB. Die Pakete aus `Content/bildpakete.json` fehlen deshalb in der IPA, die App lädt sie im WLAN nach. Ändert sich eines davon, dort Prüfsumme und Commit nachziehen.

- Das Archiv (`Wissen`) und die Stimme liegen nicht in Git, `tools/pakete.sh` holt beide. Neu bauen: `tools/archiv/LIESMICH.md`.
- Keine Dosierungen, Kuren oder Selbstbehandlung, keine Bauanleitungen für Waffen, keine Bezugsquellen für Drogen.
- Umstrittenes offen von beiden Seiten zeigen. Was klar belegt ist, als belegt nennen, Einwände trotzdem.

## Offen

1. Auf dem echten iPhone prüfen: Ladezeit des Archivs, Stimme, lokale KI, Gespräch per Mikrofon (`App/Reden.swift`: Pausen, ins Wort fallen, Kopfhörer)
2. Aktuelle Seiten mit „Stand Dezember 2026“ ab und zu auffrischen (Politik, KI, Raumfahrt, Klima)
3. Mehr Top-Seiten: Regeln und Werkzeuge in `tools/inhalt/top`, dann `top.py`, jede Seite von jemand anderem gegenprüfen lassen
4. Schärfere Bilder für offline
