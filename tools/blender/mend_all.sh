#!/bin/sh
# Mends the arms of all four characters of the game again, from the files they were made of, with their far copies.
set -e
cd "$(dirname "$0")" && . ../dev/env.sh; A=../../game/assets; C=../../characters
cp $C/elias_marlow/char_reef.glb $C/luo_tieshan/char_ember.glb $A/starters/; cp $C/reid_hollis_2/char_reef.glb $C/wei_zhentao_2/char_ember.glb $A/
for c in starters/char_reef starters/char_ember char_reef char_ember; do
	python3 mend_arms.py $c; python3 far_model.py $c 2>&1 | grep '^OK'; python3 add_rest.py ${c}_far > /dev/null; python3 mend_arms.py ${c}_far
done
