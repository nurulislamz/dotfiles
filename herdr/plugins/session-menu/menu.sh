#!/usr/bin/env bash
set -euo pipefail

herdr=${HERDR_BIN_PATH:-herdr}
ctx=${HERDR_PLUGIN_CONTEXT_JSON:-{\}}
pane=$(printf '%s' "$ctx" | jq -r '.focused_pane_id // empty')
cwd=$(printf '%s' "$ctx" | jq -r '.focused_pane_cwd // empty')
[ -n "$pane" ] || pane=${HERDR_ACTIVE_PANE_ID:-${HERDR_PANE_ID:-}}
[ -n "$cwd" ] || cwd=$HOME

dir=$(
    folder=$'\uf07b' folder_open=$'\uf07c'
    {
        printf '%s\t%s  %s\n' "$cwd" "$folder" "$cwd"
        "$herdr" pane list |
            jq -r '.result.panes[].cwd // empty' |
            awk -v cur="$cwd" -v icon="$folder_open" 'NF && $0 != cur && !seen[$0]++ { print $0 "\t" icon "  " $0 }'
    } |
        fzf --height=100% --reverse --select-1 --exit-0 --with-nth=2.. --accept-nth=1 \
            --header='  dir for the new session   esc = cancel' \
            --prompt='dir> ' --bind 'j:down,k:up'
) || exit 0
[ -n "$dir" ] || exit 0

list=$(mktemp)
trap 'rm -f "$list"' EXIT

for kind in claude codex cursor agy gemini opencode omp hermes shell; do
    [ "$kind" = shell ] || command -v "$kind" >/dev/null 2>&1 || continue
    case $kind in
    claude) icon=$'\uf06a9' ;;
    codex) icon=$'\uf0c3' ;;
    cursor) icon=$'\uf121' ;;
    agy) icon=$'\uf0e7' ;;
    gemini) icon=$'\uf219' ;;
    opencode) icon=$'\ue795' ;;
    omp) icon=$'\uf1b2' ;;
    hermes) icon=$'\uf0d1' ;;
    shell) icon=$'\uf120' ;;
    esac
    printf '%s\t%s  %s\n' "$kind" "$icon" "$kind"
done > "$list"

if command -v agy-box >/dev/null 2>&1; then
    for b in "$HOME/.agy-containers"/*; do
        [ -d "$b" ] || continue
        name=$(basename "$b")
        printf 'agy-box %s\t%s  agy-box %s\n' "$name" $'\uf0e7' "$name"
    done
fi >> "$list"

if command -v codex-box >/dev/null 2>&1; then
    for b in "$HOME/.codex-containers"/*; do
        [ -d "$b" ] || continue
        name=$(basename "$b")
        printf 'codex-box %s\t%s  codex-box %s\n' "$name" $'\uf0c3' "$name"
    done
fi >> "$list"

box_runner=""
if command -v cursor-box >/dev/null 2>&1; then
    box_runner="cursor-box"
elif command -v agent-box >/dev/null 2>&1; then
    box_runner="agent-box"
fi
if [ -n "$box_runner" ]; then
    for b in "$HOME/.agent-containers"/*; do
        [ -d "$b" ] || continue
        name=$(basename "$b")
        printf '%s %s\t%s  %s %s\n' "$box_runner" "$name" $'\uf121' "$box_runner" "$name"
    done
fi >> "$list"

picked=$(
    fzf --height=100% --reverse --with-nth=2.. --accept-nth=1 \
        --expect=ctrl-t,ctrl-v,ctrl-s \
        --header='  enter new space   ctrl-t new tab   ctrl-v split right   ctrl-s split down' \
        --prompt='start> ' --bind 'j:down,k:up' < "$list"
) || exit 0

key=$(printf '%s\n' "$picked" | sed -n 1p)
kind=$(printf '%s\n' "$picked" | sed -n 2p)
[ -n "$kind" ] || exit 0

label=$(basename "$dir")

case $key in
ctrl-t) out=$("$herdr" tab create --cwd "$dir" --focus); target=$(printf '%s' "$out" | jq -r '.result.root_pane.pane_id') ;;
ctrl-v) out=$("$herdr" pane split --pane "$pane" --direction right --cwd "$dir" --focus); target=$(printf '%s' "$out" | jq -r '.result.pane.pane_id') ;;
ctrl-s) out=$("$herdr" pane split --pane "$pane" --direction down --cwd "$dir" --focus); target=$(printf '%s' "$out" | jq -r '.result.pane.pane_id') ;;
*) out=$("$herdr" workspace create --cwd "$dir" --label "$label" --focus); target=$(printf '%s' "$out" | jq -r '.result.root_pane.pane_id') ;;
esac

[ -n "$target" ] && [ "$target" != null ] || exit 1
[ "$kind" = shell ] && exit 0

if [[ "$kind" == *" "* ]]; then
    "$herdr" pane wait-output --match "❯" "$target" --timeout 2000 >/dev/null 2>&1 || sleep 0.5
    "$herdr" pane run "$target" "$kind" >/dev/null 2>&1 || true
else
    name=$kind
    n=2
    while "$herdr" agent get "$name" >/dev/null 2>&1; do
        name="$kind-$n"
        n=$((n + 1))
    done

    "$herdr" agent start "$name" --kind "$kind" --pane "$target" >/dev/null 2>&1 || true
fi
