# So entsteht das Archiv

Reihenfolge auf einem Linux-Rechner mit rund 70 GB Platz. Die Pfade in den Skripten zeigen auf `/home/claude/wissen`, bei Bedarf anpassen.

1. `laden.py` holt den Kiwix-Abzug der deutschen Wikipedia (50 GB) von mehreren Spiegeln.
2. Von dumps.wikimedia.org die SQL-Dateien `page`, `linktarget`, `categorylinks`, `langlinks`, `geo_tags` holen, dann `lesen1.py`, `lesen2.py`, `lesen3.py`.
3. `auswahl.py` wählt Seiten über Kategorien, `bekannt.py` ergänzt die bekanntesten, `plan.py` alles, wozu es eigene Texte gibt.
4. `ziehen.py` macht aus den Artikeln Bausteine, `nach.py` holt Nachzügler.
5. `packen.py` schreibt den Ordner `Wissen`: Register, Texte (Deflate je Seite), Bilder (WebP), Marken, Ranglisten.
6. `kleiner.py` macht aus WebP AVIF, `buendeln.py` packt Texte in xz-Blöcke und sortiert die Bilder nach Bekanntheit. Danach `Content/nachladen.json` anpassen.
7. `zerlegen.sh` schiebt alles in den Zweig `wissen`. Vor dem Bauen setzt `tools/pakete.sh` es wieder zusammen.

`gross.py` holt schärfere Titelbilder von Wikimedia. Der Server begrenzt stark, deshalb lädt die App scharfe Bilder lieber selbst nach.
