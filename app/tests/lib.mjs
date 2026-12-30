import { chromium } from 'playwright'
export const URL = process.env.APP ?? 'http://localhost:5180/'
export const swift = { id: 'c1', vehicle: 'swift', variant: 0, year: 2022, plate: 'UP93AB1234' }, addr = { id: 'a1', label: 'Home', name: 'Asha', phone: '9876543210', line: '12 Sipri Road, near the park', pin: '284001' }, user = { name: 'Asha', phone: '9876543210' }
export const launch = () => chromium.launch({ channel: 'chrome' })
export async function open(b, { seed = {}, route = 'home', w = 390, h = 844, calm = false, touch = true, fresh = false } = {}) {
  const c = await b.newContext({ viewport: { width: w, height: h }, hasTouch: touch, acceptDownloads: true, reducedMotion: calm ? 'reduce' : 'no-preference' }); const p = await c.newPage(); p.errs = []; p.setDefaultTimeout(9000)
  p.on('pageerror', e => p.errs.push(e.message)); p.on('console', m => m.type() === 'error' && p.errs.push(m.text()))
  await p.addInitScript(([s, fresh]) => { if (location.protocol === 'about:') return; if (!sessionStorage.t) { sessionStorage.t = 1; if (!fresh) { localStorage.tyreit = JSON.stringify({ v: 3, seen: true, ...s }); sessionStorage.splash = '1' } } }, [seed, fresh])
  await p.goto(URL + '#/' + route); await p.waitForSelector('.screen')
  p.top = () => p.locator('.layer:not([inert]), .under:not([inert]) .tabpane:not([inert])').last()
  p.tap = async (name, o = {}) => p.top().getByRole(o.role ?? 'button', { name, exact: o.exact ?? false }).first().click()
  p.on_ = n => p.waitForSelector(`.layer[data-screen="${n}"]:not([inert])`)
  p.state = () => p.evaluate(() => JSON.parse(localStorage.tyreit)); p.sees = async x => { await p.top().getByText(x).first().waitFor() }
  p.bench = b => p.evaluate(async b => { const m = await import('/src/lib/store.ts'); m.setBench(b) }, b)
  return p
}
export async function run(name, tests) {
  const b = await launch(); let ok = 0; const only = process.argv[2]
  const todo = Object.entries(tests).filter(([k]) => !only || k.includes(only)); const work = todo.slice()
  await Promise.all(Array.from({ length: 3 }, async () => { for (let t; t = work.shift();) { let p; const mk = async o => p = await open(b, o); try { await t[1](mk); if (p.errs.length) throw new Error('console: ' + p.errs[0]); ok++; console.log('ok  ', t[0]) } catch (e) { console.log('FAIL', t[0], '\n     ', e.message.split('\n').slice(0, 5).join(' | ').slice(0, 420)); await p?.screenshot({ path: `${process.env.OUT ?? '.'}/fail-${t[0].replace(/\W+/g, '-').slice(0, 30)}.png` }).catch(() => { }) } await p?.context().close() } }))
  await b.close(); console.log(`${name}: ${ok}/${todo.length}`); process.exitCode = ok === todo.length ? 0 : 1
}
export async function slide(p) { const h = p.top().getByRole('button', { name: /Slide to pay/ }); await h.waitFor(); await p.waitForTimeout(700); const a = await h.boundingBox(); await p.mouse.move(a.x + 34, a.y + 34); await p.mouse.down(); for (let i = 1; i <= 14; i++) await p.mouse.move(a.x + 34 + i * 23, a.y + 34); await p.mouse.up() }
