#!/bin/bash
# Runs the code blocks of the guide in MAINTENANCE.md as written, then carries over real commits.
# usage: guide-try.sh <pyenv checkout with the guide>
set -u
src=$(cd "$1" && pwd); here=$(cd "$(dirname "$0")" && pwd); w=$(mktemp -d); cd "$w"
echo "R system: $(uname -sr), bash $BASH_VERSION, $(git --version)"
sed --version 2>/dev/null | head -1 | sed 's/^/R sed: /' || true
git clone -q "$src" c && cd c || exit 1
git config user.name tester; git config user.email tester@example.com
awk '/^Carrying over changes/{on=1} on && /^ *```bash$/{n++; p=1; next} on && /^ *```$/{p=0; next} p{sub(/^  /,""); print > ("'"$w"'/block" n ".sh")}' MAINTENANCE.md
ls "$w" | tr '\n' ' ' | sed 's/^/R blocks: /'; echo
tags=$(git tag | wc -l | tr -d ' '); . "$w/block1.sh" 2>&1 | grep -v 'new branch\|^From\|^Fetching\|^ \* ' ; git remote | tr '\n' ' ' | sed 's/^/R remotes: /'; echo
echo "R tags before and after adding the repositories: $tags $(git tag | wc -l | tr -d ' ')"
n=0; while IFS= read -r line; do n=$((n+1)); eval "$line" > "$w/log$n" 2>&1; echo "R log command $n: exit $?, $(grep -c '^commit ' "$w/log$n") commits"; done < "$w/block2.sh"
. "$w/block3.sh"; type carry_over >/dev/null && echo "R function defined"
clean() { [ -z "$(git status --porcelain)" ] && echo clean || { echo "NOT CLEAN:"; git status --porcelain | head -5; }; }
for c in "rbenv 8bc71e91" "rbenv 592fe6a0" "ruby-build 91c95bbf"; do
  carry_over $c > "$w/out" 2>&1; echo "R $c: exit $?, $(clean); $(git log -1 --format='%an: %s')"
  git show --format= --stat | sed 's/^/R   /'; git show --format= | grep -c 'rbenv\|ruby' | sed 's/^/R   lines that still say rbenv or ruby: /'
done
before=$(git rev-parse HEAD)
carry_over ruby-build 81eed6c4 > "$w/out" 2>&1; echo "R ruby-build 81eed6c4 (doesn't fit): exit $?, rejects: $(find . -name '*.rej' | tr '\n' ' ')"
git am --abort; git checkout -q .; git clean -fq '*.rej'
[ "$(git rev-parse HEAD)" = "$before" ] && echo "R after skipping it: same commit, $(clean)"
carry_over rbenv dd86f543 > "$w/out" 2>&1; echo "R rbenv dd86f543: exit $?, rejects: $(find . -name '*.rej' | tr '\n' ' ')"; git am --abort 2>/dev/null; git checkout -q .; git clean -fq '*.rej'; echo "R $(clean)"
carry_over rbenv c335ab83d > "$w/out" 2>&1; echo "R rbenv c335ab83d: exit $?, rejects: $(find . -name '*.rej' | tr '\n' ' ')"
echo "R its message:"; { git log -1 --format=%B; cat .git/rebase-apply/msg 2>/dev/null; } | grep '#[0-9]' | sed 's/^/R   /'
git am --abort 2>/dev/null; git checkout -q .; git clean -fq '*.rej'; echo "R $(clean)"
