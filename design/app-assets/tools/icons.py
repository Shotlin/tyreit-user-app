"""Launcher icons, splash mark and web icons: a cream "i" whose dot is the 3D logo tyre. Run from the project root after tyres.py."""
from PIL import Image, ImageDraw

F = "flutter_app/"
RED, CREAM = (224, 48, 30, 255), (255, 240, 210, 255)
tyre = Image.open("design/app-assets/raw/logo-tyre-big.png").convert("RGBA")


def mark(size, scale):
    """The i on a clear square. [scale] is the height of the mark as a share of the square."""
    S = 2048
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    h = S * scale
    th = h * .56
    tw = th * tyre.width / tyre.height
    top = (S - h) / 2
    w = h * .25
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((S / 2 - w / 2, top + th * .9, S / 2 + w / 2, top + h), radius=w * .42, fill=CREAM)
    t = tyre.resize((int(tw), int(th)), Image.LANCZOS)
    glow = Image.new("RGBA", t.size, (90, 8, 4, 0))
    glow.putalpha(t.getchannel("A").point(lambda a: a * 45 // 100))
    im.alpha_composite(glow, (int(S / 2 - tw / 2 + h * .012), int(top + h * .018)))
    im.alpha_composite(t, (int(S / 2 - tw / 2), int(top)))
    return im.resize((size, size), Image.LANCZOS)


def tile(size, scale, round_=0.0):
    im = Image.new("RGBA", (size, size), RED)
    im.alpha_composite(mark(size, scale))
    if round_:
        m = Image.new("L", (size * 4, size * 4), 0)
        ImageDraw.Draw(m).rounded_rectangle((0, 0, size * 4 - 1, size * 4 - 1), radius=size * 4 * round_, fill=255)
        im.putalpha(m.resize((size, size), Image.LANCZOS))
    return im


for d, k in [("mdpi", 1), ("hdpi", 1.5), ("xhdpi", 2), ("xxhdpi", 3), ("xxxhdpi", 4)]:
    tile(int(48 * k), .76, .2).save(F + f"android/app/src/main/res/mipmap-{d}/ic_launcher.png")
    mark(int(108 * k), .52).save(F + f"android/app/src/main/res/mipmap-{d}/ic_launcher_foreground.png")
    mark(int(132 * k), .82).save(F + f"android/app/src/main/res/drawable-{d}/splash.png")
tile(64, .82, .22).save(F + "web/favicon.png")
for n in (192, 512):
    tile(n, .72, .22).save(F + f"web/icons/Icon-{n}.png")
    tile(n, .56).save(F + f"web/icons/Icon-maskable-{n}.png")
print("icons written")
