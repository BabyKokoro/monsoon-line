#!/bin/sh
# Every check that must pass before a merge.
set -e
cd "$(dirname "$0")"
python3 build_items.py
python3 build_progression.py
python3 build_items.py > /dev/null
python3 build_range.py
python3 build_docs.py
python3 build_game_data.py
python3 ballistics.py
python3 parity_cases.py > cases.tmp.json
node test_range_parity.js < cases.tmp.json
rm -f cases.tmp.json
cd ..
python3 tools/characters/library.py check
node tools/web/test_limit.js
git diff --exit-code -- data/items.json data/progression.json tools/range/weapons.js docs/Economy.md game/data game/tests/ballistics_cases.json || { echo "FAIL generated data is not committed"; exit 1; }
echo "ALL CHECKS PASSED"
