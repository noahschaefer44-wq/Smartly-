# Smartly

Private iPhone-App für Allgemeinwissen: rund 57.000 Seiten aus der Wikipedia und über 1.200 eigene Texte, komplett auf dem Gerät. Dazu Weltkarte, Routen, Vergleiche, Ranglisten, Zeitmaschine, Mythenspiel, Debatten, Vorlesestimme und Slimely, der auf jeder Seite Fragen beantwortet oder die Gegenseite einnimmt.

## Aufbau

Bereich › Kurs › Thema, zum Beispiel Autos › Mercedes › A-Klasse.

| Ordner | Inhalt |
| --- | --- |
| `App` | Oberfläche in SwiftUI |
| `SmartlyCore` | Logik ohne Oberfläche, mit Tests |
| `Content` | Themen, Denksprünge, Seiten, Lektionen, Debatten, Lieder, Partien |
| `Assets` | Slimely, Schrift Saira, 3D-Modelle, Bilder |
| `Wissen` | Wikipedia-Archiv, nicht in Git. `tools/pakete.sh` holt es aus dem Zweig `wissen` (1,9 GB) |
| `Stimme` | Vorlesestimme Supertonic 3, nicht in Git (400 MB), ebenfalls über `tools/pakete.sh` |
| `tools/archiv` | Skripte, die das Archiv erzeugen |
| `tools/inhalt` | Quelltexte der eigenen Kataloge und das Skript, das sie einbaut |

Neue Inhalte: `INHALTE.md`. Was an Bildern und Modellen fehlt: `MEDIEN.md`.

## Bauen

Die IPA entsteht nur auf Wunsch: in GitHub unter Actions den Ablauf „IPA bauen“ von Hand starten. Er testet den Kern, prüft die Inhalte und legt eine unsignierte IPA als Release ab. Bildschirmfotos aus dem Simulator macht der Ablauf „Bildschirmfotos“ von Hand.

## Rechte

Wikipedia-Texte: CC BY-SA 4.0. Bilder: je Bild auf Wikimedia verlinkt. Stimme: OpenRAIL-M. Deutsche Verwaltungsgrenzen: © EuroGeographics. Schrift Saira: SIL Open Font License. Karte: Natural Earth, gemeinfrei. 3D-Modelle: Urheber und Lizenzen in `Content/modelle-herkunft.json`, der W176 nur für nicht kommerzielle Nutzung. Hörproben kommen zur Laufzeit von Apple und liegen nicht im Projekt.
