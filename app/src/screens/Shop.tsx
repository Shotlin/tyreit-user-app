import { AnimatePresence, motion } from 'motion/react'
import { useState, type CSSProperties } from 'react'
import { CartBtn } from '../components/common'
import { Dial, Img, PC_TINT, Price, stockText, TyreCard, loadText, speedText } from '../components/things'
import { BackBtn, Btn, Doodle, Icon, Pattern, Say, Sheet, Shout, Switch, Tap, Top, useAppSize, useToast } from '../components/ui'
import { BRANDS, SIZES, TYRES, brandById, tyreBySku, type BrandId, type Tyre } from '../data/catalog'
import { vehicleById } from '../data/vehicles'
import { bolt, calm, S, tick } from '../lib/feel'
import { t } from '../lib/i18n'
import { useNav } from '../lib/nav'
import { activeCar, carSize, fit, rupee } from '../lib/rules'
import { NONE, runFilter, setFilter, useFilter } from '../lib/shop'
import { set, setQty, useStore } from '../lib/store'

export const BG: Record<BrandId, { bg: string; fg: string }> = { ceat: { bg: 'var(--red)', fg: '#fff' }, apollo: { bg: 'var(--marigold)', fg: 'var(--maroon)' }, mrf: { bg: 'var(--mint)', fg: 'var(--maroon)' }, jk: { bg: 'var(--blush)', fg: 'var(--maroon)' }, bridgestone: { bg: 'var(--maroon)', fg: 'var(--butter)' } }
const flip = <T,>(l: T[], v: T) => l.includes(v) ? l.filter(x => x !== v) : [...l, v]

