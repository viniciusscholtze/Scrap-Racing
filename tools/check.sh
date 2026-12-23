#!/usr/bin/env bash
# Verificações que não precisam do Studio. Uso (Git Bash, na raiz): bash tools/check.sh
set -euo pipefail
cd "$(dirname "$0")/.."
.tools/lune/lune.exe run tools/build-test
.tools/luau-lsp/luau-lsp.exe analyze --platform=roblox --sourcemap=build/sourcemap.json \
	--definitions=.tools/types/globalTypes.d.luau src &
types=$!
.tools/lune/lune.exe run tests/unit
wait "$types"
echo "tipos: ok"
