#!/bin/sh
# Sube build/web a la rama gh-pages, que es lo que muestra https://ilancueto.github.io/zurdazo/
# Antes: sh herramientas/web.sh
set -e
cd "$(dirname "$0")/.."
test -f build/web/index.wasm
D=$(mktemp -d)
trap 'git worktree remove --force "$D/sitio" 2>/dev/null; git branch -qD sitio-nuevo 2>/dev/null; rmdir "$D"' EXIT
if git fetch -q origin gh-pages 2>/dev/null; then
	git worktree add -q --detach "$D/sitio" FETCH_HEAD
else
	git worktree add -q --detach "$D/sitio"
	git -C "$D/sitio" checkout -q --orphan sitio-nuevo
fi
git -C "$D/sitio" rm -rfq --ignore-unmatch .
cp build/web/* LICENSE README.md arte/OFL-*.txt "$D/sitio/"
touch "$D/sitio/.nojekyll"
git -C "$D/sitio" add -A
git -C "$D/sitio" commit -q -m "${1:-Versión web de $(git rev-parse --short HEAD)}"
git -C "$D/sitio" push origin HEAD:refs/heads/gh-pages
