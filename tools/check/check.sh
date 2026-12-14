#!/usr/bin/env bash
# One command for every static check (repo root): bash tools/check/check.sh
# 1. Selene: undefined names, bad std use. 2. luau-lsp: only unknown globals and syntax errors (the rest is type noise
# in this untyped codebase). 3. Lune: the pure rule modules' own test() functions.
set -u
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/../.."
status=0
[ -f roblox.yml ] || selene generate-roblox-std >/dev/null
echo "== selene"; selene src --display-style quiet | grep -E "error\[|parse error" | grep -v "src[\\/]ServerStorage" ; selene src --display-style quiet >/dev/null 2>&1
echo "== luau-lsp"
rojo sourcemap default.project.json -o sourcemap.json >/dev/null
[ -f tools/check/globalTypes.d.luau ] || curl -sSfL -o tools/check/globalTypes.d.luau https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau
hits=$(luau-lsp analyze --sourcemap=sourcemap.json --definitions=tools/check/globalTypes.d.luau src 2>&1 | grep -E "SyntaxError|Unknown global" | grep -v "ServerStorage")
if [ -n "$hits" ]; then echo "$hits"; status=1; else echo "no unknown globals or syntax errors"; fi
echo "== lune rules"; lune run tools/check/rules || status=1
exit $status
