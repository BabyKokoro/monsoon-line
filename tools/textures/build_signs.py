"""The sprayed A and B with an arrow on the walls, and the signs on the keys of the C4. Usage: python3 tools/textures/build_signs.py"""
import cv2, numpy as np, pathlib, cairocffi as C
from PIL import Image, ImageDraw, ImageFont
ROOT = pathlib.Path(__file__).parents[2]; A = ROOT / 'game/assets'; r = np.random.default_rng(11)
W, H = 640, 384
def cloud(k):
    q = np.zeros((H, W), np.float32)
    for o in range(4): s = k * 2 ** o; q += cv2.resize(r.random((s, s)).astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC) / 1.7 ** o
    return (q - q.min()) / (q.max() - q.min())
def strokes(letter, left):
    """A letter and an arrow, drawn in one go by a quick hand: never quite straight."""
    s = C.ImageSurface(C.FORMAT_A8, W, H); c = C.Context(s); c.set_source_rgba(1, 1, 1, 1); c.set_line_width(38); c.set_line_cap(C.LINE_CAP_ROUND); c.set_line_join(C.LINE_JOIN_ROUND)
    x = W - 270 if left else 40
    def line(*p):
        c.move_to(*p[0]); [c.line_to(*q) for q in p[1:]]; c.stroke()
    if letter == 'A': line((x + 22, 318), (x + 112, 66), (x + 206, 322)); line((x + 58, 236), (x + 176, 226))
    else: c.move_to(x + 44, 322); c.line_to(x + 40, 68); c.curve_to(x + 236, 48, x + 214, 184, x + 60, 186); c.curve_to(x + 262, 186, x + 236, 330, x + 44, 320); c.stroke()
    a, b = (320, 40) if left else (320, 600); k = -1 if left else 1
    line((a - k * 14, 200), (b - k * 6, 192)); line((b - k * 82, 118), (b, 192), (b - k * 88, 262))
    s.flush(); return np.frombuffer(s.get_data(), np.uint8).reshape(H, s.get_stride())[:, :W].astype(np.float32) / 255
def sprayed(letter, left):
    a = strokes(letter, left); soft = cv2.GaussianBlur(a, (0, 0), 3.0); mist = cv2.GaussianBlur(a, (0, 0), 15)
    runs = np.zeros((H, W), np.float32)                      # where the can stood still, the paint ran down
    for _ in range(5):
        x = r.choice(np.flatnonzero(a.max(0) > .9)); y = np.flatnonzero(a[:, x] > .6).max() - 8; long = int(r.integers(30, 84))
        cv2.line(runs, (int(x), int(y)), (int(x), min(H - 6, int(y) + long)), 1.0, int(r.integers(4, 7)), cv2.LINE_AA)
    paint = np.clip(np.maximum(soft * 1.25, runs * .95), 0, 1) * np.clip(.80 + .5 * (cloud(12) - .3), .55, 1)
    dots = (r.random((H, W)) < mist * .10).astype(np.float32); paint = np.maximum(paint, cv2.GaussianBlur(dots, (0, 0), .8) * 1.4 * (mist > .04))
    dark = np.clip(cv2.GaussianBlur(a, (0, 0), 11) * 1.15, 0, 1) * .62       # a dark breath under it, so that it can be read on every wall
    alpha = np.clip(paint + dark * (1 - paint), 0, 1); k = (paint / np.maximum(alpha, 1e-3))[..., None]
    colour = np.array([40, 176, 246], np.float32) * k + np.array([16, 18, 22], np.float32) * (1 - k)     # the yellow of the letters on the floor
    edge = np.minimum.reduce([np.arange(W)[None].repeat(H, 0), W - 1 - np.arange(W)[None].repeat(H, 0), np.arange(H)[:, None].repeat(W, 1), H - 1 - np.arange(H)[:, None].repeat(W, 1)])
    return np.dstack([colour, 255 * alpha * np.clip(edge / 14, 0, 1)]).clip(0, 255).astype(np.uint8)
cv2.imwrite(str(A / 'signs.png'), np.vstack([np.hstack([sprayed(l, left) for left in (True, False)]) for l in 'AB']))
# The keys: 1 2 3 in the row furthest away. One picture for all twelve, 64 pixels for the step from key to key.
im = Image.new('RGBA', (192, 256), (18, 16, 14, 0)); d = ImageDraw.Draw(im); font = ImageFont.truetype(str(ROOT / 'game/ui/fonts/saira-latin-600-normal.woff2'), 40)
for i, t in enumerate('123456789*0#'):
    x, y = 32 + 64 * (i % 3), 32 + 64 * (i // 3); box = d.textbbox((0, 0), t, font=font); d.text((x - (box[0] + box[2]) / 2, y - (box[1] + box[3]) / 2), t, font=font, fill=(18, 16, 14, 255), stroke_width=1, stroke_fill=(18, 16, 14, 255))
im.save(A / 'charge_keys.png')
