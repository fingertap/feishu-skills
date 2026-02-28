#!/usr/bin/env bash
# Common helpers for message scripts: alias resolution and ID type detection.

# Resolve a contact alias from contacts.conf, or return the input as-is if it's already an ID.
# Usage: resolved_id=$(resolve_alias "$input" "$contacts_file")
resolve_alias() {
  local input="$1"
  local contacts_file="${2:-}"
  # Already an ID format — return directly
  if [[ "$input" == oc_* || "$input" == ou_* || "$input" == on_* || "$input" == *@* ]]; then
    echo "$input"
    return
  fi
  # Look up alias in contacts file
  if [[ -n "$contacts_file" && -f "$contacts_file" ]]; then
    local resolved
    resolved=$(awk -F= -v key="$input" '$1 == key {print $2; exit}' "$contacts_file")
    if [[ -n "$resolved" ]]; then
      echo "$resolved"
      return
    fi
  fi
  # Not found — return original
  echo "$input"
}

# Auto-detect receiver_id_type from ID prefix.
# Usage: id_type=$(detect_id_type "$receiver_id")
detect_id_type() {
  local id="$1"
  case "$id" in
    oc_*) echo "chat_id" ;;
    ou_*) echo "open_id" ;;
    on_*) echo "union_id" ;;
    *@*)  echo "email" ;;
    *)    echo "user_id" ;;
  esac
}
