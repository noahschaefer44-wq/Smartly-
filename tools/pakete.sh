#!/bin/bash
# Holt vor dem Bauen das Wikipedia-Archiv (Zweig "wissen") und die Vorlesestimme und prüft beide.
set -euo pipefail
cd "$(dirname "$0")/.."
if [ ! -f Wissen/register.tsv ]; then
  T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
  git clone -q --depth 1 --branch wissen "https://github.com/${GITHUB_REPOSITORY:-noahschaefer44-wq/Smartly-}.git" "$T/w"
  mkdir -p Wissen
  for f in $(ls "$T/w/teile" | sed 's/\.[0-9][0-9]$//' | sort -u); do cat "$T/w/teile/$f".[0-9][0-9] > "Wissen/$f"; done
  (cd Wissen && shasum -a 256 -c "$T/w/summen.sha256")
fi
R=https://huggingface.co/Supertone/supertonic-3/resolve/3cadd1ee6394adea1bd021217a0e650ede09a323
mkdir -p Stimme/onnx Stimme/voice_styles
while read -r summe datei; do
  [ -f "Stimme/$datei" ] || curl -fsSL --retry 6 --retry-all-errors --connect-timeout 20 --speed-time 30 --speed-limit 100000 -o "Stimme/$datei" "$R/$datei"
done < tools/stimme.sha256
(cd Stimme && shasum -a 256 -c ../tools/stimme.sha256)
