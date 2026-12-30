import { tyreBySku } from '../data/catalog'
import { SERVICES } from '../data/config'
import { rupee } from './rules'
import type { Order } from './store'
const esc = (s: string) => s.replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]!)
/** i >= 0: that seller's tyre invoice. i = -1: Tyre It's own service invoice. Two sellers, two legal documents (FIN-03). */
export const invoiceHtml = (o: Order, i: number) => {
  const q = o.subs.flatMap(x => x.lines).reduce((n, l) => n + l.qty, 0)
  const rows: [string, number][] = i >= 0 ? o.subs[i].lines.map(l => [`${l.qty} x ${tyreBySku(l.sku).name}, ${tyreBySku(l.sku).size}`, l.qty * l.price])
    : [...(o.bill.fitting ? [[`Fitting, ${q} tyres`, o.bill.fitting] as [string, number]] : []), ...SERVICES.filter(s => o.extras.includes(s.id)).map(s => [s.name, s.price * (s.per === 'tyre' ? q : 1)] as [string, number]), ...(o.bill.fee ? [[o.service === 'pickup' ? 'Car pickup and return' : 'Delivery', o.bill.fee] as [string, number]] : [])]
  const total = rows.reduce((n, r) => n + r[1], 0)
  return `<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>Sample invoice ${esc(o.id)}</title><style>body{font:16px/1.5 system-ui;color:#4B0D16;max-width:640px;margin:32px auto;padding:0 20px}h1{font-size:28px;margin:0}table{width:100%;border-collapse:collapse;margin:24px 0}td{padding:10px 0;border-bottom:1px solid #e9d5c5}td:last-child{text-align:right}.n{background:#FFF0D2;padding:12px 16px;border-radius:12px}</style><h1>${i >= 0 ? esc(o.subs[i].seller) : 'Tyre It'}</h1><p>${i >= 0 ? 'Tyre invoice' : 'Service invoice'}<br>Order ${esc(o.id)}, ${new Date(o.at).toLocaleDateString('en-IN')}</p><p class="n"><b>SAMPLE, not a tax invoice.</b> The GST number, invoice number and tax split come from the seller's billing system at launch.</p><table>${rows.map(r => `<tr><td>${esc(r[0])}<td>${rupee(r[1])}`).join('')}<tr><td><b>Total, GST included</b><td><b>${rupee(total)}</b></table>`
}
export const save = (name: string, html: string) => { const u = URL.createObjectURL(new Blob([html], { type: 'text/html' })); const a = document.createElement('a'); a.href = u; a.download = name; a.click(); setTimeout(() => URL.revokeObjectURL(u), 4000) }
