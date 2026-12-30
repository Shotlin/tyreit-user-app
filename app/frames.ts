import '@fontsource-variable/anek-latin/standard.css'
import * as THREE from 'three'
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js'
import { TyreScene } from './src/lib/tyre3d'
const c = document.getElementById('c') as HTMLCanvasElement, W = window as any
await document.fonts.load("800 118px 'Anek Latin Variable'")
const env = (r: THREE.WebGLRenderer) => { const p = new THREE.PMREMGenerator(r); return p.fromScene(new RoomEnvironment(), .04).texture }
let s: any
W.brand = async (b: any, text: string, px: number) => { s?.dispose(); const n = document.createElement('canvas'); document.body.replaceChildren(n); W.cv = n; s = await TyreScene.make(n, b, text, { w: 200, p: 60, r: 15.6 }, false, () => false); s.paused = true; cancelAnimationFrame(s.raf); s.scene.environment = env(s.r); s.scene.environmentIntensity = .62; s.scene.children.filter((x: any) => x.isHemisphereLight).forEach((h: any) => h.intensity = .35); s.r.setPixelRatio(2); s.r.setSize(px, px, false); s.cam.aspect = 1; s.cam.updateProjectionMatrix() }
const grab = () => W.cv.toDataURL('image/png')
W.yaw = (a: number) => { s.yawG.rotation.set(.1, a, 0, 'XYZ'); s.spinG.rotation.x = .35; s.cam.position.set(0, 0, 5.75); s.cam.lookAt(0, 0, 0); s.r.render(s.scene, s.cam); return grab() }
/* exploded view: tyre lies down, then its layers lift apart */
const cordTex = (base: string, line: string, dir: 'diag' | 'round' | 'radial', rep: [number, number]) => { const n = 256, k = document.createElement('canvas'); k.width = k.height = n; const x = k.getContext('2d')!; x.fillStyle = base; x.fillRect(0, 0, n, n); x.strokeStyle = line; x.lineWidth = 15; for (let i = -n; i < n * 2; i += 32) { x.beginPath(); if (dir === 'diag') { x.moveTo(i, 0); x.lineTo(i + n, n) } else if (dir === 'round') { x.moveTo(0, i + 16); x.lineTo(n, i + 16) } else { x.moveTo(i + 16, 0); x.lineTo(i + 16, n) } x.stroke() } const t = new THREE.CanvasTexture(k); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(...rep); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 16; return t }
const ring = (pts: [number, number][], m: THREE.Material) => { const g = new THREE.LatheGeometry(pts.map(([r, y]) => new THREE.Vector2(r, y)), 200); g.rotateZ(Math.PI / 2); return new THREE.Mesh(g, m) }
let L: THREE.Object3D[] = []
W.explodeInit = async (w: number, h: number) => {
  await W.brand('apollo', 'TYRE IT|TYRE IT', 100); s.r.setPixelRatio(2); s.r.setSize(w, h, false); s.cam.aspect = w / h; s.cam.updateProjectionMatrix()
  const wd = .67, ro = .93, M = (o: any) => new THREE.MeshPhysicalMaterial({ side: THREE.DoubleSide, roughness: .6, ...o })
  const band = (r: number, hw: number, t: number): [number, number][] => { const o: [number, number][] = []; for (let i = 0; i <= 16; i++) { const x = -1 + i / 8; o.push([r - .025 * x * x, x * hw]) } for (let i = 16; i >= 0; i--) { const x = -1 + i / 8; o.push([r - t - .025 * x * x, x * hw]) } o.push(o[0]); return o }
  const tread = new THREE.Group(); tread.add(s.tread); s.tread.material.side = THREE.DoubleSide; tread.add(ring(band(ro - .045, wd * .4, .03), M({ color: 0x1c1b1e, roughness: .8 })))
  const cap = ring(band(ro - .078, wd * .385, .014), M({ map: cordTex('#b7aa90', '#fff8e6', 'round', [12, 3]), roughness: .75 }))
  const belts = new THREE.Group(); belts.add(ring(band(ro - .098, wd * .37, .014), M({ map: cordTex('#7a4a22', '#e59a55', 'diag', [22, 2]), metalness: .75, roughness: .32 })))
  const body: [number, number][] = [[.6, -.37 * wd], [.66, -.42 * wd], [.75, -.465 * wd], [.82, -.44 * wd], [ro - .13, -.36 * wd]]; const full = [...body, ...band(ro - .12, wd * .34, 0).slice(0, 17), ...body.slice().reverse().map(([r, y]) => [r, -y] as [number, number])]
  const ply = ring(full, M({ map: cordTex('#a8612d', '#e2a466', 'radial', [30, 1]), roughness: .7 }))
  const casing = new THREE.Group(); casing.add(...s.sides, s.inner); for (const x of [-1, 1]) { const b = new THREE.Mesh(new THREE.TorusGeometry(.605, .022, 16, 160), M({ color: 0xe0a05a, metalness: .8, roughness: .3 })); b.rotation.y = Math.PI / 2; b.position.x = x * .36 * wd; b.visible = false; casing.add(b) }
  s.spinG.clear(); L = [tread, cap, belts, ply, casing]; s.spinG.add(...L); s.sides.forEach((m: any) => m.material.side = THREE.DoubleSide)
}
const ss = (a: number, b: number, x: number) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t) }
W.explode = (p: number) => { const lie = ss(0, .4, p), e = ss(.34, 1, p); L.forEach((g, i) => { g.position.x = (2 - i) * .82 * e; if (i && i < 4) g.visible = e > .004 }); s.yawG.rotation.order = 'XYZ'
  const q0 = new THREE.Quaternion().setFromEuler(new THREE.Euler(.1, -.75, 0)), q1 = new THREE.Quaternion().setFromEuler(new THREE.Euler(.42, 0, 0)).multiply(new THREE.Quaternion().setFromEuler(new THREE.Euler(0, 0, Math.PI / 2))); s.yawG.quaternion.slerpQuaternions(q0, q1, lie); s.spinG.rotation.x = .3 + p * 1.3
  s.cam.position.set(0, 0, (s.cam.aspect < 1 ? 8.2 : 6) + e * 3.3); s.cam.lookAt(0, 0, 0); s.r.render(s.scene, s.cam); return grab() }
W.wearInit = async (w: number, h: number) => { await W.brand('ceat', 'TYRE IT|TYRE IT', 100); s.r.setPixelRatio(2); s.r.setSize(w, h, false); s.cam.aspect = w / h; s.cam.updateProjectionMatrix() }
W.wear = (left: number) => { s.setWear(left); s.yawG.rotation.set(.62, -.36, 0, 'XYZ'); s.spinG.rotation.x = .2; s.cam.position.set(0, .22, 4.7); s.cam.lookAt(0, .22, 0); s.r.render(s.scene, s.cam); return grab() }
W.ready = true
