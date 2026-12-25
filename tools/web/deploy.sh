#!/bin/sh
# Puts build/web on the gh-pages branch as a single commit, so the repository does not grow with every release.
set -e
cd "$(dirname "$0")/../.."
test -f build/web/index.html || { echo "Run tools/web/build.sh first"; exit 1; }
from=$(git rev-parse --short HEAD); url=$(git remote get-url origin); tmp=$(mktemp -d)
cp -r build/web/. "$tmp"; cp -r licenses "$tmp/licenses"; touch "$tmp/.nojekyll"
name=$(git config user.name); mail=$(git config user.email)
cd "$tmp" && git init -q -b gh-pages && git config user.name "$name" && git config user.email "$mail" && git add -A && git commit -qm "deploy: web build from $from" && git push -qf "$url" gh-pages
rm -rf "$tmp"; echo "DEPLOYED $from"
