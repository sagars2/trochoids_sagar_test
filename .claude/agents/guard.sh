#!/usr/bin/env bash
# PreToolUse guard for pipeline agents: only ship.sh may publish.
# Catches mistakes; it is not a sandbox.
cmd=$(jq -r '.tool_input.command // empty') || { echo "guard: unreadable input" >&2; exit 2; }
if grep -Eq '(^|[^[:alnum:]_-])(git[^;&|]*[[:space:]]push|gh[[:space:]]+(pr|api|repo|release))([^[:alnum:]_-]|$)' <<<"$cmd"; then
  echo "Blocked: publishing goes through tools/dev/ship.sh only" >&2; exit 2
fi
if [ "${1:-}" != ship ] && grep -q 'ship\.sh' <<<"$cmd"; then
  echo "Blocked: only the shipper agent runs ship.sh" >&2; exit 2
fi
