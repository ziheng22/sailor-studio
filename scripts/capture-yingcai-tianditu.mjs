/**
 * Capture Tianditu imagery of Yingcai campus (one screen).
 */
import { chromium } from "playwright"
import path from "node:path"
import fs from "node:fs"

const OUT_DIR = path.join(process.env.USERPROFILE, "Desktop", "英才校区平面图")
const OUT_PNG = path.join(OUT_DIR, "01-天地图影像底图.png")
const OUT_META = path.join(OUT_DIR, "capture-debug.json")

// 天元路 — 南门 — 西苑路 — 东风渠
const BOUNDS = {
  west: 113.6368,
  south: 34.8592,
  east: 113.6465,
  north: 34.8648,
}
const CENTER = { lon: 113.6416, lat: 34.8620 }
const ZOOM = 16.15

fs.mkdirSync(OUT_DIR, { recursive: true })
const log = []
const step = (m) => {
  console.log(m)
  log.push(m)
}

const browser = await chromium.launch({ headless: true, args: ["--lang=zh-CN"] })
const page = await (
  await browser.newContext({
    viewport: { width: 1920, height: 1080 },
    locale: "zh-CN",
  })
).newPage()

step("goto")
await page.goto("https://map.tianditu.gov.cn/", {
  waitUntil: "domcontentloaded",
  timeout: 120000,
})
await page.waitForFunction(() => window.singleMap?.getZoom, null, { timeout: 60000 })
await page.waitForTimeout(2000)

step("search campus")
const input = page.locator('input[placeholder*="搜索"]').first()
await input.fill("河南牧业经济学院英才校区")
await input.press("Enter")
await page.waitForTimeout(3000)

try {
  await page.getByText("郑州市", { exact: false }).first().click({ timeout: 3000 })
  step("郑州 filter")
  await page.waitForTimeout(2000)
} catch {}

try {
  await page.getByText("河南牧业经济学院英才校区", { exact: false }).first().click({ timeout: 4000 })
  step("result click")
  await page.waitForTimeout(3500)
} catch {}

step("switch imagery")
// Open map-type switcher then click 影像
try {
  await page.locator(".SwitchMap_switchMap__RutLJ").hover({ timeout: 3000 })
  await page.waitForTimeout(600)
} catch {}
try {
  await page.locator(".Head_iconLayer__1nZ-x").click({ timeout: 2000 })
  await page.waitForTimeout(600)
} catch {}

const imgClick = await page.evaluate(() => {
  const nodes = [...document.querySelectorAll("div,span,li,a,button,img")]
  // Prefer exact short labels
  const exact = nodes.find((el) => (el.textContent || "").trim() === "影像")
  if (exact) {
    exact.click()
    return { via: "exact-text", className: String(exact.className).slice(0, 80) }
  }
  // Thumbnail cards often have title/alt
  const byTitle = nodes.find((el) => /影像/.test(el.getAttribute?.("title") || el.getAttribute?.("alt") || ""))
  if (byTitle) {
    byTitle.click()
    return { via: "title" }
  }
  // SwitchMap children
  const box = document.querySelector(".SwitchMap_switchMap__RutLJ")
  if (box) {
    const kids = [...box.querySelectorAll("*")]
    const hit = kids.find((el) => /影像/.test(el.textContent || ""))
    if (hit) {
      hit.click()
      return { via: "switchMap-child", text: hit.textContent.trim().slice(0, 20) }
    }
    // click second card if three: 矢量/影像/地形
    const cards = [...box.children]
    if (cards.length >= 2) {
      cards[1].click()
      return { via: "switchMap-2nd-child", n: cards.length }
    }
  }
  return { via: "fail" }
})
step("imgClick " + JSON.stringify(imgClick))
await page.waitForTimeout(2500)

// Also try clicking visible "影像" via Playwright
try {
  await page.getByText("影像", { exact: true }).last().click({ timeout: 2000 })
  step("pw 影像")
} catch {}
await page.waitForTimeout(2000)

step("fit bounds")
const moved = await page.evaluate(
  ({ bounds, center, zoom }) => {
    const m = window.singleMap
    if (!m) return { ok: false }
    try {
      m.fitBounds(
        [
          [bounds.west, bounds.south],
          [bounds.east, bounds.north],
        ],
        { padding: 28, duration: 0 },
      )
    } catch {
      m.jumpTo({ center: [center.lon, center.lat], zoom })
    }
    return {
      ok: true,
      center: m.getCenter(),
      zoom: m.getZoom(),
      style: m.getStyle()?.name || m.getStyle()?.sprite || null,
      sources: Object.keys(m.getStyle()?.sources || {}).slice(0, 20),
    }
  },
  { bounds: BOUNDS, center: CENTER, zoom: ZOOM },
)
step("moved " + JSON.stringify(moved))

// Wait for imagery tiles
await page.waitForTimeout(6000)

// If style still looks vector-only, try setStyle via config URLs / layer visibility
const styleTune = await page.evaluate(() => {
  const m = window.singleMap
  if (!m?.getStyle) return null
  const style = m.getStyle()
  const layers = (style.layers || []).map((l) => l.id)
  const out = { layers: layers.slice(0, 40), toggled: [] }
  for (const id of layers) {
    const lower = id.toLowerCase()
    try {
      if (/img|image|sat|yx|遥感|aerial/.test(lower)) {
        m.setLayoutProperty(id, "visibility", "visible")
        out.toggled.push("show:" + id)
      }
      if ((/vec|vector|road|building/.test(lower) || /矢量/.test(id)) && !/cia|cva|label|note|注记|anno|place|poi/.test(lower)) {
        // don't hide everything — only obvious basemap vec if img exists
      }
    } catch {}
  }
  return out
})
step("styleTune " + JSON.stringify(styleTune))

await page.waitForTimeout(2000)

// Hide UI chrome
await page.evaluate(() => {
  const sels = [
    "header",
    "[class*='Head_']",
    "[class*='Search']",
    "[class*='search']",
    "[class*='Side']",
    "[class*='Tool']",
    "[class*='tool']",
    "[class*='Panel']",
    ".mapboxgl-ctrl-logo",
    ".mapboxgl-ctrl-attrib",
    ".mapboxgl-ctrl-top-left",
    ".mapboxgl-ctrl-top-right",
    ".mapboxgl-ctrl-bottom-right",
    ".layui-layer",
  ]
  for (const sel of sels) {
    document.querySelectorAll(sel).forEach((el) => {
      // keep SwitchMap briefly? no, hide for clean export
      el.style.setProperty("display", "none", "important")
    })
  }
  // keep scale maybe — hide too for clean image
  document.querySelectorAll(".mapboxgl-ctrl-bottom-left").forEach((el) => {
    el.style.setProperty("display", "none", "important")
  })
})

await page.waitForTimeout(800)
await page.screenshot({ path: OUT_PNG, fullPage: false })
step("saved " + OUT_PNG)

const final = await page.evaluate(() => ({
  center: window.singleMap?.getCenter?.(),
  zoom: window.singleMap?.getZoom?.(),
}))
fs.writeFileSync(OUT_META, JSON.stringify({ log, moved, styleTune, final }, null, 2))
step("final " + JSON.stringify(final))
await browser.close()
