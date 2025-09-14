#!/usr/bin/env bash
set -euo pipefail
BASE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ICON_DIR="$BASE/icons"
MANIFEST="$BASE/icons_manifest.txt"
mkdir -p "$ICON_DIR"

urlencode() {
  python3 - "$1" <<'PY'
import sys, urllib.parse
print(urllib.parse.quote(sys.argv[1], safe="()_'-!,"))
PY
}

USER_AGENT="Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Safari/537.36"

try_fetch () {
  local url="$1"
  local out="$2"
  local delay=1
  for attempt in {1..8}; do
    http_code=$(curl -A "$USER_AGENT" -H "Referer: https://dontstarve.wiki.gg/" -H "Accept: */*" \
                  -s -S -L -w "%{http_code}" -o "$out.tmp" "$url" || true)
    if [[ "$http_code" == "200" ]]; then
      mv "$out.tmp" "$out"
      echo "OK"
      return 0
    elif [[ "$http_code" == "404" ]]; then
      rm -f "$out.tmp"
      return 1
    elif [[ "$http_code" == "429" || "$http_code" == "503" ]]; then
      echo "Throttle (HTTP $http_code) — retry after ${delay}s"
      sleep "$delay"; delay=$(( delay * 2 )); [[ $delay -gt 60 ]] && delay=60
      continue
    else
      echo "HTTP $http_code"
      rm -f "$out.tmp"
      return 2
    fi
  done
  echo "retries exhausted"
  rm -f "$out.tmp"
  return 2
}

while IFS= read -r name; do
  [[ -z "$name" ]] && continue
  enc="$(urlencode "$name")"
  out="$ICON_DIR/${name}.png"
  thumb="https://dontstarve.wiki.gg/images/thumb/${enc}.png/40px-${enc}.png"
  redir="https://dontstarve.wiki.gg/wiki/Special:Redirect/file/${enc}.png"

  echo -n "Fetching: $name … "
  if try_fetch "$thumb" "$out"; then
    :
  else
    # try redirect
    if try_fetch "$redir" "$out"; then :; else echo "MISS: $name"; fi
  fi
  sleep 0.3
done < "$MANIFEST"

echo "Done. Check icons/ for downloaded PNGs."
