#!/bin/sh
# Publish a verified merge commit with its standalone file and offline bundle.
set -eu
cd "$(dirname "$0")/.."
version=$(cat VERSION)
sha=$(git rev-parse HEAD)
if [ -n "$(git status --porcelain)" ]; then
    echo 'Publish from a clean checkout.' >&2
    exit 1
fi
if [ "$sha" != "$(git rev-parse origin/main)" ]; then
    echo 'Fetch origin and check out the tested main commit.' >&2
    exit 1
fi
scripts/build.sh --check --package
python3 scripts/docs.py
(cd dist && sha256sum --check SHA256SUMS)
awk -v heading="[$version]" '/^## \[/ {if (active) exit; active=($2==heading); next} active' CHANGELOG.md >dist/notes.md
test -s dist/notes.md
gh release create "v$version" --target "$sha" --title "v$version — $1" \
    --notes-file dist/notes.md dist/corporate-safe.vimrc dist/starter.vim \
    "dist/corporate-safe-vim-$version.zip" "dist/corporate-safe-vim-docs-$version.zip" dist/SHA256SUMS
