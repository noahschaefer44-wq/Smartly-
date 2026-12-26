#!/bin/bash
# Zerlegt das Archiv in Stücke unter 100 MB und schiebt es in den Zweig "wissen".
set -e
cd /home/claude/wissen/zweig
rm -rf teile; git rm -rq --cached teile 2>/dev/null || true
(cd ../Wissen && sha256sum *) > summen.sha256; git add summen.sha256 README.md
for f in ../Wissen/*; do
  mkdir -p teile; split -b 90M -d -a 2 "$f" "teile/$(basename "$f")."; git add teile/$(basename "$f").*; rm -rf teile
done
git commit -qm "Archiv: 57.000 Seiten"
git push -q origin wissen; echo gepusht $(date +%T)
