#!/bin/bash
# All tests. The first two need nothing from Maschine. With an export of Maschine's resources (Settings > SYSTEM >
# ADVANCED > Custom Resources > EXPORT) and a checkout of nightjar-network-audio, the third boots Maschine's real
# controller script against stand-ins, optionally with the scripts of another mod:
#   test/run.sh [<Built-in/version> <nightjar-network-audio> [<Custom/version> of another mod]]
set -e
cd "$(dirname "$0")/.."
for lua in lua5.4 luajit; do
    if command -v $lua >/dev/null; then $lua test/loader_test.lua; fi
done
python3 -m unittest discover -s test
if [ $# -gt 1 ]; then
    out=$(mktemp -d)
    python3 mods/nightjar-panel/build.py "$2" "$1" "$out/nightjar-panel"
    python3 modtool.py install "$out/Custom/test" --builtin "$1" \
        "$out/nightjar-panel" mods/compat-panelpage test/mods/demo-lfo test/mods/demo-rival test/mods/demo-broken test/mods/demo-halfway
    lua5.4 test/behave.lua "$1" ${3:+"$3"} "$out/Custom/test"
    rm -r "$out"
fi
