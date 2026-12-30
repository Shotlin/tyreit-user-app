import * as THREE from 'three'
import type { BrandId } from '../data/catalog'

/* A procedural tyre. Real geometry from the size on the sidewall: width (mm), profile (%), rim (inch).
   The axle is the X axis. yaw 0 looks at the tread, yaw 90deg looks at the sidewall. */
export type Dim = { w: number; p: number; r: number }
const PITCH = 44, SEG = 24, NU = PITCH * SEG, NV = 96, SIDE_V = 30, SIDE_U = 180
const ss = (a: number, b: number, x: number) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t) }
const cut = (d: number, half: number, soft: number) => 1 - ss(half - soft, half + soft, Math.abs(d))
const wrap = (u: number) => u - Math.round(u)
const tri = (u: number) => Math.abs(((u % 1) + 1) % 1 - .5) * 4 - 1
const pick = (...a: number[]) => Math.max(...a)

/* Groove depth 0..1 at u (position inside one pitch) and x (-1..1 across the tread). */
const TREAD: Record<BrandId, (u: number, x: number) => number> = {
  ceat: (u, x) => pick(cut(Math.abs(x) - .52, .05, .02), cut(Math.abs(x) - .17, .05, .02),
    Math.abs(x) > .58 ? cut(wrap(u + x * x * .5), .1, .06) : 0),
  apollo: (u, x) => pick(cut(x + .36, .055, .02), cut(x - .04, .045, .02), cut(x - .44, .055, .02),
    x < -.42 ? cut(wrap(u * 1 + x * .2), .13, .06) : x > .5 ? cut(wrap(u + x * 1.1), .09, .05) : 0),
  jk: (u, x) => pick(Math.abs(x) > .1 ? cut(wrap(u - Math.abs(x) * 2.1), .17, .07) * ss(.1, .2, Math.abs(x)) : 0, cut(Math.abs(x) - .4, .035, .02), cut(Math.abs(x) - .1, .025, .015)),
  mrf: (u, x) => pick(cut(Math.abs(x) - .2 - .05 * tri(u), .05, .02), cut(Math.abs(x) - .55 - .04 * tri(u + .5), .05, .02),
    Math.abs(x) > .6 ? cut(wrap(u), .2, .06) : Math.abs(x) > .25 ? cut(wrap(u + .5), .1, .05) : 0),
  bridgestone: (u, x) => pick(cut(Math.abs(x) - .3, .06, .02), cut(x, .02, .015),
    Math.abs(x) > .36 && Math.abs(x) < .8 ? cut(wrap(u + .28 * Math.sin(x * 9)), .08, .05) : 0),
}
const SIPE: Record<BrandId, (u: number, x: number) => number> = {
  ceat: (u, x) => cut(wrap(u * 2 + x * 2.2 + x * x), .06, .03), apollo: (u, x) => x > -.3 ? cut(wrap(u * 2 + x * 3.4), .06, .03) : 0,
  jk: (u, x) => cut(wrap(u * 2 - Math.abs(x) * 4.2 + .5), .05, .03), mrf: (u, x) => cut(wrap(u * 2 + .25), .05, .03) * (Math.abs(x) < .55 ? 1 : 0),
  bridgestone: (u, x) => cut(wrap(u * 2 + .5 * Math.sin(x * 9) + .5), .04, .03),
}
const heights = new Map<BrandId, Float32Array>()
const heightField = (b: BrandId) => {
  let h = heights.get(b); if (h) return h
  h = new Float32Array(SEG * (NV + 1)); const f = TREAD[b]
  for (let i = 0; i < SEG; i++) for (let j = 0; j <= NV; j++) h[i * (NV + 1) + j] = f(i / SEG, j / NV * 2 - 1)
  heights.set(b, h); return h
}
const grid = (nu: number, nv: number) => {
  const g = new THREE.BufferGeometry(), n = (nu + 1) * (nv + 1), uv = new Float32Array(n * 2), idx = new Uint32Array(nu * nv * 6)
  for (let i = 0, k = 0; i <= nu; i++) for (let j = 0; j <= nv; j++, k += 2) { uv[k] = i / nu; uv[k + 1] = j / nv }
  for (let i = 0, k = 0; i < nu; i++) for (let j = 0; j < nv; j++) { const a = i * (nv + 1) + j, b = a + nv + 1; idx.set([a, a + 1, b, b, a + 1, b + 1], k); k += 6 }
  g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(n * 3), 3)); g.setAttribute('uv', new THREE.BufferAttribute(uv, 2)); g.setIndex(new THREE.BufferAttribute(idx, 1))
  return g
}
/* Normals averaged over the seam so no line shows where the ring closes. */
const smooth = (g: THREE.BufferGeometry, nu: number, nv: number) => {
  g.computeVertexNormals(); const n = g.getAttribute('normal') as THREE.BufferAttribute, last = nu * (nv + 1)
  for (let j = 0; j <= nv; j++) { const v = new THREE.Vector3(n.getX(j) + n.getX(last + j), n.getY(j) + n.getY(last + j), n.getZ(j) + n.getZ(last + j)).normalize(); n.setXYZ(j, v.x, v.y, v.z); n.setXYZ(last + j, v.x, v.y, v.z) }
}
const canvasTex = (w: number, h: number, draw: (c: CanvasRenderingContext2D) => void) => {
  const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d')!); const t = new THREE.CanvasTexture(c)
  t.wrapS = THREE.RepeatWrapping; t.anisotropy = 8; return t
}
const treadTex = (b: BrandId, left = 1) => {
  const N = 256, make = (light: boolean) => canvasTex(N, N, c => {
    const im = c.createImageData(N, N)
    for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
      const u = x / N, v = 1 - y / N, g = TREAD[b](u, v * 2 - 1) * Math.min(1, left * 1.6 + .1), s = SIPE[b](u, v * 2 - 1) * (1 - g) * Math.min(1, left * 2)
      const val = light ? 235 - g * 165 - s * 120 : 255 - s * 200 - Math.random() * 12
      im.data.set([val, val, val, 255], (y * N + x) * 4)
    }
    c.putImageData(im, 0, 0)
  })
  const map = make(true), bump = make(false); map.colorSpace = THREE.SRGBColorSpace; map.repeat.x = bump.repeat.x = PITCH; return { map, bump }
}
const sideTex = (text: string) => {
  const W = 3072, H = 320, draw = (light: boolean) => canvasTex(W, H, c => {
    const base = light ? '#c9c9c9' : '#808080', up = light ? '#ffffff' : '#ffffff'
    c.fillStyle = base; c.fillRect(0, 0, W, H)
    for (const [y, h, a] of [[14, 6, .5], [30, 3, .35], [78, 3, .4], [226, 4, .5], [262, 3, .4], [290, 6, .5]]) { c.fillStyle = light ? `rgba(0,0,0,${a * .5})` : `rgba(0,0,0,${a})`; c.fillRect(0, y, W, h) }
    c.fillStyle = light ? 'rgba(0,0,0,.14)' : 'rgba(0,0,0,.35)'; for (let x = 0; x < W; x += 12) c.fillRect(x, 40, 5, 30)
    c.fillStyle = up; c.textBaseline = 'middle'; c.font = "800 118px 'Anek Latin Variable', sans-serif"
    const parts = text.split('|'), slot = W / 4
    for (let i = 0; i < 4; i++) { const s = parts[i % parts.length]; const w = c.measureText(s).width, k = Math.min(1, (slot - 110) / w); c.save(); c.translate(slot * (i + .5), 156); c.scale(k * .98, 1); c.fillText(s, -w / 2, 0); c.restore() }
  })
  const map = draw(true), bump = draw(false); map.colorSpace = THREE.SRGBColorSpace; return { map, bump }
}

