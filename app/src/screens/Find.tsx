import { AnimatePresence, motion } from 'motion/react'
import { useEffect, useLayoutEffect, useMemo, useRef, useState } from 'react'
import { Car, CarIn, Tyre3D, TyreCard } from '../components/things'
import { BackBtn, Btn, Doodle, Icon, Num, Pattern, Pen, Say, Shout, Tap, Tick, Top, useToast } from '../components/ui'
import { SIZES, TYRES, parseSize } from '../data/catalog'
import { VEHICLES, vehicleById } from '../data/vehicles'
import { bolt, calm, S, tick } from '../lib/feel'
import { t } from '../lib/i18n'
import { useNav } from '../lib/nav'
import { activeCar, carName, carSize } from '../lib/rules'
import { NONE, searchAll, setFilter } from '../lib/shop'
import { set, uid, useStore } from '../lib/store'
import { VIEWS } from '../lib/views'

/* ------------------------------------------------------------------ Search */
export function Search() {
  const nav = useNav(); const [q, setQ] = useState(''); const ref = useRef<HTMLInputElement>(null); const r = useMemo(() => searchAll(q), [q])
  useEffect(() => { const id = setTimeout(() => ref.current?.focus({ preventScroll: true }), 420); return () => clearTimeout(id) }, [])
  const none = q.trim().length > 1 && !r.tyres.length && !r.cars.length && !r.brands.length
  return <div className="screen"><header className="top"><BackBtn n="x" /><label className="field f1" style={{ minHeight: 52 }}><Icon n="search" /><input ref={ref} value={q} onChange={e => setQ(e.target.value)} enterKeyHint="search" placeholder={t('Try 185 65 15')} aria-label={t('Search by size, brand or car')} style={{ height: 50 }} />{q && <Tap aria-label={t('Clear')} onClick={() => { setQ(''); ref.current?.focus() }}><Icon n="x" /></Tap>}</label></header>
    <div className="scroll">
      {!q.trim() && <><Tap className="tile t-red" style={{ height: 156 }} onClick={el => nav.go('scan', undefined, el)}><h2 style={{ maxWidth: 190 }}>{t('Read it off the tyre')}</h2><p className="s" style={{ marginTop: 8, maxWidth: 170 }}>{t('The size is printed on the side')}</p><Doodle n="look" w={118} style={{ right: 18, top: 22 }} /></Tap>
        <h3 style={{ margin: '24px 4px 11px' }}>{t('Sizes people ask for')}</h3><div className="row g6 wrap">{SIZES.map(s => <Tap key={s} className="chip" onClick={() => setQ(s)}>{s}</Tap>)}</div>
        <h3 style={{ margin: '24px 4px 11px' }}>{t('Cars')}</h3><div className="row g6 wrap">{VEHICLES.map(v => <Tap key={v.id} className="chip" onClick={() => setQ(v.model)}>{v.model}</Tap>)}</div></>}
      {r.size && <motion.div layout className={`tile ${r.stocked ? 't-marigold' : 't-blush'}`} style={{ marginBottom: 6 }}><div className="big" style={{ fontSize: 46 }}>{r.size}</div><p style={{ marginTop: 6, fontWeight: 600 }}>{r.stocked ? t('{n} tyres in this size', { n: r.tyres.length }) : t('We do not stock this size yet.')}</p>{r.stocked && <Pen n="under" w={150} delay={.1} color="var(--red)" style={{ position: 'absolute', left: 20, top: 62 }} />}</motion.div>}
      {r.cars.map(v => <Tap key={v.id} className="tile t-white" style={{ height: 104, marginBottom: 6 }} onClick={el => nav.go('addcar', v.id, el)}><h3>{v.make} {v.model}</h3><p className="s mute" style={{ marginTop: 4 }}>{t('Find tyres for this car')}</p><div style={{ position: 'absolute', right: -14, bottom: 4, width: 178 }}><Car img={v.img} /></div></Tap>)}
      {!!r.tyres.length && <div className="pgrid" style={{ marginTop: 6 }}>{r.tyres.slice(0, 12).map((x, i) => <TyreCard key={x.sku} x={x} i={i} />)}</div>}
      {none && <div className="c col" style={{ alignItems: 'center', padding: '46px 20px' }}><Doodle n="look" w={150} style={{ position: 'static' }} delay={0} /><h2 style={{ marginTop: 18 }}>{t('Nothing by that name')}</h2><p style={{ margin: '10px 0 18px' }}>{t('Try the numbers on your tyre, like 185/65 R15.')}</p><Btn onClick={el => nav.go('size', undefined, el)}>{t('Choose a size')}</Btn></div>}
    </div></div>
}

