# Smartly, Arbeitsregeln

- Antworten auf Deutsch, kurz. Nutzer arbeitet meist vom iPhone aus, gebaut wird über GitHub Actions.
- Vor Oberflächen die Skills anti-ai-slop und ios-design-guidelines laden, danach unslop, am Ende antialgorithm.
- Aussehen wie Timely: Farben und Schrift nur aus `App/Stil.swift`.
- Logik gehört in `SmartlyCore` und bekommt einen Test. `App` zeigt nur an.
- Neue Inhalte nach `INHALTE.md`, immer mit `pruefe` kontrollieren.
- Zielgerät iPhone 17 Pro mit iOS 26.1. Das lokale Modell hat dort 4.096 Token für alles zusammen, Budget in `Debattentext`.
- Die KI liefert nie Fakten, sie formuliert nur vorbereitete Argumente um.
- Liedtexte und Tondateien kommen nicht ins Projekt. Hörproben lädt die App über die Apple-Kennung in `lieder.json`, volle Texte zeigt Apple Music. Gemeinfreie Texte dürfen in `original` stehen.
- Keine IPA bauen, bis der Nutzer es ausdrücklich sagt. Vorher nur `swift test`, `pruefe` und bei Bedarf Bildschirmfotos.
- App höchstens 2 bis 5 GB, das meiste liegt auf dem Gerät.

## Reihenfolge

1. Bilder, Modelle und Karten nach `MEDIEN.md`
2. Seiten ausschreiben, Muster ist `Content/seiten/a-klasse.json`
3. Schach gegen Slimely, Deutschlandkarte mit Bundesländern, Routen auf Karten
