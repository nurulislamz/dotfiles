#!/bin/sh
direction=$1 key=$2
step=${HERDR_SCROLL_LINES:-2}
herdr=${HERDR_BIN_PATH:-herdr}
pane=${HERDR_ACTIVE_PANE_ID:-$HERDR_PANE_ID}
sock=${HERDR_SOCKET_PATH:-$HOME/.config/herdr/herdr.sock}

set -- $("$herdr" pane get "$pane" | jq -r '.result.pane.scroll | "\(.offset_from_bottom) \(.max_offset_from_bottom)"')
offset=$1 limit=$2
[ -n "$limit" ] || exit 1

if [ "$limit" -eq 0 ]; then
    "$herdr" pane send-keys "$pane" "$key"
    exit
fi

if [ "$direction" = up ]; then
    target=$((offset + step))
    [ "$target" -le "$limit" ] || target=$limit
else
    target=$((offset - step))
    [ "$target" -ge 0 ] || target=0
fi

[ "$target" -eq "$offset" ] ||
    printf '{"id":"scroll","method":"pane.scroll","params":{"pane_id":"%s","offset_from_bottom":%s}}\n' "$pane" "$target" |
    timeout 2 nc -U "$sock" >/dev/null
