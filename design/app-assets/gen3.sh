#!/usr/bin/env bash
# usage: gen3.sh <parallel> name:WxH[:ref1,ref2] ...  (refs are names in raw/)
cd "$(dirname "$0")"; P=$1; shift; mkdir -p raw log
one(){ IFS=: read -r n s r <<<"$1"; a=(); for x in ${r//,/ }; do a+=(--ref "$PWD/raw/$x.png"); done
 b=gpt-image-ref; [ -z "$r" ] && b=gpt-image-2
 for try in 1 2; do
  timeout 590 ~/.claude/skills/gpt-image-bridge/bin/$b "$(cat prompts/$n.txt)" "$PWD/raw/$n.png" --size $s "${a[@]}" >log/$n.log 2>&1 && { echo "ok $n"; return; }
 done; echo "FAIL $n: $(tail -2 log/$n.log|tr '\n' ' ')"; }
export -f one; printf '%s\n' "$@" | xargs -P $P -I{} bash -c 'one {}'
