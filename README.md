# Smartly

Private iPhone-App für Allgemeinwissen: Themenseiten, Denksprünge von Thema zu Thema, Fragen mit Wiederholung und Debatten gegen eine lokale KI.

## Aufbau

Bereich › Kurs › Thema, zum Beispiel Autos › Mercedes › A-Klasse.

| Ordner | Inhalt |
| --- | --- |
| `App` | Oberfläche in SwiftUI |
| `SmartlyCore` | Logik ohne Oberfläche, mit Tests |
| `Content` | Themen, Denksprünge, Seiten, Lektionen, Debatten, Lieder, Partien |
| `Assets` | Slimely, Schrift Saira, 3D-Modelle, Bilder |

Neue Inhalte: `INHALTE.md`. Was an Bildern und Modellen fehlt: `MEDIEN.md`.

## Bauen

Die IPA entsteht nur auf Wunsch: in GitHub unter Actions den Ablauf „IPA bauen“ von Hand starten. Er testet den Kern, prüft die Inhalte und legt eine unsignierte IPA als Release ab. Bildschirmfotos aus dem Simulator macht der Ablauf „Bildschirmfotos“ von Hand.

## Rechte

Schrift Saira: SIL Open Font License. Karte: Natural Earth, gemeinfrei. 3D-Modelle: Urheber und Lizenzen in `Content/modelle-herkunft.json`, der W176 nur für nicht kommerzielle Nutzung. Hörproben kommen zur Laufzeit von Apple und liegen nicht im Projekt.
