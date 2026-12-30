"""Renders the 3D tyres in tyres.html with headless Chrome and packs them for the app.

  python design/app-assets/tools/tyres.py test <out.png>   one look at every kind
  python design/app-assets/tools/tyres.py app              logo sheet, segment tyres and their turning frames
  python design/app-assets/tools/tyres.py logo             the logo sheet only
"""
import base64, io, json, math, os, subprocess, sys, tempfile
from PIL import Image

ROOT = os.getcwd()
APP = os.path.join(ROOT, "flutter_app", "assets")
SEGMENTS = ["bike", "scv", "lcv", "hcv", "otr", "farm"]   # cars keep their photographed tyres
LOGO_FRAMES, LOGO_PX, LOGO_COLS = 12, 256, 6
YAW, TILT = -0.86, 0.13

DRIVER = r"""
const http = require('http'), fs = require('fs'), path = require('path'), { createRequire } = require('module')
const root = process.argv[2], jobs = JSON.parse(fs.readFileSync(process.argv[3])), out = process.argv[4]
const { chromium } = createRequire(path.join(root, 'app/package.json'))('playwright')
const T = { '.html': 'text/html', '.js': 'text/javascript' }
const s = http.createServer((q, a) => fs.readFile(path.join(root, decodeURIComponent(q.url.split('?')[0])), (e, b) => { if (e) { a.writeHead(404); return a.end() } a.writeHead(200, { 'content-type': T[path.extname(q.url.split('?')[0])] ?? 'application/octet-stream' }); a.end(b) }))
s.listen(0, '127.0.0.1', async () => {
  const b = await chromium.launch({ channel: 'chrome', args: ['--use-angle=d3d11', '--enable-gpu', '--ignore-gpu-blocklist'] }), p = await b.newPage()
  p.on('pageerror', e => console.log('ERR', e.message)); p.on('console', m => m.type() === 'error' && console.log(m.text()))
  await p.goto(`http://127.0.0.1:${s.address().port}/design/app-assets/tools/tyres.html`); await p.waitForFunction(() => window.ready)
  let kind = ''
  for (const j of jobs) {
    if (j.kind + j.px !== kind) { await p.evaluate(([k, px]) => make(k, px), [j.kind, j.px]); kind = j.kind + j.px }
    const u = await p.evaluate(([y, t, sp]) => shot(y, t, sp), [j.yaw, j.tilt, j.spin])
    fs.writeFileSync(path.join(out, j.name + '.png'), Buffer.from(u.split(',')[1], 'base64'))
  }
  await b.close(); s.close()
})
"""


def render(jobs, out):
    d = tempfile.mkdtemp()
    js, jf = os.path.join(d, "drive.cjs"), os.path.join(d, "jobs.json")
    open(js, "w").write(DRIVER)
    json.dump(jobs, open(jf, "w"))
    subprocess.run(["node", js, ROOT, jf, out], check=True)


def box(images, pad=2):
    """One crop for a set of frames, so nothing jumps between them."""
    bs = [i.getchannel("A").point(lambda a: 255 if a > 12 else 0).getbbox() for i in images]
    x0, y0 = min(b[0] for b in bs), min(b[1] for b in bs)
    x1, y1 = max(b[2] for b in bs), max(b[3] for b in bs)
    return (max(0, x0 - pad), max(0, y0 - pad), min(images[0].width, x1 + pad), min(images[0].height, y1 + pad))


def pitches(kind):
    return {"logo": 15, "bike": 26, "scv": 34, "lcv": 30, "hcv": 40, "otr": 14, "farm": 13}[kind]


def main():
    mode = sys.argv[1]
    tmp = tempfile.mkdtemp()
    if mode == "test":
        kinds = ["logo"] + SEGMENTS
        render([dict(name=k, kind=k, px=420, yaw=YAW if k == "logo" else -0.66, tilt=TILT, spin=0.2) for k in kinds], tmp)
        sheet = Image.new("RGBA", (420 * 4, 420 * 2), (255, 240, 210, 255))
        for i, k in enumerate(kinds):
            sheet.alpha_composite(Image.open(os.path.join(tmp, k + ".png")).convert("RGBA"), ((i % 4) * 420, (i // 4) * 420))
        sheet.alpha_composite(Image.new("RGBA", (420, 420), (75, 13, 22, 255)), (1260, 420))
        sheet.alpha_composite(Image.open(os.path.join(tmp, "logo.png")).convert("RGBA"), (1260, 420))
        sheet.save(sys.argv[2])
        return

    # The logo: one pitch of turning, so the loop has no seam.
    step = 2 * math.pi / pitches("logo") / LOGO_FRAMES
    render([dict(name=f"logo-{i:02d}", kind="logo", px=LOGO_PX * 3, yaw=YAW, tilt=TILT, spin=i * step) for i in range(LOGO_FRAMES)], tmp)
    frames = [Image.open(os.path.join(tmp, f"logo-{i:02d}.png")).convert("RGBA") for i in range(LOGO_FRAMES)]
    b = box(frames, 3)
    side = max(b[2] - b[0], b[3] - b[1])
    cx, cy = (b[0] + b[2]) / 2, (b[1] + b[3]) / 2
    sheet = Image.new("RGBA", (LOGO_PX * LOGO_COLS, LOGO_PX * math.ceil(LOGO_FRAMES / LOGO_COLS)), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        c = f.crop((int(cx - side / 2), int(cy - side / 2), int(cx + side / 2), int(cy + side / 2))).resize((LOGO_PX, LOGO_PX), Image.LANCZOS)
        sheet.paste(c, ((i % LOGO_COLS) * LOGO_PX, (i // LOGO_COLS) * LOGO_PX))
        if i == 0:
            c.save(os.path.join(ROOT, "design", "app-assets", "raw", "logo-tyre.png"))
    sheet.save(os.path.join(APP, "img", "logo-tyre.webp"), quality=90, method=5)
    big = [dict(name="logo-big", kind="logo", px=1600, yaw=YAW, tilt=TILT, spin=0)]
    render(big, tmp)
    g = Image.open(os.path.join(tmp, "logo-big.png")).convert("RGBA")
    g.crop(box([g], 0)).save(os.path.join(ROOT, "design", "app-assets", "raw", "logo-tyre-big.png"))

    if mode == "logo":
        return

    # One still picture per segment, and 48 turning frames for "drag to turn", like the car tyres.
    for k in SEGMENTS:
        out = tempfile.mkdtemp()
        jobs = [dict(name="still", kind=k, px=900, yaw=-0.62, tilt=0.1, spin=0.35)]
        jobs += [dict(name=f"{i:02d}", kind=k, px=720, yaw=-math.pi / 2 + i / 48 * math.pi, tilt=0.1, spin=0.35) for i in range(48)]
        render(jobs, out)
        s = Image.open(os.path.join(out, "still.png")).convert("RGBA")
        s = s.crop(box([s]))
        s.thumbnail((640, 640), Image.LANCZOS)
        s.save(os.path.join(APP, "img", f"tyre-{k}.webp"), quality=86, method=5)
        for i in range(48):
            Image.open(os.path.join(out, f"{i:02d}.png")).convert("RGBA").resize((480, 480), Image.LANCZOS).save(os.path.join(APP, "seq", f"{k}-{i:02d}.webp"), quality=72, method=4)
        print(k, "done", flush=True)


if __name__ == "__main__":
    main()