export default function Shop() {
  const nav = useNav(); const f = useFilter(), car = useStore(activeCar), cmp = useStore(s => s.compare), wish = useStore(s => s.wish.length); const [open, setOpen] = useState(false); const list = runFilter(f, car)
  const size = f.size ?? (f.mine && car ? carSize(car) : null); const more = f.uses.length + (f.stock ? 1 : 0) + (f.sort !== 'fit' ? 1 : 0)
  return <div className="screen"><header className="top"><h1 className="grow" style={{ fontSize: 36 }}>{t('Shop')}</h1><Tap className="ico" aria-label={t('Search')} onClick={() => nav.go('search')}><Icon n="search" /></Tap><Tap className="ico" aria-label={t('Saved tyres, {n}', { n: wish })} onClick={el => nav.go('saved', undefined, el, 'var(--blush)')}><Icon n="heart" /></Tap><CartBtn /></header>
    <div className="scroll withnav">
      <div className="tile t-marigold" style={{ padding: '17px 18px', minHeight: 128 }}><div style={{ maxWidth: 220 }}><AnimatePresence mode="popLayout" initial={false}><motion.div key={size ?? 'all'} initial={{ y: 30, opacity: 0 }} animate={{ y: 0, opacity: 1 }} exit={{ y: -30, opacity: 0 }} transition={S.soft} className="big" style={{ fontSize: 37 }}>{size ?? t('All sizes')}</motion.div></AnimatePresence><p className="s b" style={{ marginTop: 5 }}>{size && car && size === carSize(car) ? t('Right for your {car}', { car: vehicleById(car.vehicle).model }) : size ? t('Your chosen size') : t('Add a car to see only what fits')}</p></div>
        <div className="row g6" style={{ marginTop: 12 }}>{car && <Tap className={`chip ${f.mine && !f.size ? 'on' : 'ghost'}`} aria-pressed={f.mine && !f.size} onClick={() => setFilter({ mine: !(f.mine && !f.size), size: null })}>{t('Fits my {car}', { car: vehicleById(car.vehicle).model })}</Tap>}<Tap className="chip ghost" onClick={el => nav.go('size', size ?? undefined, el)}>{t('Change size')}</Tap>{!car && <Tap className="chip ghost" onClick={el => nav.go('addcar', undefined, el)}>{t('Add my car')}</Tap>}</div>
        <button aria-label={t('Spin for a brand')} onClick={e => nav.go('brands', undefined, e.currentTarget)} style={{ position: 'absolute', right: -46, top: -34, width: 134, zIndex: -1 }}><motion.span style={{ display: 'block' }} key={f.brands.join()} initial={calm() ? false : { rotate: -140 }} animate={{ rotate: 0 }} transition={S.soft}><Img n="tyre-side" /></motion.span></button></div>
      <div className="hscroll" style={{ marginTop: 6, marginBottom: 12 }}><Tap className={`chip ${more ? 'on' : ''}`} onClick={() => setOpen(true)}><Icon n="filter" s={20} />{more ? t('Filters, {n}', { n: more }) : t('Filters')}</Tap>{BRANDS.map(b => <Tap key={b.id} className={`chip ${f.brands.includes(b.id) ? 'on' : ''}`} aria-pressed={f.brands.includes(b.id)} onClick={() => { tick(); setFilter({ brands: flip(f.brands, b.id) }) }}>{b.name}</Tap>)}</div>
      {list.length ? <><p className="s b" style={{ margin: '0 4px 10px' }} aria-live="polite">{list.length === 1 ? t('1 tyre') : t('{n} tyres', { n: list.length })}</p><div className="pgrid">{list.map((x, i) => <TyreCard key={x.sku} x={x} i={i} />)}</div></>
        : <div className="tile t-blush c" style={{ padding: '34px 20px' }}><Doodle n="sleep" w={140} style={{ position: 'static', margin: '0 auto' }} /><h2 style={{ marginTop: 16 }}>{t('No tyre matches all of that')}</h2><p style={{ margin: '9px 0 16px' }}>{t('Loosen a filter and they will roll back in.')}</p><Btn onClick={() => setFilter({ ...NONE })}>{t('Clear filters')}</Btn></div>}
    </div>
    <AnimatePresence>{cmp.length > 0 && <motion.div initial={{ y: 170 }} animate={{ y: 0 }} exit={{ y: 170 }} transition={S.soft} style={{ position: 'absolute', left: 14, right: 14, bottom: 'calc(102px + var(--sab))', zIndex: 19 }}><CompareTray /></motion.div>}</AnimatePresence>
    <Sheet open={open} onClose={() => setOpen(false)} title={t('Filters')}>
      <span className="lab">{t('Mostly for')}</span><div className="row g6 wrap">{['City', 'Highway', 'Rain'].map(u => <Tap key={u} className={`chip ${f.uses.includes(u) ? 'on' : ''}`} aria-pressed={f.uses.includes(u)} onClick={() => { tick(); setFilter({ uses: flip(f.uses, u) }) }}>{t(u)}</Tap>)}</div>
      <span className="lab">{t('Size')}</span><div className="row g6 wrap">{SIZES.map(s => <Tap key={s} className={`chip ${f.size === s ? 'on' : ''}`} aria-pressed={f.size === s} onClick={() => { tick(); setFilter(f.size === s ? { size: null } : { size: s }) }}>{s}</Tap>)}</div>
      <span className="lab">{t('Order')}</span><div className="row g6 wrap">{([['fit', t('Best fit first')], ['low', t('Lowest price')], ['high', t('Highest price')]] as const).map(([k, n]) => <Tap key={k} className={`chip ${f.sort === k ? 'on' : ''}`} aria-pressed={f.sort === k} onClick={() => { tick(); setFilter({ sort: k }) }}>{n}</Tap>)}</div>
      <div className="row between" style={{ margin: '20px 4px' }}><b>{t('Only tyres available now')}</b><Switch on={f.stock} set={b => setFilter({ stock: b })} label={t('Only tyres available now')} /></div>
      <div className="row g6"><Btn kind="soft" onClick={() => setFilter({ ...NONE })}>{t('Clear')}</Btn><Btn className="f1" disabled={!list.length} onClick={() => setOpen(false)}>{list.length ? t('Show {n} tyres', { n: list.length }) : t('No match')}</Btn></div>
    </Sheet></div>
}
function CompareTray() {
  const nav = useNav(); const c = useStore(s => s.compare)
  return <div className="row g8" style={{ background: 'var(--rubber)', color: 'var(--butter)', borderRadius: 24, padding: 8 }}>{c.map(s => <Tap key={s} aria-label={t('Remove {x}', { x: tyreBySku(s).name })} onClick={() => set({ compare: c.filter(x => x !== s) })} style={{ width: 48, height: 52, background: 'rgba(255,255,255,.12)', borderRadius: 16, display: 'grid', placeItems: 'center' }}><Img n={tyreBySku(s).img} style={{ height: 42, filter: 'brightness(1.500)' }} /></Tap>)}<Btn sm className="f1" disabled={c.length < 2} onClick={el => nav.go('compare', undefined, el)}>{c.length < 2 ? t('Add one more') : t('Compare {n}', { n: c.length })}</Btn></div>
}

