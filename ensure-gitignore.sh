#!/usr/bin/env bash
# Auggie SessionStart hook: en cada sesión, si el workspace es un repo git,
# garantiza idempotentemente que 'prompt-log/' esté en .gitignore.
set -eu

EVENT_DATA=$(cat)

if ! command -v jq >/dev/null 2>&1; then
  echo "[ensure-gitignore] jq no encontrado, omitiendo" >&2
  exit 0
fi

WORKSPACE=$(printf '%s' "$EVENT_DATA" | jq -r '.workspace_roots[0] // empty')
[ -n "$WORKSPACE" ] || exit 0

# Solo tocamos .gitignore si el workspace realmente es un repo git.
[ -d "$WORKSPACE/.git" ] || exit 0

GITIGNORE="$WORKSPACE/.gitignore"
ENTRY="prompt-log/"

# Si ya aparece la entrada exacta (línea completa), no hacemos nada.
if [ -f "$GITIGNORE" ] && grep -Fxq "$ENTRY" "$GITIGNORE"; then
  exit 0
fi

# Si el archivo existe y no termina en newline, añadimos uno antes.
if [ -f "$GITIGNORE" ] && [ -s "$GITIGNORE" ]; then
  LAST_CHAR=$(tail -c1 "$GITIGNORE" || true)
  if [ "$LAST_CHAR" != "" ] && [ "$LAST_CHAR" != $'\n' ]; then
    printf '\n' >> "$GITIGNORE"
  fi
fi

{
  printf '\n# Auggie prompt log (auto-added)\n'
  printf '%s\n' "$ENTRY"
} >> "$GITIGNORE"

exit 0
