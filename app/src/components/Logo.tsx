import { motion } from 'motion/react'
import { LETTERS } from './logoPaths'
const GAP = 40, CX = 1514 + GAP, CY = 202, R = 134
/* The dot of the i is a real tyre: shallow, dense tread, a bead line and an open centre. */
const dot = (() => {
  const n = 26, out: string[] = []
  for (let i = 0; i < n; i++) {
    const a = i / n * Math.PI * 2, s = Math.PI * 2 / n, pt = (t: number, r: number) => `${(r * Math.cos(t)).toFixed(1)} ${(r * Math.sin(t)).toFixed(1)}`
    out.push(`${i ? 'L' : 'M'}${pt(a, R)}A${R} ${R} 0 0 1 ${pt(a + s * .7, R)}L${pt(a + s * .78, R - 11)}L${pt(a + s * .92, R - 11)}`)
  }
  return out.join('') + `ZM62 0A62 62 0 1 0 -62 0A62 62 0 1 0 62 0Z`
})()
export const TyreDot = ({ color = 'var(--red)' }: { color?: string }) => <g><path d={dot} fill={color} fillRule="evenodd" /><circle r="98" fill="none" stroke="#fff" strokeOpacity=".42" strokeWidth="7" /></g>
export function Logo({ h = 28, color = 'var(--maroon)', dotColor = 'var(--red)', intro = false }: { h?: number; color?: string; dotColor?: string; intro?: boolean }) {
  return (
    <svg viewBox="292 58 1632 636" height={h} role="img" aria-label="tyre it" style={{ display: 'block', overflow: 'visible' }}>
      {LETTERS.map((l, i) => {
        const x = i > 3 ? GAP : 0
        return <motion.path key={i} d={l.d} fill={color} fillRule="evenodd" style={{ x, originX: '50%', originY: '100%', transformBox: 'fill-box' }}
          initial={intro ? { scaleY: 0, scaleX: 1.25 } : false} animate={intro ? { scaleY: [0, 1.12, 1, .74, 1.08, 1], scaleX: [1.25, .94, 1, 1.12, .97, 1] } : undefined}
          transition={{ duration: 1.35, times: [0, .2, .32, .5, .72, 1], delay: i * .075, ease: 'easeOut' }} />
      })}
      <g transform={`translate(${CX} ${CY})`}>
        {/* The tyre rolls over every letter (rotation = distance / radius) and drops onto the i. */}
        <motion.g initial={intro ? { x: -1560, y: -20 } : false} animate={intro ? { x: [-1560, -1090, -760, -330, 30, 0], y: [-20, -110, 0, -14, -150, 0] } : undefined}
          transition={{ duration: 1.25, times: [0, .24, .45, .66, .85, 1], delay: .42, ease: 'linear' }}>
          <motion.g initial={intro ? { rotate: -667 } : false} animate={intro ? { rotate: 0 } : undefined} transition={{ duration: 1.25, delay: .42, ease: [.3, .3, .4, 1] }} style={{ transformBox: 'fill-box', originX: '50%', originY: '50%' }}><TyreDot color={dotColor} /></motion.g>
        </motion.g>
      </g>
    </svg>
  )
}
