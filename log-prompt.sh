#!/usr/bin/env bash
# Auggie Stop hook: persiste el userPrompt de cada turno en <workspace_root>/prompt-log/
# Registrado globalmente en ~/.augment/settings.json con includeConversationData=true.
set -eu

EVENT_DATA=$(cat)

# Si jq no está disponible, salimos silenciosamente (no bloqueamos al agente).
if ! command -v jq >/dev/null 2>&1; then
  echo "[log-prompt] jq no encontrado, omitiendo log" >&2
  exit 0
fi

WORKSPACE=$(printf '%s' "$EVENT_DATA" | jq -r '.workspace_roots[0] // empty')
CONV_ID=$(printf '%s' "$EVENT_DATA" | jq -r '.conversation_id // "unknown"')
STOP_CAUSE=$(printf '%s' "$EVENT_DATA" | jq -r '.agent_stop_cause // "unknown"')
USER_PROMPT=$(printf '%s' "$EVENT_DATA" | jq -r '.conversation.userPrompt // empty')
EVENT_TS=$(printf '%s' "$EVENT_DATA" | jq -r '.conversation.timestamp // empty')

# Sin workspace o sin prompt no hay nada útil que registrar.
if [ -z "$WORKSPACE" ] || [ -z "$USER_PROMPT" ]; then
  exit 0
fi

LOG_DIR="$WORKSPACE/prompt-log"
mkdir -p "$LOG_DIR"

MONTH=$(date +%Y-%m)
LOG_FILE="$LOG_DIR/prompts-$MONTH.jsonl"
ISO_TS=${EVENT_TS:-$(date -u +%Y-%m-%dT%H:%M:%SZ)}

# Construimos la entrada JSONL con jq para escapar correctamente.
printf '%s' "$EVENT_DATA" | jq -c \
  --arg ts "$ISO_TS" \
  --arg conv "$CONV_ID" \
  --arg cause "$STOP_CAUSE" \
  --arg ws "$WORKSPACE" \
  '{timestamp: $ts, conversation_id: $conv, workspace: $ws, stop_cause: $cause, prompt: .conversation.userPrompt}' \
  >> "$LOG_FILE"

exit 0
