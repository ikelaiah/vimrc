set -e
root=$PWD
mkdir -p build-temp
cd "$(mktemp -d "$root/build-temp/analysis.XXXXXX")"
HOME=$PWD vim -Nu "$root/.vimrc" -es -i NONE -V1 -S "$root/tests/symbols.vim"
grep -qx passed symbols.ok
cd "$(mktemp -d "$root/build-temp/impact.XXXXXX")"
HOME=$PWD vim -Nu "$root/.vimrc" -es -i NONE -V1 -S "$root/tests/impact.vim"
grep -qx passed impact.ok
