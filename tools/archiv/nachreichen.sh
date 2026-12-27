#!/bin/bash
# Schickt nur einzelne geänderte Dateien des Archivs in den Zweig "wissen": nachreichen.sh register.tsv m06.usdz
set -e
Z=$(mktemp -d); W=/home/claude/wissen/Wissen
git clone -q --depth 1 --filter=blob:none --no-checkout --branch wissen "$(git -C /home/claude/smartly- remote get-url origin)" "$Z"
cd "$Z"; git reset -q
git config user.name "$(git -C /home/claude/smartly- config user.name)"; git config user.email "$(git -C /home/claude/smartly- config user.email)"
(cd $W && sha256sum *) > summen.sha256; git add summen.sha256
for f in "$@"; do
  git rm -q --cached "teile/$f.*"; mkdir -p teile; split -b 90M -d -a 2 "$W/$f" "teile/$f."; git add "teile/$f".*
done
for t in $(git ls-files teile | sed "s/\.[0-9][0-9]$//;s#teile/##" | sort -u); do [ -f "$W/$t" ] || git rm -q --cached "teile/$t.*"; done
git commit -qm "Archiv: $*"; git push -q --no-thin origin wissen; echo gepusht; cd /; rm -rf "$Z"
