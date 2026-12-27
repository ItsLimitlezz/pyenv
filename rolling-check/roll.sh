#!/usr/bin/env bash
# roll.sh <client…>: every situation with a real server. Prints one line per check, "BAD" if it isn't as expected
W=$(mktemp -d); PY=$(command -v python3 || command -v python); mkdir -p $W/www $W/cache; LOG=$W/log; : > $LOG
$PY "$(dirname "$0")/server.py" $W/www $LOG & S=$!; trap 'kill $S' EXIT; for i in $(seq 60); do (: < /dev/tcp/127.0.0.1/8000) 2>/dev/null && break; sleep 1; done
export PYTHON_BUILD_SKIP_MIRROR=1 TMPDIR=$W PYTHON_BUILD_CURL_OPTS="--retry 0" PYTHON_BUILD_ARIA2_OPTS="--max-tries=1" PYTHON_BUILD_WGET_OPTS="--tries=1"
F=script-latest.sh; bad=0
serve() { { echo "echo $1"; head -c 20000 /dev/zero | tr '\0' '#'; echo; } > $W/www/$F; at "$2" $W/www/$F; }
at() { TZ=UTC touch -t "$(echo "$1" | sed -E 's/^([0-9]+)-([0-9]+)-([0-9]+)T([0-9]+):([0-9]+):([0-9]+).*/\1\2\3\4\5.\6/')" "$2"; } # GNU and BSD
content() { [ -e "$1" ] && head -1 "$1" | cut -d' ' -f2 || echo none; }
mt() { [ -e "$1" ] && date -u -r "$1" +%Y-%m-%dT%H:%M:%S || echo none; }
run() { : > $LOG; rm -rf $W/prefix; [ -n "$NAME" ] || NAME=script-latest
  printf '%s\ninstall_script "%s" "http://127.0.0.1:8000/%s/%s" copy\n' "$DECL" "$NAME" "$KIND" "$F" > $W/def
  if $PB $W/def $W/prefix > $W/out 2>&1; then rc=0; else rc=1; fi; got=$(content $W/prefix/$NAME.sh); cached=$(content $PYTHON_BUILD_CACHE_PATH/$NAME.sh); sent=$(awk '{s+=$3} END {print s+0}' $LOG); how=$(awk '{printf "%s%s", $1, $2 " "}' $LOG); }
want() { # name, rc, installed, cached, [time of the cached file], [max bytes]
  local ok=ok t=$(mt $PYTHON_BUILD_CACHE_PATH/$NAME.sh); [ "$rc $got $cached" = "$2 $3 $4" ] || ok=BAD; [ -z "$5" ] || [ "$t" = "$5" ] || ok=BAD; [ -z "$6" ] || [ "$sent" -le "$6" ] || ok=BAD
  [ $ok = ok ] || { bad=$((bad+1)); echo "   requests: $(tr '\n' '|' < $LOG)"; sed 's/^/   out: /' $W/out | cut -c1-170 | tail -12; ls -t $W/python-build.*.log 2>/dev/null | head -1 | xargs -r tail -n 8 | sed 's/^/   log: /' | cut -c1-170; }; [ $ok = ok ] && [ -z "$V" ] || printf '%-4s %-7s %-7s %-46s rc=%s installed=%s cached=%s %s sent=%s [%s]\n' $ok $PYTHON_BUILD_HTTP_CLIENT $KIND "$1" $rc $got $cached $t $sent "$how"; }
n=0
for c in "$@"; do export PYTHON_BUILD_HTTP_CLIENT=$c; for KIND in ok redir nolm ignore; do
  DECL="export PYTHON_BUILD_ROLLING_RELEASE=1"; NAME=; export PYTHON_BUILD_CACHE_PATH=$W/cache; C=$W/cache/$F; rm -rf $W/cache; mkdir $W/cache
  T1=2026-01-01T00:00:00 T2=2026-02-02T00:00:00; [ $KIND = nolm ] && E1= E2= || E1=$T1 E2=$T2; [ $c = busybox ] && E1= E2=
  nothing=0; case $c$KIND in *nolm|aria2cignore|curlignore|wgetignore|busybox*) nothing=;; esac; case $BB$SNAP in 1) nothing= E1= E2=;; esac
  serve one "$T1 UTC"
  run; want "nothing cached" 0 one one "$E1"
  run; want "cached file is current" 0 one one "$E1" $nothing
  serve two "$T2 UTC"; run; want "newer file on the server" 0 two two "$E2"
  run; want "and again" 0 two two "$E2" $nothing
  printf 'echo old\n' > $C; at "$T1" $C; run; want "old file from elsewhere" 0 two two "$E2"
  cp $W/www/$F $C; run; want "current file put there by hand" 0 two two "" $nothing
  printf 'echo old\n' > $C; at "$T1" $C; NAME=other-name; cp -p $C $W/cache/other-name.sh; run; want "other name than in the address" 0 two two; NAME=
  export PYTHON_BUILD_CACHE_PATH=$W/nowhere; run; want "no cache folder" 0 two none; export PYTHON_BUILD_CACHE_PATH=$W/cache
  printf 'echo old\n' > $C; at "$T1" $C; K=$KIND; KIND=cut; run; want "download breaks off" 1 none old "$T1"
  KIND=missing; mv $W/www/$F $W/www/x; run; want "not on the server anymore" 1 none old "$T1"; mv $W/www/x $W/www/$F
  KIND=$K; run; want "then it works again" 0 two two "$E2"
  DECL="# not declared"; printf 'echo old\n' > $C; at "$T1" $C; run; want "not declared: as before" 0 old old "$T1" 0
  n=$((n+12))
done; done; echo "$n checks, $bad bad"
