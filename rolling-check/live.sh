#!/usr/bin/env bash
# live.sh <client…>: miniforge3-latest and miniconda3-latest from their real servers: first with an empty cache, then again
W=$(mktemp -d); export PYTHON_BUILD_SKIP_MIRROR=1 TMPDIR=$W; D=$(dirname "$0")/../plugins/python-build/share/python-build
rx() { netstat -ibn | awk '$3 ~ /Link/ && $1 !~ /^lo/ {s+=$7} END {print int(s/1024)}'; }
for c in "$@"; do export PYTHON_BUILD_HTTP_CLIENT=$c PYTHON_BUILD_CACHE_PATH=$W/cache-$c; mkdir "$PYTHON_BUILD_CACHE_PATH"
  for d in miniforge3-latest miniconda3-latest; do sed -E 's/"miniconda" verify_py3_latest/copy/' "$D/$d" > "$W/$d"
    for n in "empty cache" "second time"; do rm -rf "$W/prefix"; before=$(rx)
      bash "$PB" "$W/$d" "$W/prefix" > "$W/out" 2>&1; rc=$?; f=$(basename "$W"/prefix/*.sh)
      echo "$c, $d, $n: exit $rc, $(( $(rx) - before )) kB received, $f $(wc -c < "$W/prefix/$f") bytes, same as in the cache: $(cmp "$W/prefix/$f" "$PYTHON_BUILD_CACHE_PATH/$f" && echo yes), from $(date -u -r "$PYTHON_BUILD_CACHE_PATH/$f" +%F)"
      [ $rc = 0 ] || tail -5 "$W/out"; done; done; done
