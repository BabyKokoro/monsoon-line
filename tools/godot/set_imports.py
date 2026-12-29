"""Sets how Godot stores each picture. Run after adding or replacing files in game/assets, then import again."""
import glob, pathlib, re
ROOT = pathlib.Path(__file__).resolve().parents[2] / 'game/assets'
# map_light and sky stay whole: the better block format (BC7) made a picture 4 to 5 times slower wherever no graphics card unpacks it.
EXACT = {'map_light'}                        # read back by the game
SMOOTH = {'marks', 'puff', 'sky'}            # soft gradients, which block compression would break up
for f in sorted(glob.glob(str(ROOT / '*.import')) + glob.glob(str(ROOT / 'starters/*.import')) + glob.glob(str(ROOT.parent / 'trial/people/*.import'))):
    name = pathlib.Path(f).name
    if not re.search(r'\.(png|jpg)\.import$', name):
        continue
    key = name.split('.')[0]
    mode, mips = (0, 'false') if key in EXACT else (0, 'true') if key in SMOOTH else (2, 'true')
    t = open(f).read()
    if key.endswith('_normal'):
        t = re.sub(r'compress/normal_map=\d', 'compress/normal_map=1', t)
        t = re.sub(r'process/size_limit=\d+', 'process/size_limit=1024', t)   # keeps the download small
    if re.match(r'view_(knife|grenade|smoke|flash|decoy)_', key):   # small things in the hand
        t = re.sub(r'process/size_limit=\d+', 'process/size_limit=%d' % (1024 if key.endswith('_colour') else 512), t)
    t = re.sub(r'compress/high_quality=\w+', 'compress/high_quality=false', t)
    t = re.sub(r'compress/mode=\d', f'compress/mode={mode}', t)
    t = re.sub(r'mipmaps/generate=\w+', f'mipmaps/generate={mips}', t)
    t = re.sub(r'detect_3d/compress_to=\d', 'detect_3d/compress_to=0', t)
    open(f, 'w').write(t)
print('IMPORT SETTINGS OK')
