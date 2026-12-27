#!/bin/bash
# Nimmt vor dem Bauen heraus, was die App nachlädt.
set -euo pipefail
cd "$(dirname "$0")/.."
python3 -c "import json;print(*[d['name'] for d in json.load(open('Content/nachladen.json'))['dateien']],sep='\\n')" | while read -r f; do rm -f "$f"; done
du -sh Wissen Stimme
