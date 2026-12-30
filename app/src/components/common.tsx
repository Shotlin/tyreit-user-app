import { AnimatePresence, motion } from 'motion/react'
import { useState } from 'react'
import { zoneOf } from '../data/config'
import { calm, S } from '../lib/feel'
import { t } from '../lib/i18n'
import { useNav } from '../lib/nav'
import { cartCount, set, useStore } from '../lib/store'
import { Btn, Icon, Sheet, Tap } from './ui'

export function CartBtn() {
  const nav = useNav(); const n = useStore(cartCount)
  return <Tap className="ico" id="cartbtn" aria-label={t('Cart, {n} tyres', { n })} onClick={el => nav.go('cart', undefined, el, 'var(--butter)')}>
    <motion.span key={n} initial={calm() ? false : { rotate: -16, y: -4 }} animate={{ rotate: 0, y: 0 }} transition={S.pop} style={{ display: 'block' }}><Icon n="cart" /></motion.span>
    <AnimatePresence>{n > 0 && <motion.span className="badge" initial={{ scale: 0 }} animate={{ scale: 1 }} exit={{ scale: 0 }} transition={S.pop}>{n}</motion.span>}</AnimatePresence></Tap>
}
export function PinSheet({ open, onClose }: { open: boolean; onClose: () => void }) {
  const pin = useStore(s => s.pin); const [v, setV] = useState(''); const z = zoneOf(v); const full = v.length === 6
  return <Sheet open={open} onClose={onClose} title={t('Where are you?')}>
    <p className="s mute" style={{ marginBottom: 12 }}>{t('Your PIN code tells us how fast we can reach you and what it costs.')}</p>
    <label className={`field ${full && !z ? 'bad' : ''}`}><Icon n="pin" /><input inputMode="numeric" autoComplete="postal-code" maxLength={6} placeholder={pin} aria-label={t('PIN code')} value={v} onChange={e => setV(e.target.value.replace(/\D/g, ''))} /></label>
    {full && !z && <p className="err" role="alert">{t('We do not deliver to {pin} yet. You can still book a fitting at our Jhansi showroom.', { pin: v })}</p>}
    {full && z && <p className="s ok" style={{ margin: '8px 4px' }}>{t('{area}, {km} km from the showroom', { area: t(z.area), km: z.km })}</p>}
    <div className="row g6 wrap" style={{ margin: '14px 0' }}>{['284001', '284002', '284003', '284128'].map(p => <Tap key={p} className={`chip ${v === p ? 'on' : ''}`} onClick={() => setV(p)}>{p}</Tap>)}</div>
    <Btn full disabled={!full} onClick={() => { set({ pin: v }); onClose() }}>{t('Use this PIN')}</Btn>
  </Sheet>
}
