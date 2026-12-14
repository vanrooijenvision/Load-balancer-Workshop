#!/usr/bin/env bash
# De bewaker: vraagt elke halve seconde de site op en laat zien wat er terugkomt.
#   200 = goed, 503 = HAProxy heeft geen server, 000 = er antwoordt helemaal niks
# Starten:  bash bewaker.sh
# Stoppen:  Ctrl+C
# Andere URL testen: bash bewaker.sh http://localhost:8080

URL="${1:-http://localhost}"
PAGINA="$(mktemp)"
trap 'rm -f "$PAGINA"' EXIT

echo "Bewaker kijkt naar $URL (stoppen met Ctrl+C)"
while true; do
  : > "$PAGINA"
  code=$(curl -s -m 10 -o "$PAGINA" -w "%{http_code}" "$URL")
  server=$(grep -o 'Server [0-9]' "$PAGINA" | head -1)
  echo "$(date +%T)  $code  $server"
  sleep 0.5
done
