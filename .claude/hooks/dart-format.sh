#!/usr/bin/env bash
# PostToolUse: format the edited Dart file (generated *.g.dart files are left alone).
# Works on Linux (SDK in ~/.local/share/geokuna) and Windows Git Bash (SDK on PATH, no jq).
input=$(cat)
if command -v jq >/dev/null 2>&1; then
  file=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty')
else
  file=$(printf '%s' "$input" | sed -n 's/.*"file_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | sed 's/\\\\/\\/g')
fi
[[ "$file" == *.dart && "$file" != *.g.dart && -f "$file" ]] || exit 0
dart="$HOME/.local/share/geokuna/flutter/bin/dart"
[[ -x "$dart" ]] || dart=$(command -v dart) || exit 0
"$dart" format "$file" >/dev/null 2>&1 || true