export type View = { yaw: number; tilt: number; zoom: number; y?: number }
export const VIEWS: Record<string, View> = {
  hero: { yaw: -.62, tilt: .1, zoom: 1 }, tread: { yaw: -.12, tilt: .3, zoom: 1.12 }, side: { yaw: -Math.PI / 2, tilt: 0, zoom: 1.02 }, back: { yaw: .62, tilt: .1, zoom: 1 },
}
export class TyreScene {
  private r: THREE.WebGLRenderer; private scene = new THREE.Scene(); private cam = new THREE.PerspectiveCamera(22, 1, .1, 100)
  private yawG = new THREE.Group(); private spinG = new THREE.Group()
  private tread!: THREE.Mesh<THREE.BufferGeometry, THREE.MeshPhysicalMaterial>; private sides!: THREE.Mesh<THREE.BufferGeometry, THREE.MeshPhysicalMaterial>[]; private inner!: THREE.Mesh<THREE.BufferGeometry, THREE.MeshPhysicalMaterial>
  private brand: BrandId = 'ceat'; private text = ''; private dim: Dim = { w: 185, p: 65, r: 15 }; private goal: Dim = { ...this.dim }
  private raf = 0; private last = 0; private alive = true
  yaw = 0; tilt = 0; zoom = 1; spin = 0; vYaw = 0; vTilt = 0; vZoom = 0; vSpin = 0
  view: View = { ...VIEWS.hero }; dragging = false; idle = 0; absolute = false; paused = false
  onFrame?: (s: TyreScene) => void
  /** Builds in steps with a frame between them, so the page never freezes. Returns null if `dead()` turns true on the way. */
  static async make(canvas: HTMLCanvasElement, brand: BrandId, text: string, d: Dim, absolute: boolean, dead: () => boolean) {
    const frame = () => new Promise(r => setTimeout(r, 24)); const s = new TyreScene(canvas); s.absolute = absolute; s.brand = brand; s.dim = { ...d }; s.goal = { ...d }; s.paused = true
    const steps = [() => s.light(), () => s.build(), () => s.paint(treadTex(brand)), () => s.setBrand(brand, text), () => s.r.compileAsync(s.scene, s.cam)]
    for (const f of steps) { await frame(); if (dead()) { s.dispose(); return null } await f() }
    if (dead()) { s.dispose(); return null } s.paused = false; return s
  }
  private constructor(canvas: HTMLCanvasElement) {
    this.r = new THREE.WebGLRenderer({ canvas, alpha: true, antialias: true, powerPreference: 'high-performance' })
    this.r.toneMapping = THREE.ACESFilmicToneMapping; this.r.toneMappingExposure = 1.05
  }
  private light() {
     /* no reflection map: making one froze slow phones for a second */ this.scene.add(new THREE.HemisphereLight(0xffffff, 0x9a9490, 1.9))
    const key = new THREE.DirectionalLight(0xffffff, 2.6); key.position.set(-3, 5, 5); const rim = new THREE.DirectionalLight(0xf4f6ff, 1.1); rim.position.set(5, 2, -3); const low = new THREE.DirectionalLight(0xffffff, .5); low.position.set(3, -3, 4)
    this.scene.add(key, rim, low)
  }
  private build() {
    const mat = (o: THREE.MeshPhysicalMaterialParameters) => new THREE.MeshPhysicalMaterial({ color: 0x26262a, roughness: .66, metalness: 0, clearcoat: .12, clearcoatRoughness: .55, ...o })
    this.tread = new THREE.Mesh(grid(NU, NV), mat({ bumpScale: 1.2 })); this.sides = [new THREE.Mesh(grid(SIDE_U, SIDE_V), mat({ bumpScale: 3, roughness: .58 })), new THREE.Mesh(grid(SIDE_U, SIDE_V), mat({ bumpScale: 3, roughness: .58 }))]
    this.inner = new THREE.Mesh(grid(120, 24), mat({ color: 0x141416, roughness: .85, clearcoat: 0, side: THREE.DoubleSide }))
    this.spinG.add(this.tread, ...this.sides, this.inner); this.yawG.add(this.spinG); this.scene.add(this.yawG)
    this.shape()
  }
  private paint(t: { map: THREE.Texture; bump: THREE.Texture }) { const m = this.tread.material; m.map?.dispose(); m.bumpMap?.dispose(); Object.assign(m, { map: t.map, bumpMap: t.bump }); m.needsUpdate = true }
  setBrand(b: BrandId, text = 'tyre it|185/65 R15') {
    if (b !== this.brand) { this.paint(treadTex(b)); this.brand = b; this.shape() }
    if (text !== this.text) { this.text = text; const t = sideTex(text); this.sides[0].material.map?.dispose(); this.sides[0].material.bumpMap?.dispose(); this.sides.forEach(s => { Object.assign(s.material, { map: t.map, bumpMap: t.bump }); s.material.needsUpdate = true }) }
    this.kick()
  }
  /** Part of the groove depth that is left, 1 = new. Shows the wear bars in red. Used to render frames for the Flutter app. */
  wear = -1
  setWear(left: number) { this.wear = left; const m = this.tread.material; if (!m.vertexColors) { this.tread.geometry.setAttribute('color', new THREE.BufferAttribute(new Float32Array((NU + 1) * (NV + 1) * 3).fill(1), 3)); m.vertexColors = true } this.paint(treadTex(this.brand, left)); this.shape() }
  setDim(d: Dim, now = false) { this.goal = { ...d }; if (now) { this.dim = { ...d }; this.shape() } this.kick() }
  setView(v: View) { this.view = v; const full = Math.PI * 2; this.yaw -= Math.round((this.yaw - v.yaw) / full) * full; this.kick() }
  private shape() {
    const { w, p, r } = this.dim, k = this.absolute ? 1 / 318 : 1 / (r * 12.7 + w * p / 100)
    const h = w * p / 100 * k, W = w * k, rr = r * 12.7 * k, ro = rr + h, te = .405 * W, re = ro - .045 * h
    const hf = heightField(this.brand), deep = Math.min(9.5 * k, h * .12)
    const pos = this.tread.geometry.getAttribute('position') as THREE.BufferAttribute; let q = 0; const a = pos.array as Float32Array
    for (let i = 0; i <= NU; i++) {
      const th = i / NU * Math.PI * 2, c = Math.cos(th), s = Math.sin(th), row = (i % SEG) * (NV + 1)
      for (let j = 0; j <= NV; j++) { const x = j / NV * 2 - 1, edge = 1 - ss(.94, 1, Math.abs(x)), top = re + (ro - re) * (1 - x * x); let rad = top - hf[row + j] * deep * edge; if (this.wear >= 0) { const big = deep * 1.25, bar = Math.floor(i / SEG) % 6 === 0 && i % SEG > 6 && i % SEG < 18, cut0 = hf[row + j] * big * edge * (bar ? .8 : 1); rad = top - Math.max(big * (1 - this.wear) * (1 - .55 * ss(.97, 1, Math.abs(x))), cut0); const col = this.tread.geometry.getAttribute('color') as THREE.BufferAttribute, red = bar && hf[row + j] > .55 && edge > .9; col.setXYZ(i * (NV + 1) + j, 1, red ? .02 : 1, red ? .0 : 1); if (red) col.setX(i * (NV + 1) + j, 9); col.needsUpdate = true } a[q++] = x * te; a[q++] = rad * c; a[q++] = rad * s }
    }
    pos.needsUpdate = true; smooth(this.tread.geometry, NU, NV); this.tread.geometry.computeBoundingSphere()
    const curve = new THREE.CatmullRomCurve3([[.375, 0], [.425, .07], [.485, .3], [.5, .5], [.485, .72], [.45, .88], [.405, .955]].map(([x, y]) => new THREE.Vector3(x * W, rr + y * h, 0)))
    const cs = curve.getPoints(SIDE_V)
    this.sides.forEach((m, d) => { const sg = d ? 1 : -1, b = (m.geometry.getAttribute('position') as THREE.BufferAttribute); let k2 = 0; const ar = b.array as Float32Array
      for (let i = 0; i <= SIDE_U; i++) { const th = -sg * i / SIDE_U * Math.PI * 2, c = Math.cos(th), s = Math.sin(th); for (let j = 0; j <= SIDE_V; j++) { ar[k2++] = sg * cs[j].x; ar[k2++] = cs[j].y * c; ar[k2++] = cs[j].y * s } }
      b.needsUpdate = true; smooth(m.geometry, SIDE_U, SIDE_V); m.geometry.computeBoundingSphere() })
    const inC = new THREE.CatmullRomCurve3([[-.375, 0], [-.35, .03], [-.42, .35], [-.4, .75], [-.25, .86], [0, .88], [.25, .86], [.4, .75], [.42, .35], [.35, .03], [.375, 0]].map(([x, y]) => new THREE.Vector3(x * W, rr + y * h, 0))).getPoints(24)
    const ip = this.inner.geometry.getAttribute('position') as THREE.BufferAttribute; let k3 = 0; const ia = ip.array as Float32Array
    for (let i = 0; i <= 120; i++) { const th = i / 120 * Math.PI * 2, c = Math.cos(th), s = Math.sin(th); for (let j = 0; j <= 24; j++) { ia[k3++] = inC[j].x; ia[k3++] = inC[j].y * c; ia[k3++] = inC[j].y * s } }
    ip.needsUpdate = true; smooth(this.inner.geometry, 120, 24); this.inner.geometry.computeBoundingSphere()
    this.tread.material.side = THREE.DoubleSide; this.sides.forEach(s => { s.material.side = THREE.DoubleSide })
  }
  resize(w: number, h: number) { if (!w || !h) return; this.r.setPixelRatio(Math.min(2, devicePixelRatio)); this.r.setSize(w, h, false); this.cam.aspect = w / h; this.cam.updateProjectionMatrix(); this.kick() }
  kick() { if (!this.raf && this.alive && !this.paused) { this.last = performance.now(); this.raf = requestAnimationFrame(this.tick) } }
  pause(p: boolean) { this.paused = p; if (p) { cancelAnimationFrame(this.raf); this.raf = 0 } else this.kick() }
  private tick = (now: number) => {
    this.raf = 0; if (!this.alive || this.paused) return
    const dt = Math.min(.032, (now - this.last) / 1000 || .016); this.last = now
    if (!this.dragging) {
      const S = 95, D = 15; const sp = (x: number, v: number, g: number) => v + ((g - x) * S - v * D) * dt
      this.vYaw = sp(this.yaw, this.vYaw, this.view.yaw); this.yaw += this.vYaw * dt
      this.vTilt = sp(this.tilt, this.vTilt, this.view.tilt); this.tilt += this.vTilt * dt
      this.vZoom = sp(this.zoom, this.vZoom, this.view.zoom); this.zoom += this.vZoom * dt
      this.vSpin += (this.idle - this.vSpin) * Math.min(1, 1.9 * dt); this.spin += this.vSpin * dt
    }
    let morph = false; for (const k of ['w', 'p', 'r'] as const) { const d = this.goal[k] - this.dim[k]; if (Math.abs(d) > .02) { this.dim[k] += d * Math.min(1, dt * 11); morph = true } else this.dim[k] = this.goal[k] }
    if (morph) this.shape()
    this.yawG.rotation.set(this.tilt, this.yaw, 0, 'XYZ'); this.spinG.rotation.x = this.spin
    this.cam.position.set(0, 0, 5.9 / this.zoom); if (this.cam.aspect < 1) this.cam.position.z /= this.cam.aspect; this.cam.lookAt(0, 0, 0)
    this.r.render(this.scene, this.cam); this.onFrame?.(this)
    const rest = !this.dragging && !morph && Math.abs(this.vYaw) + Math.abs(this.vTilt) + Math.abs(this.vZoom) < .002 && Math.abs(this.vSpin) < .01 && Math.abs(this.yaw - this.view.yaw) < .002
    if (!rest) this.raf = requestAnimationFrame(this.tick)
  }
  dispose() { this.alive = false; cancelAnimationFrame(this.raf); this.scene.traverse(o => { if (o instanceof THREE.Mesh) { o.geometry.dispose(); const m = o.material as THREE.MeshPhysicalMaterial; m.map?.dispose(); m.bumpMap?.dispose(); m.dispose() } }); this.r.dispose() }
}
