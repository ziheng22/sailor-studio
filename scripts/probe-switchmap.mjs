import { chromium } from "playwright"
import fs from "node:fs"
import path from "node:path"

const OUT = path.join(process.env.USERPROFILE, "Desktop", "英才校区平面图", "switch-probe.json")
const browser = await chromium.launch({ headless: true })
const page = await browser.newPage({ viewport: { width: 1920, height: 1080 } })
await page.goto("https://map.tianditu.gov.cn/", { waitUntil: "domcontentloaded", timeout: 120000 })
await page.waitForFunction(() => window.singleMap?.getZoom, null, { timeout: 60000 })
await page.waitForTimeout(3000)

// Hover / click layer controls and dump HTML
const before = await page.evaluate(() => {
  const sw = document.querySelector(".SwitchMap_switchMap__RutLJ")
  const icon = document.querySelector(".Head_iconLayer__1nZ-x")
  return {
    switchHTML: sw?.outerHTML?.slice(0, 2000) || null,
    iconParent: icon?.closest("div")?.outerHTML?.slice(0, 1500) || null,
  }
})

await page.locator(".SwitchMap_switchMap__RutLJ").hover()
await page.waitForTimeout(1000)
await page.screenshot({
  path: path.join(process.env.USERPROFILE, "Desktop", "英才校区平面图", "debug-hover-switch.png"),
})

const afterHover = await page.evaluate(() => {
  const sw = document.querySelector(".SwitchMap_switchMap__RutLJ")
  return {
    switchHTML: sw?.outerHTML?.slice(0, 4000) || null,
    bodyHasYingxiang: document.body.innerText.includes("影像"),
    // all visible short texts
    shorts: [...document.querySelectorAll("div,span,li,p,a")]
      .map((el) => (el.textContent || "").trim())
      .filter((t) => t.length > 0 && t.length <= 8 && /图|影像|矢量|地形|卫星/.test(t))
      .slice(0, 40),
  }
})

// Click head layer icon
try {
  await page.locator(".Head_iconLayer__1nZ-x").click({ force: true })
  await page.waitForTimeout(1000)
} catch (e) {
  console.log("icon click fail", e.message)
}

await page.screenshot({
  path: path.join(process.env.USERPROFILE, "Desktop", "英才校区平面图", "debug-layer-icon.png"),
})

const afterIcon = await page.evaluate(() => {
  return {
    shorts: [...document.querySelectorAll("div,span,li,p,a,label")]
      .map((el) => (el.textContent || "").trim())
      .filter((t) => t.length > 0 && t.length <= 12 && /图|影像|矢量|地形|卫星|注记/.test(t))
      .slice(0, 50),
    dialogs: [...document.querySelectorAll("[class*='Modal'],[class*='Dialog'],[class*='Layer'],[class*='Drawer'],[class*='Popover']")]
      .map((el) => ({ className: String(el.className).slice(0, 100), text: el.innerText.slice(0, 200) }))
      .slice(0, 20),
  }
})

// Try setStyle to imagery if we can find URL in webpack chunks / network
const styleInfo = await page.evaluate(() => {
  const m = window.singleMap
  const style = m.getStyle()
  return {
    version: style.version,
    name: style.name,
    sprite: style.sprite,
    glyphs: style.glyphs,
    sourceKeys: Object.keys(style.sources || {}),
    source0: style.sources?.[Object.keys(style.sources || {})[0]],
  }
})

fs.writeFileSync(OUT, JSON.stringify({ before, afterHover, afterIcon, styleInfo }, null, 2))
console.log(JSON.stringify({ before, afterHover, afterIcon, styleInfo }, null, 2))
await browser.close()
