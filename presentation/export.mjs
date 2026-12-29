// npm run export : one picture per slide, bound into a PDF. Chrome's own PDF output pixelates the tilted phones.
import { execFileSync } from 'node:child_process'
import { mkdtempSync, readdirSync, readFileSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { chromium } from 'playwright-chromium'

const dir = mkdtempSync(join(tmpdir(), 'besquare-'))
try {
  execFileSync('npx', ['--no-install', 'slidev', 'export', '--format', 'png', '--output', dir, '--timeout', '60000', '--wait', '700'], { stdio: 'inherit' })
  const files = readdirSync(dir).filter(f => f.endsWith('.png')).sort((a, b) => parseInt(a) - parseInt(b))
  const browser = await chromium.launch()
  const page = await browser.newPage()
  await page.setContent('<style>@page{size:1280px 720px;margin:0}body{margin:0}img{display:block;width:1280px;height:720px;break-after:page}img:last-child{break-after:auto}</style>')
  for (const f of files) {
    await page.evaluate(async (png) => {
      const picture = new Image()
      picture.src = png
      await picture.decode()
      const canvas = Object.assign(document.createElement('canvas'), { width: picture.width, height: picture.height })
      canvas.getContext('2d').drawImage(picture, 0, 0)
      const jpeg = new Image()
      jpeg.src = canvas.toDataURL('image/jpeg', 0.9) // the grain of the background makes PNG pages ten times heavier
      await jpeg.decode()
      document.body.append(jpeg)
    }, `data:image/png;base64,${readFileSync(join(dir, f), 'base64')}`)
  }
  await page.pdf({ path: 'BeSquare-Presentation.pdf', preferCSSPageSize: true, printBackground: true })
  await browser.close()
  console.log(`BeSquare-Presentation.pdf, ${files.length} pages`)
}
finally {
  rmSync(dir, { recursive: true, force: true })
}
