import { advance, patch, settle, stageOf } from '../lib/actions'
import { reset, set, setBench, useStore, type Bench } from '../lib/store'
/** Controls for whoever tests or presents the app. Not part of the customer product, so English only. */
export function BenchControls() {
  const b = useStore(s => s.bench), o = useStore(s => s.orders[0]), lang = useStore(s => s.lang)
  const Chip = ({ on, set: f, children }: { on: boolean; set: () => void; children: string }) => <button className={`chip ${on ? 'on' : 'ghost'}`} aria-pressed={on} style={{ minHeight: 44, padding: '0 13px', fontSize: 15 }} onClick={f}>{children}</button>
  const H = ({ children }: { children: string }) => <div className="s b" style={{ margin: '16px 0 7px' }}>{children}</div>
  return <div lang="en" data-bench><H>Next payment</H><div className="row g4 wrap">{(['success', 'pending', 'failed'] as Bench['pay'][]).map(k => <Chip key={k} on={b.pay === k} set={() => setBench({ pay: k })}>{k[0].toUpperCase() + k.slice(1)}</Chip>)}</div>
    <H>Conditions</H><div className="row g4 wrap"><Chip on={b.race} set={() => setBench({ race: !b.race })}>Last tyre just sold</Chip><Chip on={b.offline} set={() => setBench({ offline: !b.offline })}>Offline</Chip><Chip on={b.slow} set={() => setBench({ slow: !b.slow })}>Slow network</Chip><Chip on={b.calm} set={() => setBench({ calm: !b.calm })}>Less motion</Chip></div>
    <H>Language</H><div className="row g4"><Chip on={lang === 'en'} set={() => set({ lang: 'en' })}>English</Chip><Chip on={lang === 'hi'} set={() => set({ lang: 'hi' })}>हिंदी</Chip></div>
    <H>Latest order</H>{!o ? <p className="s mute">Place an order first.</p> : <div className="row g4 wrap">{o.pay === 'hold' && !o.ask && <><Chip on={false} set={() => patch(o.id, () => ({ ask: 'ok' }))}>Seller says yes</Chip><Chip on={false} set={() => patch(o.id, () => ({ ask: 'no' }))}>Seller says no</Chip></>}{o.pay === 'pending' && <><Chip on={false} set={() => settle(o.id, true)}>Bank says paid</Chip><Chip on={false} set={() => settle(o.id, false)}>Bank says failed</Chip></>}{o.pay === 'paid' && stageOf(o) && stageOf(o) !== 'completed' && <Chip on={false} set={() => advance(o.id)}>Move to next step</Chip>}<p className="xs mute" style={{ width: '100%' }}>{o.id}</p></div>}
    <H>Start again</H><Chip on={false} set={() => { reset(); location.hash = ''; location.reload() }}>Reset the demo</Chip></div>
}
