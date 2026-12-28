#!/bin/sh
# Wrapper around the real Flutter CLI: on failure, surface the tail of the
# output as a GitHub Actions annotation so the cause is visible without logs.
REAL=""
if [ -n "$FLUTTER_ROOT" ] && [ -x "$FLUTTER_ROOT/bin/flutter" ]; then
  REAL="$FLUTTER_ROOT/bin/flutter"
else
  for c in /opt/hostedtoolcache/flutter/*/flutter/bin/flutter "$HOME/flutter/bin/flutter"; do
    if [ -x "$c" ]; then REAL="$c"; break; fi
  done
fi
if [ -z "$REAL" ]; then REAL="$(command -v flutter)"; fi
LOG="$(mktemp)"
"$REAL" "$@" >"$LOG" 2>&1
CODE=$?
cat "$LOG"
if [ $CODE -ne 0 ]; then
  TAIL="$(tail -n 25 "$LOG" | tr '\n' '|' | cut -c1-900)"
  echo "::error title=FlutterAssemble::$TAIL"
fi
rm -f "$LOG"
exit $CODE
