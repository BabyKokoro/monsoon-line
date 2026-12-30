"""Speaks the voices of the game: the commentator, and what the fighters say over the radio.
Needs the model once: sh tools/dev/setup.sh voices. Then: python3 tools/audio/build_voices.py
Writes game/assets/voices/*.wav (24 kHz, one channel) and game/data/voices.json, which tells the game what there is."""
import json, os, pathlib, sys
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, resample_poly
HERE = pathlib.Path(__file__).resolve().parents[2]
OUT = HERE / 'game/assets/voices'
WORK = pathlib.Path(os.environ.get('WORK', '/tmp/ml')) / 'voices'
RATE = 24000
ANNOUNCER = 'af_sarah'          # chosen by the owner from four samples
# line: what is said, how firm (0 often, 1 seldom, 2 rare, 3 hardly ever), and how it is written on the screen
SAID = {
 'headshot': ('Headshot!', 0), 'double_kill': ('Double kill!', 0), 'chain_headshot': ('Chain headshot!', 1), 'triple_kill': ('Triple kill!', 1),
 'last_round': ('Last round!', 1), 'long_shot': ('Long shot!', 1), 'revenge': ('Revenge!', 1), 'first_blood': ('First blood!', 1),
 'helmet_protection': ('Helmet protection!', 1), 'chain_killer': ('Chain killer!', 1), 'chain_slugger': ('Chain slugger!', 2), 'chain_stopper': ('Chain stopper!', 2), 'piercing_shot': ('Piercing shot!', 2),
 'mass_kill': ('Mass kill!', 3), 'unstoppable': ('Unstoppable!', 3), 'monsoon': ('Monsoon!', 3)}
# What the fighters say. A place on the map stands in the name of the line.
RADIO = {
 'grenade': ['Grenade out!', 'Fire in the hole!'], 'flash': ['Throwing flashbang!', 'Flashbang out!'], 'smoke': ['Throwing smoke!', 'Smoke grenade out!'], 'decoy': ['Throwing decoy!', 'Decoy grenade out!'],
 'kill': ['Enemy down!', 'Enemy has fallen!', 'Target down!'], 'reload': ['Reloading!', 'Cover me, reloading!'], 'go': ['Go, go, go!'], 'coming': ['On my way!', 'Hold on, coming!'],
 'help_pier': ['Help at the Pier!'], 'help_yard': ['Help at the Yard!'], 'help_warehouse': ['Help at the Warehouse!'], 'help_loft': ['Help at the Loft!'], 'help_ct_base': ['Help at C T Base!'], 'help_t_base': ['Help at T Base!']}
# One voice for each character; the ids are in game/core/people.gd. A woman gets one of af_* or bf_*.
VOICES = {'george': ('bm_george', 'en-gb', 1.04), 'lewis': ('bm_lewis', 'en-gb', 1.04), 'onyx': ('am_onyx', 'en-us', 1.04), 'fenrir': ('am_fenrir', 'en-us', 1.04)}

def band(a, low, high, order=3): return sosfilt(butter(order, [low, high], 'band', fs=RATE, output='sos'), a)
def lift(a, low, high, db):   # makes one range of the voice louder
    return a + band(a, low, high, 1) * (10 ** (db / 20) - 1)
def squeeze(a, level=.14, ratio=4., attack=.004, release=.09):
    env = 0.; gain = np.empty(len(a)); up, down = np.exp(-1 / (attack * RATE)), np.exp(-1 / (release * RATE))
    for i, v in enumerate(np.abs(a)):
        env = v + (env - v) * (up if v > env else down); gain[i] = (level / max(env, level)) ** (1 - 1 / ratio)
    return a * gain
def loud(a, goal):            # the loudest tenth of a second gets this level, and nothing is cut off
    n = RATE // 10; e = max(np.sqrt((a[i:i + n] ** 2).mean()) for i in range(0, max(1, len(a) - n), n // 4))
    a = a * (10 ** (goal / 20) / e); return np.tanh(a * 1.05) * .97 / np.tanh(1.05)
def trim(a):
    on = np.flatnonzero(np.abs(a) > .012 * np.abs(a).max()); return a[max(0, on[0] - 240):on[-1] + 1200]
def pad(a, s): return np.concatenate([a, np.zeros(int(RATE * s))])
def deeper(a, by):            # lower and slower at once, as a bigger voice
    return resample_poly(a, int(round(100 * by)), 100)
def room(a, size, wet, rng):
    n = int(RATE * size); tail = band(rng.standard_normal(n) * np.exp(-np.arange(n) / RATE * 6.9 / size), 250, 5200, 2); tail /= np.sqrt((tail ** 2).sum())
    return pad(a, 0) + np.convolve(a, tail)[:len(a)] * wet
def drum(a, power, rng):      # a low blow under the first syllable
    t = np.arange(int(RATE * .55)) / RATE; f = 38 + 70 * np.exp(-t * 26); blow = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t * 7.5)
    blow += band(rng.standard_normal(len(t)), 500, 3500, 1) * np.exp(-t * 60) * .5; a = a.copy(); n = min(len(a), len(t)); a[:n] += blow[:n] * power; return a

def shifted(a, by):           # another pitch, but just as long
    import subprocess
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-f', 'f32le', '-ar', str(RATE), '-ac', '1', '-i', '-', '-af', f'asetrate={int(RATE * by)},aresample={RATE},atempo={max(.5, 1 / by):.4f}', '-f', 'f32le', '-'], input=a.astype('<f4').tobytes(), capture_output=True, check=True).stdout
    b = np.frombuffer(raw, '<f4').astype(float); return np.pad(b, (0, max(0, len(a) - len(b))))[:len(a)]