/* ------------------------------------------------------------------ Turn the tyre, the brand changes, the whole room changes */
export function Brands() {
  const nav = useNav(), toast = useToast(); const f = useFilter(), car = useStore(activeCar); const [b, setB] = useState<BrandId>(f.brands[0] ?? 'ceat'); const size = carSize(car) ?? '185/65 R15'; const x = TYRES.find(q => q.brand === b && q.size === size)!; const c = BG[b]; const { W: full, H } = useAppSize(); const W = Math.min(430, full), tall = H > 700, D = Math.min(W - 14, H * .56), low = Math.min(14, Math.max(-D * .13, H - 400 - D))
  return <motion.div className="screen" initial={false} animate={{ backgroundColor: c.bg.startsWith('var') ? { '--red': '#E0301E', '--marigold': '#FFB52E', '--mint': '#CFE8DC', '--blush': '#FFCFC8', '--maroon': '#4B0D16' }[c.bg.slice(4, -1)] : c.bg, color: c.fg === '#fff' ? '#ffffff' : c.fg.includes('butter') ? '#FFF0D2' : '#4B0D16' }} transition={{ duration: .35 }} style={{ overflow: 'hidden' }}><Pattern o={.09} />
    <header className="top"><BackBtn /><h3 className="grow">{t('Spin for a brand')}</h3><CartBtn /></header>
    <div style={{ padding: '4px 20px 0', position: 'relative', zIndex: 2 }}>
      <AnimatePresence mode="popLayout" initial={false}><motion.div key={b} initial={calm() ? false : { x: 130, opacity: 0, skewX: -14 }} animate={{ x: 0, opacity: 1, skewX: 0 }} exit={{ x: -130, opacity: 0 }} transition={{ type: 'spring', stiffness: 300, damping: 25 }}>
        <h1 style={{ fontSize: b === 'bridgestone' ? 57 : 74, letterSpacing: '-.055em', lineHeight: .95 }}>{brandById(b).name}</h1><p style={{ fontWeight: 600, fontSize: 19, marginTop: 5 }}>{t(brandById(b).line)}</p>
        <motion.div aria-hidden initial={calm() ? false : { x: 190, rotate: 160 }} animate={{ x: 0, rotate: 8 }} transition={{ ...S.soft, delay: .05 }} style={{ position: 'absolute', right: -6, top: 4, width: H > 780 ? 150 : 124 }}><Img n={`tyre-${b}`} /></motion.div>{tall && <div style={{ marginTop: 16 }}><b style={{ fontSize: 20 }}>{x.name}</b><div className="s">{x.size}, {t(x.use)}</div></div>}</motion.div></AnimatePresence>
      <div className="row between" style={{ marginTop: tall ? 12 : 8 }}><Price v={x.price} size={42} /><Btn sm kind={b === 'bridgestone' ? 'cream' : 'dark'} onClick={el => nav.go('product', x.sku, el, c.bg)}>{t('See this tyre')}</Btn></div>
      <div className="row g6" style={{ marginTop: 10 }}>{x.stock === 'out' ? <b className="s">{stockText(x)}</b> : <Tap className="s b" style={{ minHeight: 44, textDecoration: 'underline', textUnderlineOffset: 4 }} onClick={() => { bolt(); setQty(x.sku, 4); toast(t('Four {x} in your cart', { x: x.name }), t('See cart'), () => nav.go('cart')) }}>{t('Put four in the cart')}</Tap>}</div>
    </div>
    <div style={{ position: 'absolute', left: (W - D) / 2 + (full - W) / 2, bottom: low, width: D }}><Dial items={BRANDS.map(q => ({ id: q.id, label: q.name }))} value={b} onChange={setB} size={D} label={t('Brand dial. Use the arrow keys or drag.')} /></div>
    <Say size={25} rot={-14} delay={1} style={{ position: 'absolute', left: 14, bottom: low + D - 34, zIndex: 3 }}>{t('spin me!')}</Say></motion.div>
}

