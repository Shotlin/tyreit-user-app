"""Cuts the generated side views into app pictures and finds the two wheels, so the app can turn them.
Run from the project root. Writes flutter_app/assets/img/v-*.webp, tube.webp and prints the Dart wheel values.
  python design/app-assets/tools/vehicle_art.py [check.png]"""
import sys, cv2, numpy as np
from PIL import Image, ImageDraw

R, I = "design/app-assets/raw/", "flutter_app/assets/img/"
RADII = {"scorpio": (.075, .11)}   # the body has round shapes bigger than the wheels
NAMES = "alto i20 city innova scorpio splendor activa classic auto ace bolero truck bus tractor jcb".split()


def cut(p):
    im = Image.open(p).convert("RGBA")
    a = np.array(im)
    a[..., 3][a[..., 3] < 30] = 0
    ys, xs = np.where(a[..., 3] > 30)
    return Image.fromarray(a).crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))


def wheels(im, rmin=.05, rmax=.22):
    w, h = im.size
    bg = Image.new("RGBA", im.size, (255, 255, 255, 255))
    bg.alpha_composite(im)
    g = cv2.medianBlur(cv2.cvtColor(np.asarray(bg.convert("RGB")), cv2.COLOR_RGB2GRAY), 5)
    al = np.asarray(im)[..., 3]
    cs = cv2.HoughCircles(g, cv2.HOUGH_GRADIENT, dp=1, minDist=w * .06, param1=70, param2=18, minRadius=int(w * rmin), maxRadius=int(w * rmax))
    cs = [] if cs is None else cs[0]
    out = []
    for side in (0, 1):
        best = None
        for cx, cy, r in cs:
            if (cx >= w / 2) != bool(side) or cy + r > h + 4:
                continue
            # a tyre: dark ring just inside the circle, standing near the ground
            th = np.linspace(0, 2 * np.pi, 120)
            px = (cx + r * .88 * np.cos(th)).astype(int).clip(0, w - 1)
            py = (cy + r * .88 * np.sin(th)).astype(int).clip(0, h - 1)
            dark = ((g[py, px] < 75) & (al[py, px] > 128)).mean()
            ground = 1 - min(1, abs(h - (cy + r)) / (h * .12))
            score = dark * 1.4 + ground + r / w
            if best is None or score > best[0]:
                best = (score, cx, cy, r)
        out.append(None if best is None else (best[1] / w, best[2] / h, best[3] / w))
    return out


sheet = Image.new("RGB", (1600, 1600), (255, 240, 210))
for i, n in enumerate(NAMES):
    im = cut(R + f"v-{n}.png")
    k = min(1100 / im.width, 760 / im.height, 1)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    im.save(I + f"v-{n}.webp", quality=86, method=5)
    ws = wheels(im, *RADII.get(n, ()))
    print(n, round(im.width / im.height, 4), [None if x is None else tuple(round(float(v), 4) for v in x) for x in ws])
    t = im.copy()
    d = ImageDraw.Draw(t)
    for x in ws:
        if x:
            cx, cy, r = x[0] * t.width, x[1] * t.height, x[2] * t.width
            d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=(0, 200, 0, 255), width=6)
    t.thumbnail((400, 390))
    sheet.paste(t, ((i % 4) * 400, (i // 4) * 400), t)
    ImageDraw.Draw(sheet).text(((i % 4) * 400 + 5, (i // 4) * 400 + 385), n, fill=(0, 0, 0))
tube = cut(R + "tube.png")
tube.thumbnail((640, 640), Image.LANCZOS)
tube.save(I + "tube.webp", quality=86, method=5)
if len(sys.argv) > 1:
    sheet.save(sys.argv[1])
