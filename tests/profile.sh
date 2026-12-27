#!/usr/bin/env bash
# Run from the checkout root. Retain logs outside the source tree.
set -eu
HOME="$(mktemp -d)"
export HOME
mkdir "$HOME/samples"
for i in {1..100}; do cp demo/example.py "$HOME/samples/$i.py"; done
echo "Startup timing and samples in $HOME"
vim --startuptime "$HOME/startup.log" -Nu .vimrc -i NONE -es +'qa!'
time vim -Nu .vimrc -es -i NONE \
  +'let g:corporate_safe_legacy_glob = $HOME . "/samples/*.py"' \
  +'CorporateSafeDefinitions calculate_total' \
  +'if len(getqflist()) != 100 | cquit | endif' +'qa!'
