import { MotionConfig, motion, AnimatePresence } from 'motion/react'
import { lazy, Suspense, useEffect, useState, type ComponentType } from 'react'
import { BenchControls } from './components/Bench'
import { Logo } from './components/Logo'
import { Rolling } from './components/things'
import { Icon, Pattern, Say, Tap, Toasts } from './components/ui'
import { calm, S, tick, unlock } from './lib/feel'
import { t } from './lib/i18n'
import { Layer, NavProvider, useNav, type Tab } from './lib/nav'
import { cartCount, useStore } from './lib/store'
import Home from './screens/Home'
import { Splash, Welcome } from './screens/Welcome'

type Page = ComponentType<{ arg?: string }>
const part = <K extends string>(f: () => Promise<Record<K, unknown>>, k: K) => lazy(() => f().then(m => ({ default: m[k] as Page })))
const find = () => import('./screens/Find'), shop = () => import('./screens/Shop'), prod = () => import('./screens/Product'), cart = () => import('./screens/Cart'), chk = () => import('./screens/Checkout'), ord = () => import('./screens/Orders'), acc = () => import('./screens/Account')
const PAGES: Record<string, Page> = {
  search: part(find, 'Search'), size: part(find, 'Size'), scan: part(find, 'Scan'), addcar: part(find, 'AddCar'), garage: part(find, 'Garage'), brands: part(shop, 'Brands'), compare: part(shop, 'Compare'), saved: part(shop, 'Saved'), product: part(prod, 'default'), cart: part(cart, 'default'),
  checkout: part(chk, 'default'), pay: part(chk, 'Pay'), waiting: part(chk, 'Waiting'), done: part(chk, 'Done'), order: part(ord, 'OrderPage'), login: part(acc, 'Login'), addresses: part(acc, 'Addresses'), help: part(acc, 'Help'), privacy: part(acc, 'Privacy'),
}
const TABS: Record<Tab, Page> = { home: Home as Page, shop: part(shop, 'default'), orders: part(ord, 'default'), account: part(acc, 'default') }
const KEYS: Tab[] = ['home', 'shop', 'orders', 'account']
const Load = () => <div className="screen" style={{ placeItems: 'center', display: 'grid' }}><Rolling /></div>

function Body() {
  const nav = useNav(); const lang = useStore(s => s.lang); const seen = useStore(s => s.seen), off = useStore(s => s.bench.offline), cartN = useStore(cartCount); const [splash, setSplash] = useState(() => !sessionStorage.getItem('splash')), [was, setWas] = useState<Tab[]>([nav.tab]), [net, setNet] = useState(navigator.onLine)
  useEffect(() => { setWas(w => w.includes(nav.tab) ? w : [...w, nav.tab]) }, [nav.tab])
  useEffect(() => { document.documentElement.lang = lang; document.title = 'Tyre It' }, [lang])
  useEffect(() => { const f = () => setNet(navigator.onLine); addEventListener('online', f); addEventListener('offline', f); addEventListener('pointerdown', unlock, { once: true }); const id = setTimeout(() => [find, shop, prod, cart, chk, ord, acc].forEach(x => x()), 2600); return () => { removeEventListener('online', f); removeEventListener('offline', f); clearTimeout(id) } }, [])
  const live = nav.stack.filter(r => !r.leaving), covered = live.length > 0, at = KEYS.indexOf(nav.tab); const label: Record<Tab, [string, string]> = { home: ['home', t('Home')], shop: ['shop', t('Shop')], orders: ['box', t('Orders')], account: ['user', t('Account')] }
  return <>
    {!seen ? <Welcome key={lang} /> : <>
      <div className={`under ${covered ? 'back' : ''}`} inert={covered}>{KEYS.filter(k => was.includes(k) || k === nav.tab).map(k => { const P = TABS[k], on = k === nav.tab, i = KEYS.indexOf(k); return <motion.main key={k} className="tabpane" inert={!on} initial={calm() ? false : { x: i > at ? '100%' : i < at ? '-100%' : i === 0 ? 0 : '40%' }} animate={{ x: on ? '0%' : i < at ? '-32%' : '32%', opacity: on ? 1 : 0 }} transition={calm() ? { duration: 0 } : { x: { type: 'spring', stiffness: 380, damping: 36 }, opacity: { duration: .16 } }} style={{ zIndex: on ? 1 : 0, visibility: on ? 'visible' : undefined }}><Suspense fallback={<Load />}><P /></Suspense></motion.main> })}
        <nav className="nav" aria-label={t('Main')}>{KEYS.map(k => <Tap key={k} squash={.9} aria-current={nav.tab === k ? 'page' : undefined} onClick={() => { if (nav.tab === k) document.querySelector(`.tabpane:not([inert]) .scroll`)?.scrollTo({ top: 0, behavior: calm() ? 'auto' : 'smooth' }); else { tick(); nav.setTab(k) } }}>{nav.tab === k && <motion.i className="pill" layoutId="pill" transition={calm() ? { duration: 0 } : { type: 'spring', stiffness: 420, damping: 30 }} />}<motion.span animate={k === 'shop' ? { rotate: nav.tab === k ? 180 : 0 } : { y: nav.tab === k ? [0, -5, 0] : 0 }} transition={{ duration: .4 }}><Icon n={label[k][0]} s={25} /></motion.span><span>{label[k][1]}</span></Tap>)}</nav></div>
      <Suspense fallback={null}>{nav.stack.map(r => { const P = PAGES[r.name]; const k = live.indexOf(r); return <Layer key={r.id} route={r} top={k === live.length - 1}>{P ? <Suspense fallback={<Load />}><P arg={r.arg} /></Suspense> : <Missing />}</Layer> })}</Suspense>
    </>}
    <AnimatePresence>{(off || !net) && seen && <motion.div className="offline" role="status" initial={{ y: -80, x: '-50%' }} animate={{ y: 0, x: '-50%' }} exit={{ y: -80, x: '-50%' }} transition={S.snap}>{t('You are offline')}</motion.div>}</AnimatePresence>
    {splash && <Splash onDone={() => { sessionStorage.setItem('splash', '1'); setSplash(false) }} />}<span className="sr">{cartN}</span></>
}
const Missing = () => { const nav = useNav(); return <div className="screen"><div className="scroll c" style={{ paddingTop: 120 }}><h2>{t('This road ends here')}</h2><button className="btn" style={{ marginTop: 20 }} onClick={() => nav.home()}>{t('Home')}</button></div></div> }
export default function App() {
  const c = useStore(s => s.bench.calm); const time = new Date().toLocaleTimeString('en-IN', { hour: 'numeric', minute: '2-digit', hour12: false })
  return <MotionConfig reducedMotion={c ? 'always' : 'user'}><NavProvider><div className="stage">
    <aside className="side" lang="en"><Pattern o={.13} color="var(--maroon)" /><Logo h={92} color="var(--butter)" dotColor="var(--rubber)" /><h2 style={{ fontSize: 'clamp(34px,3.600vw,54px)', letterSpacing: '-.045em' }}>Find it.<br />Fit it.<br />Tyre it.</h2><p style={{ fontWeight: 550, fontSize: 18 }}>The customer app, working. Prices, fitment and stock are sample data, and no money moves.</p><Say rot={-5} size={27}>go on, spin things</Say></aside>
    <div className="phone"><div id="app"><Toasts><Body /></Toasts><div className="status" aria-hidden><span>{time}</span><span>5G</span></div></div></div>
    <aside className="bench"><h3>Test bench</h3><BenchControls /></aside></div></NavProvider></MotionConfig>
}
