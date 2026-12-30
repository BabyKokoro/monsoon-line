"""The painted letters on the floor of both places for the C4: a stencil, worn by boots. Usage: python3 tools/textures/build_sites.py"""
import cv2, numpy as np, pathlib, cairocffi as C
from PIL import Image, ImageDraw, ImageFont
A = pathlib.Path(__file__).parents[2] / 'game/assets'; N = 768; r = np.random.default_rng(3)
def cloud(k):
    q = np.zeros((N, N), np.float32)
    for o in range(5): s = k * 2 ** o; q += cv2.resize(r.random((s, s)).astype(np.float32), (N, N), interpolation=cv2.INTER_CUBIC) / 1.7 ** o
    return (q - q.min()) / (q.max() - q.min())
for letter in 'AB':
    a = np.zeros((N, N), np.uint8); s = C.ImageSurface(C.FORMAT_A8, N, N); c = C.Context(s); c.set_source_rgba(1, 1, 1, 1); c.set_line_width(34)
    # corners of a square, and a letter of plain strokes with the bridges a stencil needs
    for x, y, u, v in ((60, 60, 1, 1), (N - 60, 60, -1, 1), (60, N - 60, 1, -1), (N - 60, N - 60, -1, -1)): c.move_to(x + 170 * u, y); c.line_to(x, y); c.line_to(x, y + 170 * v)
    c.stroke(); c.set_line_width(74)
    if letter == 'A': c.move_to(236, 590); c.line_to(384, 180); c.line_to(532, 590); c.stroke(); c.set_line_width(62); c.move_to(300, 462); c.line_to(468, 462); c.stroke()
    else:
        c.move_to(280, 590); c.line_to(280, 180); c.line_to(400, 180); c.arc(400, 280, 100, -np.pi / 2, np.pi / 2); c.line_to(280, 380); c.stroke(); c.move_to(400, 380); c.arc(400, 485, 105, -np.pi / 2, np.pi / 2); c.line_to(280, 590); c.stroke()
    c.set_operator(C.OPERATOR_CLEAR); c.set_line_width(16); c.move_to(384, 100); c.line_to(384, 240); c.stroke(); c.move_to(200, 330); c.line_to(570, 330); c.stroke()
    s.flush(); a = np.frombuffer(s.get_data(), np.uint8).reshape(N, s.get_stride())[:, :N].astype(np.float32) / 255
    worn = np.clip((cloud(6) - .36) * 4.5, 0, 1) * np.clip((cloud(60) - .22) * 5, .25, 1); a = cv2.GaussianBlur(a, (0, 0), 1.2) * (.30 + .70 * worn)
    tint = np.dstack([np.full((N, N), v, np.float32) for v in (62, 168, 226)]) * (.86 + .20 * cloud(9))[..., None]   # the yellow of the harbour, blue green red
    cv2.imwrite(str(A / f'site_{letter.lower()}.png'), np.dstack([np.clip(tint, 0, 255), a * 255 * .92]).astype(np.uint8))
