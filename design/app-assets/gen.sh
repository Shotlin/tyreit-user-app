#!/usr/bin/env bash
# usage: gen.sh <parallel> name[:size] ...   prompt = prompts/<name>.txt, output = raw/<name>.png
cd "$(dirname "$0")"; P=$1; shift; mkdir -p raw log
one(){ n=${1%%:*}; s=${1#*:}; [ "$s" = "$1" ] && s=1024x1024
 for try in 1 2; do
  timeout 560 ~/.claude/skills/gpt-image-bridge/bin/gpt-image-2 "$(cat prompts/$n.txt)" "$PWD/raw/$n.png" --size $s >log/$n.log 2>&1 && { echo "ok $n"; return; }
 done; echo "FAIL $n: $(tail -2 log/$n.log|tr '\n' ' ')"; }
export -f one; printf '%s\n' "$@" | xargs -P $P -I{} bash -c 'one {}'
