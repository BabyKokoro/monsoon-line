"""Copies the weapons used by the recoil range from items.json."""
import json,pathlib
R=pathlib.Path(__file__).parents[1]; D=json.loads((R/'data/items.json').read_text()); K='id name class magazine rpm damage head reload recoil_up recoil_side settle_shots spread_ads spread_hip spread_move bloom recovery range_near range_far damage_far pellets'.split()
W=[{k:w[k] for k in K} for i in('ironhorn','swiftlet','heron') for w in D['weapons'] if w['id']==i]
(R/'tools/range/weapons.js').write_text('// Generated from data/items.json by data/build_range.py\nconst WEAPONS='+json.dumps(W,indent=1)+';\n')
