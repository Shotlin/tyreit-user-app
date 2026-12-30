#!/bin/sh
# sh debug.sh <small|phone|desktop|calm> : every route in debug mode, prints one line per different problem
export PATH="/c/Tools/flutter/bin:$PATH"; cd "$(dirname "$0")/.."
timeout ${2:-110} flutter test test/screens_test.dart --no-pub --dart-define=PART=$1 -r expanded > /tmp/dbg-$1.log 2>&1
tail -1 /tmp/dbg-$1.log | cut -c1-120
grep -oE ": (small|phone|desktop|calm) \S+ \[E\]" /tmp/dbg-$1.log | sort -u | tr '\n' ' '; echo
grep '^BAD' /tmp/dbg-$1.log | cut -c1-700 | sort | uniq -c | sort -rn | head -${3:-25}
grep MISSING /tmp/dbg-$1.log > /tmp/missing-$1.txt
