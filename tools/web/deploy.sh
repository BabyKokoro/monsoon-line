#!/bin/sh
# Puts build/web on the gh-pages branch as a single commit, so the repository does not grow with every release.
# Usage: sh tools/web/deploy.sh          the real game
#        sh tools/web/deploy.sh test     the trial version, in the folder test/ next to it
set -e
cd "$(dirname "$0")/../.."
test -f build/web/index.html || { echo "Run tools/web/build.sh first"; exit 1; }
name=$(grep -o "NAME = '[a-z-]*'" build/web/index.service.worker.js | cut -d"'" -f2)
want=monsoon-line; [ "$1" = test ] && want=monsoon-line-test
[ "$name" = "$want" ] || { echo "build/web holds $name, not $want"; exit 1; }
from=$(git rev-parse --short HEAD); url=$(git remote get-url origin); tmp=$(mktemp -d)
who=$(git config user.name || echo monsoon-line); mail=$(git config user.email || echo deploy@users.noreply.github.com)
git clone -q --depth 1 -b gh-pages "$url" "$tmp/old"
mkdir "$tmp/new"
if [ "$1" = test ]; then
	cp -r "$tmp/old/." "$tmp/new"; rm -rf "$tmp/new/.git" "$tmp/new/test"; mkdir "$tmp/new/test"; to="$tmp/new/test"
else
	[ -d "$tmp/old/test" ] && cp -r "$tmp/old/test" "$tmp/new/test"; to="$tmp/new"
fi
cp -r build/web/. "$to"; cp -r licenses "$to/licenses"; touch "$tmp/new/.nojekyll"
(cd "$tmp/new" && git init -q -b gh-pages && git config user.name "$who" && git config user.email "$mail" && git add -A && git commit -qm "deploy: $want from $from")
[ -n "$DRY" ] && { ls "$tmp/new" "$tmp/new/test"; rm -rf "$tmp"; exit 0; }
(cd "$tmp/new" && git push -qf "${PUSH_URL:-$url}" gh-pages)
rm -rf "$tmp"; echo "DEPLOYED $want from $from"
