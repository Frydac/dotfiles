#!/usr/bin/env bash
# Desktop notification for Rovo Dev event hooks.
# Usage: notify.sh <body> [urgency]
#
# Preferred path: send a kitty OSC 99 notification through the terminal, the
# same way Claude Code / Codex do. kitty shows it, and clicking it makes kitty
# activate its own window, which awesome marks urgent (tag lights up in the
# wibar) when it sits on another tag.
#
# Fallback (no terminal reachable): notify-send with a click action that asks
# the WM to activate the terminal's X11 window via xdotool.
body=${1:-Rovo Dev needs attention}
urgency=${2:-normal}
title="Rovo Dev"

if [ -n "$KITTY_WINDOW_ID" ] && { : >/dev/tty; } 2>/dev/null; then
    case $urgency in critical) u=2 ;; low) u=0 ;; *) u=1 ;; esac
    id="rovodev-$$"
    printf '\e]99;i=%s:d=0:u=%s:a=focus;%s\e\\\e]99;i=%s:d=1:p=body;%s\e\\' \
        "$id" "$u" "$title" "$id" "$body" >/dev/tty
    exit 0
fi

win=${WINDOWID:-}
(
    action=$(notify-send --app-name="$title" --urgency="$urgency" \
        --action=default=Focus --wait "$title" "$body")
    if [ "$action" = default ] && [ -n "$win" ]; then
        xdotool windowactivate "$win"
    fi
) >/dev/null 2>&1 </dev/null &
disown