/* ------------------------------------------------------------------ Size: roll the numbers, the tyre changes shape */
function Reel({ vals, v, on, label, unit }: { vals: number[]; v: number; on: (n: number) => void; label: string; unit: string }) {
  const H = 58; const ref = useRef<HTMLDivElement>(null); const live = useRef(vals.indexOf(v)); const lock = useRef(false)
  const first = useRef(true)
  useLayoutEffect(() => { ref.current!.scrollTop = vals.indexOf(v) * H }, [])
  useEffect(() => { if (first.current) { first.current = false; return } const el = ref.current!, i = vals.indexOf(v); if (Math.round(el.scrollTop / H) !== i) { lock.current = true; live.current = i; el.scrollTo({ top: i * H, behavior: calm() ? 'auto' : 'smooth' }); setTimeout(() => { lock.current = false }, 450) } }, [v])
  return <div className="f1"><div className="s b c" style={{ marginBottom: 7 }}>{label}</div><div style={{ position: 'relative', height: H * 3, borderRadius: 24, background: 'rgba(255,255,255,.13)', overflow: 'hidden' }}>
    <div style={{ position: 'absolute', left: 5, right: 5, top: H + 1, height: H - 2, borderRadius: 18, background: 'var(--butter)' }} />
    <div ref={ref} role="spinbutton" tabIndex={0} aria-label={label} aria-valuenow={v} aria-valuemin={vals[0]} aria-valuemax={vals[vals.length - 1]} aria-valuetext={`${v} ${unit}`} onKeyDown={e => { const d = e.key === 'ArrowUp' ? 1 : e.key === 'ArrowDown' ? -1 : 0; if (d) { e.preventDefault(); const n = vals[vals.indexOf(v) + d]; if (n) on(n) } }}
      onScroll={e => { const i = Math.max(0, Math.min(vals.length - 1, Math.round(e.currentTarget.scrollTop / H))); if (i !== live.current && !lock.current) { live.current = i; tick(); on(vals[i]) } }} style={{ position: 'absolute', inset: 0, overflowY: 'scroll', scrollSnapType: 'y mandatory', scrollbarWidth: 'none', padding: `${H}px 0`, overscrollBehavior: 'contain' }}>
      {vals.map(n => <button key={n} tabIndex={-1} onClick={() => on(n)} style={{ display: 'block', width: '100%', height: H, scrollSnapAlign: 'center', textAlign: 'center', fontWeight: 800, fontSize: n === v ? 32 : 23, letterSpacing: '-.03em', color: n === v ? 'var(--maroon)' : '#fff', opacity: n === v ? 1 : .9, transition: 'font-size .18s' }}>{n}</button>)}</div></div></div>
}
const uniq = (k: 'w' | 'p' | 'r') => [...new Set(SIZES.map(s => parseSize(s)![k]))].sort((a, b) => a - b); const WS = uniq('w'), PS = uniq('p'), RS = uniq('r')
export function Size({ arg }: { arg?: string }) {
  const nav = useNav(); const car = useStore(activeCar); const start = parseSize(arg ?? carSize(car) ?? '185/65 R15') ?? { w: 185, p: 65, r: 15 }; const [d, setD] = useState(start)
  const size = `${d.w}/${d.p} R${d.r}`, list = TYRES.filter(x => x.size === size); const near = SIZES.filter(s => parseSize(s)!.w === d.w)
  const dia = Math.round(d.r * 25.400 + 2 * d.w * d.p / 100)
  return <div className="screen on-dark" style={{ '--bg': 'var(--red)', '--fg': '#fff' } as React.CSSProperties}><Pattern o={.1} color="var(--maroon)" /><Top title={t('I know my size')} />
    <div className="col f1" style={{ minHeight: 0, padding: '0 14px', position: 'relative' }}>
      <div className="f1" style={{ position: 'relative', minHeight: 150 }}><Tyre3D brand="ceat" w={d.w} p={d.p} r={d.r} text={`${d.w}/${d.p} R${d.r}|tyre it`} view={VIEWS.hero} absolute style={{ position: 'absolute', inset: 0 }} label={t('A tyre in size {s}', { s: size })} /><Say size={23} rot={-8} delay={1} style={{ position: 'absolute', right: 8, top: 4, color: 'var(--butter)' }}>{t('drag me')}</Say></div>
      <div className="row between" style={{ margin: '4px 6px 12px' }}><span className="big" style={{ fontSize: 40 }}>{size}</span><span className="s b" style={{ textAlign: 'right' }}>{t('{n} cm tall', { n: Math.round(dia / 10) })}<br />{t('{n} cm wide', { n: (d.w / 10).toFixed(1) })}</span></div>
      <div className="row g6"><Reel vals={WS} v={d.w} on={w => setD(x => ({ ...x, w }))} label={t('Width')} unit="mm" /><Reel vals={PS} v={d.p} on={p => setD(x => ({ ...x, p }))} label={t('Side height')} unit="%" /><Reel vals={RS} v={d.r} on={r => setD(x => ({ ...x, r }))} label={t('Rim')} unit="inch" /></div>
      <div style={{ minHeight: 62, display: 'flex', alignItems: 'center' }}>{!list.length && <div className="row g6 wrap" style={{ padding: '8px 0' }}><span className="s b">{t('We stock these near it:')}</span>{(near.length ? near : SIZES.slice(0, 3)).map(s => <Tap key={s} className="chip" style={{ color: 'var(--maroon)' }} onClick={() => { bolt(); setD(parseSize(s)!) }}>{s}</Tap>)}</div>}</div>
    </div>
    <div className="bar"><Btn full kind="cream" disabled={!list.length} onClick={() => { setFilter({ ...NONE, size, mine: false }); nav.home('shop') }}>{list.length ? t('See {n} tyres', { n: list.length }) : t('Not in stock in Jhansi')}</Btn></div></div>
}

