// Renders every launcher, splash and web icon from the brand's icon.svg.
import { createRequire } from 'node:module'; import path from 'node:path'; import fs from 'node:fs'; import { fileURLToPath } from 'node:url'
const here = path.dirname(fileURLToPath(import.meta.url)), R = path.join(here, '..'), { chromium } = createRequire(path.join(R, '../app/package.json'))('playwright')
const svg = fs.readFileSync(path.join(R, '../app/public/icon.svg'), 'utf8').replace('translate(-1258 -46) scale(1)', 'translate(-930 6) scale(.785 .82)').replace('translate(256 172) scale(.9)', 'translate(256 152) scale(.81)'), b = await chromium.launch({ channel: 'chrome' }), p = await b.newPage()
const shot = async (file, size, { scale = 1, bg = null, round = 0, bare = false } = {}) => {
  await p.setViewportSize({ width: size, height: size }); const s = bare ? svg.replace(/<rect[^>]*\/>/, '') : svg
  await p.setContent(`<style>*{margin:0}html,body{background:transparent}div{width:${size}px;height:${size}px;display:grid;place-items:center;overflow:hidden;border-radius:${round * size}px;background:${bg ?? 'transparent'}}svg{width:${size * scale}px;height:${size * scale}px;display:block}</style><div>${s}</div>`)
  fs.mkdirSync(path.dirname(path.join(R, file)), { recursive: true }); await p.screenshot({ path: path.join(R, file), omitBackground: true })
}
const res = 'android/app/src/main/res/', RED = '#E0301E'
for (const [d, k] of [['mdpi', 1], ['hdpi', 1.5], ['xhdpi', 2], ['xxhdpi', 3], ['xxxhdpi', 4]]) {
  await shot(`${res}mipmap-${d}/ic_launcher.png`, 48 * k, { round: .23, bg: RED }); await shot(`${res}mipmap-${d}/ic_launcher_foreground.png`, 108 * k, { scale: .68, bare: true }); await shot(`${res}drawable-${d}/splash.png`, 132 * k, { scale: 1, bare: true })
}
await shot('web/icons/Icon-192.png', 192, { round: .23, bg: RED }); await shot('web/icons/Icon-512.png', 512, { round: .23, bg: RED }); await shot('web/icons/Icon-maskable-192.png', 192, { bg: RED, scale: .8, bare: true }); await shot('web/icons/Icon-maskable-512.png', 512, { bg: RED, scale: .8, bare: true }); await shot('web/favicon.png', 64, { round: .23, bg: RED })
await b.close()
