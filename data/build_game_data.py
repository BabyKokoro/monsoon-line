"""Copies the generated data and the shooting test cases into the Godot project."""
import json,pathlib,shutil,subprocess,sys
R=pathlib.Path(__file__).parents[1]
for n in('items.json','progression.json'): shutil.copy(R/'data'/n,R/'game/data'/n)
c=json.loads(subprocess.run([sys.executable,'parity_cases.py'],cwd=R/'data',capture_output=True,text=True,check=True).stdout)
(R/'game/tests/ballistics_cases.json').write_text(json.dumps([dict(x,w=x['w']['id']) for x in c][::4]))
