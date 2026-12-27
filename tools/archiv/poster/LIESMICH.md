Posteradressen für `Content/poster.json`. Es kommen nur Adressen ins Projekt, nie die Bilder.

0. `0_titel.py <Wissen-Ordner> > titel.json` sammelt Filme, Serien und Spiele aus Archiv und Katalogen.
1. Workflow „Posteradressen suchen“ (`1_wikipedia.py`) fragt die Wikipedia, Ergebnis als `roh2.json` hierher.
2. `tvm.py`, dann `2_serien.py`: Serien von TVmaze, Sonderfälle stehen in `HAND`.
3. `3_pruefen.py` lädt jedes Bild einmal, meldet Fehler und schreibt `poster.json`.
