#!/usr/bin/env bash
set -eu
root=$PWD
sandbox=$(mktemp -d)
export HOME="$sandbox/Home Space"
export SSH_CONNECTION='192.0.2.1 22 192.0.2.2 22'
mkdir -p "$HOME" "$sandbox/Work Space"
cd "$sandbox/Work Space"
vim --version | head -4
for colors in '' truecolor; do
  export COLORTERM="$colors"
  vim -Nu "$root/.vimrc" -i NONE -es -V1 -S "$root/tests/portable.vim" || {
    cat errors.txt || true
    exit 1
  }
  grep -q passed result.txt
  : >result.txt
done
mkdir -p "$HOME/.vim"
cp "$root/.vimrc" "$HOME/.vim/corporate-safe.vim"
vim -Nu "$root/docs/starter.vim" -i NONE -es -V1 -S "$root/tests/starter.vim"
grep -q passed starter.txt

mkdir "$sandbox/Discovery"
cd "$sandbox/Discovery"
if [[ "${CS_PLATFORM:-}" != git-bash ]]; then ln -s . loop; fi
vim -Nu "$root/.vimrc" -i NONE -es -V1 -S "$root/tests/discovery.vim" || {
  cat errors.txt || true
  exit 1
}
grep -q passed discovery.txt

mkdir "$sandbox/Explore"
cd "$sandbox/Explore"
vim -Nu "$root/.vimrc" -i NONE -es -V1 -S "$root/tests/explore.vim" || {
  cat errors.txt || true
  exit 1
}
grep -q passed explored.txt
