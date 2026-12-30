import { get } from './store'
/** Everything the hand and ear feel. Haptics where the phone allows it, short sounds the customer can switch off. */
const mq = typeof matchMedia === 'function' ? matchMedia('(prefers-reduced-motion: reduce)') : null
export const calm = () => get().bench.calm || !!mq?.matches
export const S = {
  snap: { type: 'spring', stiffness: 520, damping: 34 }, pop: { type: 'spring', stiffness: 560, damping: 17 }, soft: { type: 'spring', stiffness: 190, damping: 24 }, drop: { type: 'spring', stiffness: 380, damping: 19, mass: 1.1 },
} as const
/** Add a name here once public/sfx/<name>.mp3 exists. */
const RECORDED: Sfx[] = []
let ac: AudioContext | null = null; const bufs = new Map<string, AudioBuffer | null>()
export type Sfx = 'tick' | 'wrench' | 'roll' | 'thud' | 'done'
const load = async (n: string) => { bufs.set(n, null); try { const r = await fetch(`/sfx/${n}.mp3`); if (r.ok && !r.headers.get('content-type')?.includes('html')) bufs.set(n, await ac!.decodeAudioData(await r.arrayBuffer())) } catch { /* silent when missing */ } }
/** Starting sound takes a moment on slow phones, so it waits until the first tap's own animation is over. */
let waking = false
export const unlock = () => { if (waking || typeof AudioContext === 'undefined') return; waking = true; setTimeout(() => { ac = new AudioContext(); RECORDED.forEach(load) }, 900) }
/* Built-in sounds, used until recorded files exist in public/sfx. */
const synth = (n: Sfx): AudioBuffer => {
  const r = ac!.sampleRate, L = { tick: .035, wrench: .42, roll: .9, thud: .28, done: .55 }[n], b = ac!.createBuffer(1, Math.ceil(r * L), r), d = b.getChannelData(0); let lp = 0
  for (let i = 0; i < d.length; i++) {
    const t = i / r, k = t / L, w = Math.random() * 2 - 1
    if (n === 'tick') d[i] = (w * .5 + Math.sin(t * 13800)) * Math.exp(-t * 190) * .7
    else if (n === 'thud') d[i] = Math.sin(2 * Math.PI * (95 * t - 90 * t * t)) * Math.exp(-t * 17)
    else if (n === 'roll') { lp += (w - lp) * .035; d[i] = lp * 3.2 * Math.sin(Math.PI * k) ** 1.5 * (.7 + .3 * Math.sin(t * 95)) }
    else if (n === 'wrench') { lp += (w - lp) * .4; d[i] = lp * (Math.sin(t * 2 * Math.PI * 27) > .1 ? 1 : .16) * Math.min(1, k * 14) * (1 - k) ** .6 * .75 }
    else { const u = t < .17 ? t : t - .21, on = u >= 0 && (t < .17 || t >= .21), e = on ? Math.min(1, u * 90) * Math.min(1, ((t < .17 ? .17 : L - .21) - u) * 22) : 0; d[i] = (Math.sin(t * 2 * Math.PI * 494) + Math.sin(t * 2 * Math.PI * 622) * .8 + Math.sin(t * 2 * Math.PI * 988) * .25) * .3 * Math.max(0, e) }
  }
  return b
}
export const play = (n: Sfx, vol = .5, rate = 1) => {
  if (!get().sound || !ac) return; if (ac.state === 'suspended') ac.resume(); let b = bufs.get(n); if (!b) { b = synth(n); bufs.set(n, b) }
  const s = ac.createBufferSource(), g = ac.createGain(); s.buffer = b; s.playbackRate.value = rate; g.gain.value = vol; s.connect(g).connect(ac.destination); s.start()
}
export const buzz = (p: number | number[] = 8) => { try { if (navigator.userActivation?.hasBeenActive) navigator.vibrate?.(p) } catch { /* not supported */ } }
export const tick = () => { buzz(6); play('tick', .22, .95 + Math.random() * .1) }
export const bolt = () => { buzz([14, 18, 14, 18, 26]); play('wrench', .4) }
export const thud = () => { buzz(18); play('thud', .45) }