def thunder(n, rng):          # far away, and rolling
    t = np.arange(n) / RATE; roll = 1 + .8 * np.interp(t, np.arange(0, t[-1] + .2, .11), rng.random(len(np.arange(0, t[-1] + .2, .11)))); return band(rng.standard_normal(n), 35, 260, 2) * np.minimum(1, t / .05) * np.exp(-t * 1.5) * roll
def colossal(a, storm, rng):
    """The words that hardly anybody ever hears: a voice as wide as the harbour, a blow that starts it, and a long echo."""
    a = trim(a); a = deeper(a, 1.05); a = squeeze(a / np.abs(a).max(), .12, 6.); a = lift(lift(a, 2000, 5200, 7), 150, 330, 5)
    wide = a + .46 * shifted(a, .75) + .24 * shifted(a, .5) + .22 * np.interp(np.arange(len(a)) - RATE * .017, np.arange(len(a)), shifted(a, 1.012)) + .16 * np.interp(np.arange(len(a)) - RATE * .029, np.arange(len(a)), shifted(a, .988))
    wide *= np.interp(np.arange(len(a)) / len(a), [0, .5, .85, 1], [.86, 1., 1.12, 1.])   # it grows towards the end
    wide = np.tanh(wide / np.abs(wide).max() * 2.6); lead = int(RATE * .10); out = np.concatenate([np.zeros(lead), wide, np.zeros(int(RATE * 1.7))])
    out = room(out, 2.1, .24, rng); echo = np.zeros(len(out)); d = int(RATE * .31); echo[d:] = out[:-d] * .22; out = out + echo
    out = drum(loud(out, -11), .80, rng); hit = lead + len(wide) - int(RATE * .12); tail = drum(np.zeros(len(out) - hit), .55, rng); out[hit:] += tail
    if storm: out += thunder(len(out), rng) * .9
    return loud(out, -8.2)

def announcer(a, firm, rng):
    a = trim(a); a = deeper(a, [1., 1.04, 1.09][firm]); a = squeeze(a / np.abs(a).max())
    a = lift(lift(a, 2200, 4800, 4.5), 160, 320, [0, 2, 4][firm]); a = sosfilt(butter(2, 110, 'high', fs=RATE, output='sos'), a)
    if firm == 2: a = a + .38 * np.interp(np.arange(len(a)) - RATE * .011, np.arange(len(a)), a) * 1.   # a second voice right behind the first
    a = np.tanh(a / np.abs(a).max() * [1.4, 1.9, 2.6][firm]); a = pad(a, [.12, .3, .75][firm])
    a = room(a, [.25, .5, 1.1][firm], [.10, .20, .34][firm], rng)
    if firm: a = drum(loud(a, -11), [0, .22, .5][firm], rng)
    return loud(a, [-12.5, -11., -9.5][firm])
def radio(a, rng):
    # Still a radio, but the consonants come through: they are what tells one word from the other.
    a = trim(a); a = squeeze(a / np.abs(a).max(), .1, 6); a = lift(a, 1900, 4200, 6.5); a = band(a, 300, 4300, 3); a = np.tanh(a / np.abs(a).max() * 2.0)
    hiss = band(rng.standard_normal(len(a) + int(RATE * .15)), 900, 3300, 2) * .016
    click = band(rng.standard_normal(int(RATE * .028)), 700, 3000, 2) * np.hanning(int(RATE * .028)) * .55
    out = hiss; s = int(RATE * .045); out[s:s + len(a)] += a[:len(out) - s] * .62; out[:len(click)] += click; out[-len(click):] += click * .8
    return loud(out, -12.)

if __name__ == '__main__':
    from kokoro_onnx import Kokoro
    k = Kokoro(str(WORK / 'model.onnx'), str(WORK / 'voices.bin')); OUT.mkdir(parents=True, exist_ok=True)
    for old in OUT.glob('*.wav'): old.unlink()
    rng = np.random.default_rng(3); book = {'announcer': {}, 'radio': {}, 'voices': list(VOICES)}
    def keep(name, a): sf.write(OUT / f'{name}.wav', a.astype('float32'), RATE, subtype='PCM_16'); return round(len(a) / RATE, 2)
    for line, (text, firm) in SAID.items():
        a, _ = k.create(text, voice=ANNOUNCER, speed=[1.08, 1., .93, .80][firm], lang='en-us')
        spoken = len(trim(a)) / RATE * [1., 1.04, 1.09, 1.05][firm] + (.1 if firm == 3 else 0.)      # without the echo
        book['announcer'][line] = {'word': round(spoken, 2), 'text': text.rstrip('!').upper(), 'firm': firm, 'seconds': keep('announcer_' + line, announcer(a, firm, rng) if firm < 3 else colossal(a, line == 'monsoon', rng))}
    for line, texts in RADIO.items(): book['radio'][line] = [t.replace('C T', 'CT').replace('Go, go, go', 'Go go go') for t in texts]
    for name, (voice, lang, speed) in VOICES.items():
        for line, texts in RADIO.items():
            for i, t in enumerate(texts): a, _ = k.create(t, voice=voice, speed=speed, lang=lang); keep(f'{name}_{line}_{i}', radio(a, rng))
    (HERE / 'game/data/voices.json').write_text(json.dumps(book, indent=1) + '\n')
    print(len(list(OUT.glob('*.wav'))), 'files', round(sum(p.stat().st_size for p in OUT.glob('*.wav')) / 1e6, 2), 'MB')