/* ------------------------------------------------------------------ Compare: differences light up */
export function Compare() {
  const nav = useNav(); const car = useStore(activeCar), ids = useStore(s => s.compare); const L = ids.map(tyreBySku); const [diff, setDiff] = useState(false); const low = Math.min(...L.map(x => x.price)); const size = new Set(L.map(x => x.size)).size > 1
  const rows: [string, (x: Tyre) => string][] = [[t('Size'), x => x.size], [t('Fits your car'), x => ({ fits: t('Yes'), no: t('No'), unknown: t('Add your car') })[fit(x, car)]], [t('Made for'), x => t(x.use)], [t('Tread'), x => t(x.pattern)], [t('Can carry'), loadText], [t('Top speed'), speedText], [t('Warranty'), x => t('{n} years', { n: x.warranty })], [t('Condition'), x => t(x.condition)], [t('Stock'), stockText], [t('Sold by'), x => t(brandById(x.brand).seller)]]
  if (L.length < 2) return <div className="screen"><Top title={t('Compare')} /><div className="scroll"><div className="tile t-blush c" style={{ padding: '34px 20px' }}><Doodle n="cool" w={130} style={{ position: 'static', margin: '0 auto' }} /><h2 style={{ marginTop: 16 }}>{t('Pick two or three tyres')}</h2><p style={{ margin: '9px 0 16px' }}>{t('Open a tyre and tap Compare.')}</p><Btn onClick={() => nav.home('shop')}>{t('Go to the shop')}</Btn></div></div></div>
  return <div className="screen"><Top title={t('Compare')} /><div className="scroll">
    {size && <div className="tile t-red g12" style={{ display: 'flex', alignItems: 'center', padding: '14px 16px', marginBottom: 6 }} role="alert"><Icon n="help" /><b className="s f1">{t('These are different sizes. Only one size can be right for your car.')}</b></div>}
    <div style={{ display: 'grid', gridTemplateColumns: `repeat(${L.length},1fr)`, gap: 6, position: 'sticky', top: 0, zIndex: 3, paddingBottom: 6, background: 'var(--butter)' }}><AnimatePresence>{L.map((x, i) => <motion.div layout key={x.sku} exit={{ y: -200, opacity: 0 }} initial={calm() ? false : { y: -260, rotate: -8 }} animate={{ y: 0, rotate: 0 }} transition={{ ...S.drop, delay: i * .08 }} className={`tile ${PC_TINT[x.brand]}`} style={{ padding: '12px 10px', borderRadius: 24, ...(x.brand === 'mrf' ? { '--bg': 'var(--mint)', '--fg': 'var(--maroon)' } as CSSProperties : {}) }}>
      <Tap aria-label={t('Remove {x}', { x: x.name })} onClick={() => set({ compare: ids.filter(q => q !== x.sku) })} style={{ position: 'absolute', right: 0, top: 0, width: 44, height: 44, display: 'grid', placeItems: 'center' }}><Icon n="x" s={20} /></Tap><Img n={x.img} style={{ height: 92, margin: '6px auto 8px' }} /><div className="xs b">{brandById(x.brand).name}</div><div className="b" style={{ lineHeight: 1.1 }}>{x.name}</div><div className="b" style={{ fontSize: 21, letterSpacing: '-.03em', marginTop: 4 }}>{rupee(x.price)}</div>{x.price === low && <span className="kalam" style={{ fontSize: 17 }}>{t('lowest')}</span>}</motion.div>)}</AnimatePresence></div>
    <div className="row between" style={{ margin: '12px 4px' }}><b>{t('Only show differences')}</b><Switch on={diff} set={setDiff} label={t('Only show differences')} /></div>
    <div className="col g6">{rows.map(([k, fn]) => { const v = L.map(fn), same = new Set(v).size === 1; if (diff && same) return null; return <motion.div layout key={k} className="tile" style={{ padding: '12px 14px', borderRadius: 20, '--bg': same ? '#fff' : '#FFE3AE' } as CSSProperties}><div className="xs mute">{k}</div><div style={{ display: 'grid', gridTemplateColumns: `repeat(${L.length},1fr)`, gap: 10, marginTop: 3 }}>{v.map((q, i) => <b key={i} className="s" style={{ overflowWrap: 'anywhere' }}>{q}</b>)}</div></motion.div> })}</div>
    <div style={{ display: 'grid', gridTemplateColumns: `repeat(${L.length},1fr)`, gap: 6, marginTop: 12 }}>{L.map(x => <Btn key={x.sku} sm style={{ padding: 0 }} aria-label={t('Open {x}', { x: x.name })} onClick={el => nav.go('product', x.sku, el, BG[x.brand].bg)}>{t('Open')}</Btn>)}</div>
  </div></div>
}
export function Saved() {
  const nav = useNav(); const w = useStore(s => s.wish)
  return <div className="screen"><Top title={t('Saved tyres')}><CartBtn /></Top><div className="scroll">{w.length ? <div className="pgrid">{w.map((s, i) => <TyreCard key={s} x={tyreBySku(s)} i={i} />)}</div> : <div className="tile t-blush c" style={{ padding: '38px 20px' }}><Doodle n="sleep" w={150} style={{ position: 'static', margin: '0 auto' }} /><Shout as="h2" style={{ marginTop: 18 }}>{t('Nothing saved yet')}</Shout><p style={{ margin: '9px 0 16px' }}>{t('Tap the heart on a tyre to keep it here.')}</p><Btn onClick={() => nav.home('shop')}>{t('Go to the shop')}</Btn></div>}</div></div>
}
