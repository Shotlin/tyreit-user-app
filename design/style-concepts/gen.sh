#!/usr/bin/env bash
# gen.sh <name> <size> [ref.png ...]  -> builds prompt from prompts/_base.txt + prompts/<name>.txt, uses Codex bridge pinned to gpt-6.1-terra
set -euo pipefail
cd "$(dirname "$0")"; n="$1"; s="$2"; shift 2
export CODEX_IMAGE_MODEL=gpt-6.1-terra GPT_BRIDGE_MODEL=gpt-6.1-terra
B=~/.claude/skills/gpt-image-bridge/bin
case "$n" in asset-*|tyre-*) p="$(cat prompts/$n.txt)"; o="$PWD/assets/$n.png";; *) p="$(cat prompts/_base.txt prompts/$n.txt)"; o="$PWD/mockups/$n.png";; esac
if [ $# -gt 0 ]; then a=(); for r in "$@"; do a+=(--ref "$r"); done; "$B/gpt-image-ref" "$p" "$o" "${a[@]}" --size "$s"; else "$B/gpt-image-2" "$p" "$o" --size "$s"; fi