/* ------------------------------------------------------------------ Sidewall scan (demo, clearly labelled) */
export function Scan() {
  const nav = useNav(); const [st, setSt] = useState<'aim' | 'read' | 'got'>('aim')
  useEffect(() => { if (st !== 'read') return; const id = setTimeout(() => { bolt(); setSt('got') }, calm() ? 500 : 2100); return () => clearTimeout(id) }, [st])
  return <div className="screen on-dark" style={{ '--bg': 'var(--rubber)', '--fg': 'var(--butter)' } as React.CSSProperties}><Top title={t('Read the sidewall')} />
    <div className="scroll"><div style={{ position: 'relative', aspectRatio: '667/900', borderRadius: 28, overflow: 'hidden', background: '#2b2522' }}>
      <motion.div style={{ position: 'absolute', inset: 0 }} animate={{ scale: st === 'aim' ? 1 : 1.08 }} transition={S.soft}><img src="/img/sidewall.webp" alt={t('Close view of a tyre sidewall')} style={{ width: '100%', height: '100%', objectFit: 'cover' }} /></motion.div>
      <motion.div aria-hidden style={{ position: 'absolute', left: '4%', right: '4%', top: '36%', height: '24%', color: st === 'got' ? '#7BE0AE' : 'var(--butter)' }} animate={{ scale: st === 'got' ? .96 : 1 }} transition={S.pop}>{[[0, 0], [1, 0], [1, 1], [0, 1]].map(([x, y], i) => <i key={i} style={{ position: 'absolute', width: 34, height: 34, [x ? 'right' : 'left']: 0, [y ? 'bottom' : 'top']: 0, borderStyle: 'solid', borderColor: 'currentColor', borderWidth: `${y ? 0 : 5}px ${x ? 5 : 0}px ${y ? 5 : 0}px ${x ? 0 : 5}px`, borderRadius: `${!x && !y ? 14 : 0}px ${x && !y ? 14 : 0}px ${x && y ? 14 : 0}px ${!x && y ? 14 : 0}px` }} />)}
        {st === 'read' && <motion.i style={{ position: 'absolute', left: 8, right: 8, height: 4, borderRadius: 2, background: 'var(--red)' }} animate={{ top: ['4%', '94%', '4%'] }} transition={{ duration: 1.300, repeat: Infinity, ease: 'easeInOut' }} />}</motion.div>
      <div style={{ position: 'absolute', left: 12, right: 12, top: 12, background: 'rgba(26,22,20,.88)', borderRadius: 18, padding: '11px 14px' }} className="s b">{t('Demo picture. The live camera is switched on in the phone app build.')}</div>
      <AnimatePresence>{st === 'got' && <motion.div className="tile t-marigold" style={{ position: 'absolute', left: 10, right: 10, bottom: 10, width: 'auto' }} initial={{ y: 200 }} animate={{ y: 0 }} transition={S.drop}><div className="row between"><div><p className="s b">{t('We read')}</p><div className="big" style={{ fontSize: 42 }}>185/65 R15</div></div><Tick s={44} /></div></motion.div>}</AnimatePresence>
    </div><div className="row g6 mt">{[['185', t('Width')], ['65', t('Side height')], ['15', t('Rim')]].map(([a, b]) => <div key={a} className="f1 c" style={{ background: 'rgba(255,255,255,.1)', borderRadius: 22, padding: '14px 6px' }}><b className="big" style={{ fontSize: 30 }}>{a}</b><div className="s">{b}</div></div>)}</div></div>
    <div className="bar">{st === 'got' ? <Btn full onClick={() => nav.swap('size', '185/65 R15')}>{t('Use this size')}</Btn> : <Btn full disabled={st === 'read'} onClick={() => setSt('read')}><Icon n="scan" />{st === 'read' ? t('Reading…') : t('Try the demo scan')}</Btn>}</div></div>
}

