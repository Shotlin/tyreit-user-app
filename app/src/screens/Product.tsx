import { AnimatePresence, motion } from 'motion/react'
import { useRef, useState, type CSSProperties } from 'react'
import { CartBtn, PinSheet } from '../components/common'
import { Img, loadText, Price, speedText, Tyre3D, WheelPicker } from '../components/things'
import { BackBtn, Btn, Doodle, Icon, Pattern, Say, Tap, Tick, useToast } from '../components/ui'
import { brandById, deliveryDays, deliveryFee, tyreBySku } from '../data/catalog'
import { CONFIG, canPickup, zoneOf } from '../data/config'
import { vehicleById } from '../data/vehicles'
import { boxOf, useNav } from '../lib/nav'
import { bolt, calm, play, S, thud, tick } from '../lib/feel'
import { dayMonth, t } from '../lib/i18n'
import { activeCar, carSize, fit, rupee } from '../lib/rules'
import { NONE, setFilter } from '../lib/shop'
import { set, setQty, toggleWish, useStore } from '../lib/store'
import { VIEWS } from '../lib/views'
import { BG } from './Shop'

type V = 'hero' | 'tread' | 'side'
export default function Product({ arg }: { arg?: string }) {
  const x = tyreBySku(arg ?? ''); return x ? <Page key={x.sku} sku={x.sku} /> : <div className="screen"><header className="top"><BackBtn /></header><div className="scroll c"><h2 style={{ marginTop: 80 }}>{t('This tyre is no longer sold')}</h2></div></div>
}
function Page({ sku }: { sku: string }) {
  const nav = useNav(), toast = useToast(); const x = tyreBySku(sku), b = brandById(x.brand), c = BG[x.brand]
  const car = useStore(activeCar), pin = useStore(s => s.pin), inCart = useStore(s => s.cart.find(l => l.sku === sku)?.qty ?? 0), wish = useStore(s => s.wish.includes(sku)), cmp = useStore(s => s.compare)
  const [q, setQ] = useState(inCart || 4), [v, setV] = useState<V>('hero'), [pinO, setPin] = useState(false), [spec, setSpec] = useState(false), [fly, setFly] = useState<{ x: number; y: number; tx: number; ty: number } | null>(null); const buy = useRef<HTMLButtonElement>(null)
  const f = fit(x, car), out = x.stock === 'out', days = deliveryDays(x, pin), z = zoneOf(pin), fee = deliveryFee(q, pin); const eta = days ? new Date(Date.now() + days * 864e5) : null; const dark = x.brand === 'ceat' || x.brand === 'bridgestone'
  const add = () => {
    if (f === 'no' && !warned) { setWarn(true); return }
    setQty(sku, q); play('roll', .3)
    const a = boxOf(buy.current!), d = document.querySelector('.layer:not([inert]) #cartbtn') ?? document.getElementById('cartbtn'), e = d && boxOf(d); if (a && e && !calm()) { setFly({ x: a.x + a.w / 2 - 30, y: a.y - 6, tx: e.x - 6, ty: e.y - 6 }); setTimeout(() => { setFly(null); thud() }, 720) } else bolt()
  }
  const [warned, setWarn] = useState(false)
  const onCmp = () => { tick(); if (cmp.includes(sku)) set({ compare: cmp.filter(s => s !== sku) }); else if (cmp.length >= 3) toast(t('You can compare three tyres at once')); else { set({ compare: [...cmp, sku] }); toast(cmp.length ? t('Ready to compare') : t('Added. Pick one more to compare.'), cmp.length ? t('Compare') : undefined, () => nav.go('compare')) } }
  return <div className="screen" style={{ '--bg': 'var(--butter)' } as CSSProperties}>
    <div className="scroll" style={{ padding: 0 }}>
      <section className={dark ? 'on-dark' : ''} style={{ background: c.bg, color: c.fg, position: 'relative', isolation: 'isolate', borderRadius: '0 0 34px 34px', overflow: 'hidden' }}><Pattern o={.09} />
        <header className="top"><BackBtn /><span className="grow" /><Tap className="ico" aria-pressed={wish} aria-label={wish ? t('Remove from saved') : t('Save this tyre')} onClick={() => toggleWish(sku)}><Icon n="heart" style={{ fill: wish ? 'currentColor' : 'none' }} /></Tap><CartBtn /></header>
        <div style={{ padding: '0 20px' }}><p style={{ fontWeight: 700, fontSize: 19 }}>{b.name}</p><h1 style={{ fontSize: 'clamp(46px,15vw,62px)', letterSpacing: '-.05em', lineHeight: .92 }}>{x.name}</h1></div>
        <div style={{ position: 'relative', height: 322 }}><motion.div aria-hidden animate={{ opacity: v === 'side' ? 1 : 0 }} style={{ position: 'absolute', inset: 0, pointerEvents: 'none', zIndex: 2 }}><Marks w={x.w} p={x.p} r={x.r} /></motion.div>
          <Tyre3D brand={x.brand} w={x.w} p={x.p} r={x.r} text={`${b.name}|${x.size}`} view={VIEWS[v]} style={{ height: 322 }} label={t('{b} {x}, drag to turn', { b: b.name, x: x.name })} />
          {v === 'hero' && <Say size={24} rot={-9} delay={1.300} style={{ position: 'absolute', left: 18, bottom: 26, pointerEvents: 'none' }}>{t('drag me')}</Say>}</div>
        <div className="row g6" style={{ padding: '0 14px 18px', justifyContent: 'center' }} role="radiogroup" aria-label={t('View')}>{([['hero', t('Tyre')], ['tread', t('Tread')], ['side', t('Size')]] as const).map(([k, n]) => <Tap key={k} role="radio" aria-checked={v === k} onClick={() => { tick(); setV(k) }} className="chip" style={{ background: v === k ? (dark ? 'var(--butter)' : 'var(--maroon)') : 'rgba(128,30,20,.16)', color: v === k ? (dark ? 'var(--maroon)' : 'var(--butter)') : 'inherit' }}>{n}</Tap>)}</div>
      </section>
      <div style={{ padding: '6px 14px 26px', color: 'var(--maroon)' }} className="col g6">
        <section className="tile t-white"><div className="row between"><div><Price v={x.price} size={44} /><p className="s mute">{t('per tyre, GST included')}</p></div><div style={{ textAlign: 'right' }}><div className="b" style={{ fontSize: 20 }}>{x.size}</div><div className="s">{t(x.condition)}, {t('tubeless')}</div></div></div></section>
        <motion.section layout className={`tile ${f === 'fits' ? 't-mint' : f === 'no' ? 't-red' : 't-cream'}`} style={{ padding: '16px 18px' }}><div className="row g12"><Tick kind={f === 'fits' ? '' : f === 'no' ? 'no' : 'q'} s={38} /><div className="f1"><b style={{ fontSize: 19 }}>{f === 'fits' ? t('Fits your {car}', { car: vehicleById(car!.vehicle).model }) : f === 'no' ? t('Not for your {car}', { car: vehicleById(car!.vehicle).model }) : t('Does it fit your car?')}</b><p className="s">{f === 'fits' ? t('Exact match with the size listed for your version') : f === 'no' ? t('Your car needs {s}', { s: carSize(car)! }) : t('Tell us your car and we check the exact size')}</p></div>{f !== 'fits' && <Btn sm kind={f === 'no' ? 'cream' : ''} onClick={el => { if (f === 'no') { setFilter({ ...NONE }); nav.home('shop') } else nav.go('addcar', undefined, el) }}>{f === 'no' ? t('Show my size') : t('Check')}</Btn>}</div></motion.section>
        <section className="tile t-blush"><h2 style={{ marginBottom: 14 }}>{t('Which wheels?')}</h2><WheelPicker qty={q} setQty={setQ} brand={x.brand} /></section>
        <section className="tile t-white" style={{ padding: '18px 18px 8px' }}><div className="row between" style={{ marginBottom: 6 }}><h2>{t('Getting it')}</h2><Tap className="row g4 b s" style={{ minHeight: 44, color: 'var(--red-deep)' }} onClick={() => setPin(true)}><Icon n="pin" s={18} />{pin}</Tap></div>
          <Way n="spanner" h={t('Fitted at the showroom')} p={x.stock === 'in' ? t('Slots from tomorrow') : stockTextLong(x.stock)} v={t('from {p}', { p: rupee(CONFIG.fittingPerTyre * q) })} />
          <Way n="key" h={t('We collect the car')} p={canPickup(pin) ? t('Driver comes to {a}', { a: t(z!.area).split(',')[0] }) : t('Not in your area yet')} v={canPickup(pin) ? rupee(CONFIG.pickup.fee) : '—'} />
          <Way n="box" h={t('Delivered, not fitted')} p={eta && fee != null ? t('By {d}', { d: dayMonth(eta) }) : t('Not possible for this PIN or stock')} v={fee != null ? rupee(fee) : '—'} last /></section>
        <section className="tile t-cream"><div className="row g12" style={{ alignItems: 'flex-start' }}><div className="f1"><h3>{t(b.seller)}</h3><p className="s" style={{ marginTop: 6 }}>{t('The seller’s own invoice and a {n} year maker’s warranty come with every tyre.', { n: x.warranty })}</p></div><Doodle n="receipt" w={56} h={60} style={{ position: 'relative' }} /></div></section>
        <section className="tile t-white" style={{ padding: 0 }}><button aria-expanded={spec} onClick={() => { tick(); setSpec(!spec) }} style={{ width: '100%', padding: '18px 20px', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}><h2>{t('All the details')}</h2><motion.span animate={{ rotate: spec ? 180 : 0 }}><Icon n="down" /></motion.span></button><AnimatePresence initial={false}>{spec && <motion.div initial={{ height: 0 }} animate={{ height: 'auto' }} exit={{ height: 0 }} transition={S.soft} style={{ overflow: 'hidden' }}><div style={{ padding: '0 20px 16px' }}>{[[t('Tread'), t(x.pattern)], [t('Made for'), t(x.use)], [t('Can carry'), loadText(x)], [t('Top speed'), speedText(x)], [t('Load and speed code'), x.load + x.speed], [t('Made in'), t('Week {w}, {y}', { w: 44, y: 2026 })], [t('Type'), t('Tubeless radial')], [t('Returns'), t('Unused tyres within 7 days')]].map(([k, val]) => <div key={k} className="kv"><span className="mute">{k}</span><b>{val}</b></div>)}</div></motion.div>}</AnimatePresence></section>
        <section className="tile t-white"><h3>{t('No reviews yet')}</h3><p className="s" style={{ marginTop: 5 }}>{t('Only people who bought this tyre here can review it.')}</p></section>
        <Btn kind="soft" full onClick={onCmp}><Icon n="compare" />{cmp.includes(sku) ? t('Remove from compare') : t('Compare with another')}</Btn>
      </div></div>
    <div className="bar" style={{ color: 'var(--maroon)' }}><div style={{ minWidth: 104 }}><Price v={x.price * q} size={27} /><div className="xs mute">{q === 1 ? t('1 tyre') : t('{n} tyres', { n: q })}</div></div>
      <motion.div className="f1" animate={warned && f === 'no' ? { x: [0, -8, 8, -5, 0] } : {}}>{out ? <Btn full disabled>{t('Not available now')}</Btn> : inCart === q ? <Btn full kind="dark" ref={buy} onClick={el => nav.go('cart', undefined, el, 'var(--butter)')}>{t('Go to cart')}</Btn> : <Btn full ref={buy} onClick={add}>{f === 'no' && warned ? t('Add it anyway') : inCart ? t('Update to {n}', { n: q }) : t('Add to cart')}</Btn>}{warned && f === 'no' && inCart !== q && <p className="xs b" style={{ position: 'absolute', bottom: '100%', left: 14, right: 14, background: 'var(--red)', color: '#fff', borderRadius: 14, padding: '10px 14px' }} role="alert">{t('This will not fit your {car}. Buy it only for another car.', { car: vehicleById(car!.vehicle).model })}</p>}</motion.div></div>
    {fly && <motion.div aria-hidden style={{ position: 'absolute', left: 0, top: 0, width: 60, zIndex: 40, pointerEvents: 'none' }} initial={{ x: fly.x, y: fly.y, scale: 1 }} animate={{ x: [fly.x, fly.tx - 40, fly.tx], y: [fly.y, fly.y - 330, fly.ty], scale: [1, 1.250, .4], rotate: 720 }} transition={{ duration: .72, times: [0, .5, 1], ease: 'easeInOut' }}><Img n="tyre-side" /></motion.div>}
    <PinSheet open={pinO} onClose={() => setPin(false)} /></div>
}
const stockTextLong = (s: string) => s === 'confirm' ? t('After the seller confirms stock') : t('Not available now')
const Way = ({ n, h, p, v, last }: { n: string; h: string; p: string; v: string; last?: boolean }) => <div className="row g12" style={{ padding: '12px 0', borderBottom: last ? 0 : '2px solid var(--butter)' }}><span className="ico" style={{ width: 44, height: 44 }}><Icon n={n} s={22} /></span><div className="f1"><b>{h}</b><div className="s mute">{p}</div></div><b>{v}</b></div>
/** Measures drawn on the side view. */
function Marks({ w, p, r }: { w: number; p: number; r: number }) {
  const tag = (x: string, y: string, a: string, h: string) => <div style={{ position: 'absolute', left: x, top: y, background: 'var(--butter)', color: 'var(--maroon)', borderRadius: 14, padding: '7px 11px', lineHeight: 1.1 }}><b style={{ fontSize: 21, letterSpacing: '-.03em' }}>{a}</b><div className="xs">{h}</div></div>
  return <>{tag('41%', '41%', `R${r}`, t('rim, inches'))}{tag('4%', '5%', `${p}`, t('side height, %'))}{tag('70%', '78%', `${w}`, t('width, mm'))}</>
}