/* ------------------------------------------------------------------ Pick a car */
const TINT: Record<string, string> = { swift: 'var(--marigold)', baleno: '#FFD98C', wagonr: 'var(--mint)', creta: 'var(--red)', nexon: 'var(--blush)' }
export function AddCar({ arg }: { arg?: string }) {
  const nav = useNav(), toast = useToast(); const [i, setI] = useState(Math.max(0, VEHICLES.findIndex(v => v.id === arg))); const v = VEHICLES[i]; const [vr, setVr] = useState<number | null>(null); const [plate, setPlate] = useState(''), [km, setKm] = useState(''), [year, setYear] = useState(2022)
  const go = (n: number) => { tick(); setI((n + VEHICLES.length) % VEHICLES.length); setVr(null) }; useEffect(() => { if (v.variants.length === 1) setVr(0) }, [v])
  const dark = v.id === 'creta'; const badPlate = plate.length > 0 && !/^[A-Z]{2}\d{1,2}[A-Z]{0,3}\d{4}$/.test(plate)
  const save = () => { if (vr == null) return; bolt(); const id = uid('car'); set(s => ({ cars: [...s.cars, { id, vehicle: v.id, variant: vr, year, plate: plate || undefined, km: km || undefined }], car: id })); toast(t('{car} is in your garage', { car: v.model })); setFilter({ ...NONE }); nav.back() }
  return <motion.div className={`screen ${dark ? 'on-dark' : ''}`} animate={{ backgroundColor: TINT[v.id] }} initial={false} style={{ color: dark ? '#fff' : undefined }}><Top title={t('Pick my car')} />
    <div className="scroll" style={{ padding: 0 }}>
      <div style={{ position: 'relative', height: 292, overflow: 'hidden', touchAction: 'pan-y' }} onPointerDown={e => { const x = e.clientX; const up = (f: PointerEvent) => { removeEventListener('pointerup', up); if (Math.abs(f.clientX - x) > 46) go(i + (f.clientX < x ? 1 : -1)) }; addEventListener('pointerup', up) }}>
        <AnimatePresence mode="popLayout" initial={false}><motion.h1 key={v.id} style={{ position: 'absolute', left: 18, top: 0, fontSize: 82, letterSpacing: '-.055em', lineHeight: .9 }} initial={calm() ? false : { y: 70, opacity: 0, fontStretch: '75%' }} animate={{ y: 0, opacity: 1, fontStretch: '100%' }} exit={{ y: -60, opacity: 0 }} transition={S.soft}><span style={{ display: 'block', fontSize: 23, letterSpacing: '-.02em', lineHeight: 1.300 }}>{v.make}</span>{v.model}</motion.h1></AnimatePresence>
        <div aria-hidden style={{ position: 'absolute', left: 0, right: 0, bottom: 0, height: 26, background: 'var(--maroon)' }} /><div style={{ position: 'absolute', left: '3%', right: '3%', bottom: 14 }}><AnimatePresence mode="popLayout"><motion.div key={v.id} exit={calm() ? { opacity: 0 } : { x: 460, transition: { duration: .4, ease: 'easeIn' } }}><CarIn img={v.img} from={-460} delay={.05} /></motion.div></AnimatePresence></div></div>
      <div style={{ background: 'var(--maroon)', padding: '2px 14px 14px' }}><div className="hscroll">{VEHICLES.map((x, k) => <Tap key={x.id} className="chip" aria-pressed={k === i} style={{ background: k === i ? 'var(--butter)' : 'rgba(255,255,255,.14)', color: k === i ? 'var(--maroon)' : 'var(--butter)' }} onClick={() => go(k)}>{x.model}</Tap>)}</div></div>
      <div style={{ background: 'var(--butter)', color: 'var(--maroon)', padding: '20px 14px 20px', minHeight: 330, '--mc': 'var(--mute)' } as React.CSSProperties}><h3 style={{ margin: '0 4px 11px' }}>{t('Which version?')}</h3><div className="col g6" role="radiogroup" aria-label={t('Which version?')}>{v.variants.map((x, k) => <Tap key={v.id + k} role="radio" aria-checked={vr === k} squash={.98} className={`tile ${vr === k ? 't-maroon' : 't-white'}`} style={{ padding: '15px 18px', borderRadius: 22 }} onClick={() => { tick(); setVr(k) }}><div className="row between"><div><div className="b" style={{ fontSize: 19 }}>{x.name}</div><div className="s">{x.size}</div></div>{vr === k && <Tick />}</div></Tap>)}</div>
        <p className="s mute" style={{ margin: '9px 4px 0' }}>{t('Not sure? It is written on your registration card and the back of the car.')}</p>
        <span className="lab">{t('Year')}</span><div className="field" style={{ justifyContent: 'space-between', padding: '0 5px' }}><Tap className="ico" aria-label={t('Older')} disabled={year <= v.years[0]} onClick={() => { tick(); setYear(y => y - 1) }}><Icon n="minus" /></Tap><span className="big" style={{ fontSize: 26 }} aria-live="polite"><Num v={Math.max(year, v.years[0])} pre="" /></span><Tap className="ico" aria-label={t('Newer')} disabled={year >= v.years[1]} onClick={() => { tick(); setYear(y => Math.max(y, v.years[0]) + 1) }}><Icon n="plus" /></Tap></div>
        <div className="grid2"><div><label className="lab" htmlFor="pl">{t('Number plate')}</label><div className={`field ${badPlate ? 'bad' : ''}`}><input id="pl" placeholder="UP93AB1234" autoCapitalize="characters" maxLength={11} value={plate} onChange={e => setPlate(e.target.value.toUpperCase().replace(/[^A-Z0-9]/g, ''))} /></div></div><div><label className="lab" htmlFor="km">{t('Kilometres')}</label><div className="field"><input id="km" inputMode="numeric" placeholder="42000" maxLength={6} value={km} onChange={e => setKm(e.target.value.replace(/\D/g, ''))} /></div></div></div>
        {badPlate ? <p className="err">{t('That plate does not look right, like UP93AB1234.')}</p> : <p className="s mute" style={{ margin: '8px 4px' }}>{t('Both are optional.')}</p>}</div>
    </div><div className="bar" style={{ '--bg': 'var(--butter)' } as React.CSSProperties}><Btn full disabled={vr == null || badPlate} onClick={save}>{vr == null ? t('Choose the version') : t('This is my {car}', { car: v.model })}</Btn></div></motion.div>
}
export function Garage() {
  const nav = useNav(), toast = useToast(); const cars = useStore(s => s.cars), on = useStore(s => s.car)
  return <div className="screen"><Top title={t('My garage')} /><div className="scroll">
    {!cars.length && <div className="tile t-blush c" style={{ padding: '38px 20px' }}><Doodle n="wave" w={170} style={{ position: 'static', margin: '0 auto' }} /><Shout as="h2" style={{ marginTop: 18 }}>{t('Nobody parked here yet')}</Shout><p style={{ marginTop: 9 }}>{t('Add a car and we only show tyres that fit it.')}</p></div>}
    <div className="col g6"><AnimatePresence initial={false}>{cars.map(c => { const v = vehicleById(c.vehicle), a = c.id === on; return <motion.section key={c.id} layout exit={{ x: 440, opacity: 0 }} className={`tile ${a ? 't-marigold' : 't-white'}`} style={{ minHeight: 210 }}><div className="row between" style={{ alignItems: 'flex-start' }}><div><h2>{carName(c)}</h2><p className="s" style={{ marginTop: 6 }}>{v.variants[c.variant].name}, {c.year}<br /><b>{carSize(c)}</b>{c.plate && <><br />{c.plate}</>}</p></div>{a && <Tick s={32} />}</div>
      <div aria-hidden style={{ position: 'absolute', right: -20, bottom: 14, width: 214 }}>{a ? <CarIn img={v.img} from={300} /> : <Car img={v.img} />}</div><div className="row g6" style={{ position: 'absolute', left: 16, bottom: 16 }}>{!a && <Btn sm onClick={() => { bolt(); set({ car: c.id }) }}>{t('Use this car')}</Btn>}<Tap className="ico" style={{ background: 'rgba(255,255,255,.85)' }} aria-label={t('Remove {car}', { car: carName(c) })} onClick={() => { const was = { cars, car: on }; set(s => { const l = s.cars.filter(x => x.id !== c.id); return { cars: l, car: s.car === c.id ? l[0]?.id ?? null : s.car } }); toast(t('{car} removed', { car: carName(c) }), t('Undo'), () => set(was)) }}><Icon n="bin" /></Tap></div></motion.section> })}</AnimatePresence></div>
  </div><div className="bar"><Btn full onClick={el => nav.go('addcar', undefined, el)}><Icon n="plus" />{t('Add a car')}</Btn></div></div>
}
