import { chromium } from "playwright"
import fs from "node:fs"
import path from "node:path"

const OUT = path.join(process.env.USERPROFILE, "Desktop", "英才校区平面图", "probe2.json")
const browser = await chromium.launch({ headless: true })
const page = await browser.newPage({ viewport: { width: 1920, height: 1080 } })
await page.goto("https://map.tianditu.gov.cn/", { waitUntil: "domcontentloaded", timeout: 120000 })
await page.waitForTimeout(6000)

const info = await page.evaluate(() => {
  const dumpObj = (obj, depth = 0) => {
    if (!obj || depth > 2) return typeof obj
    if (typeof obj !== "object") return obj
    const out = {}
    for (const k of Object.keys(obj).slice(0, 50)) {
      try {
        const v = obj[k]
        if (typeof v === "function") out[k] = "fn"
        else if (v && typeof v === "object") {
          out[k] = {
            type: v.constructor?.name,
            keys: Object.keys(v).slice(0, 20),
            proto: Object.getOwnPropertyNames(Object.getPrototypeOf(v) || {})
              .filter((n) => typeof v[n] === "function")
              .slice(0, 30),
          }
        } else out[k] = v
      } catch {
        out[k] = "err"
      }
    }
    return out
  }

  // Find real Mapbox Map instances
  const maps = []
  try {
    // mapboxgl often keeps no global registry; scan DOM canvas owner
    const canvas = document.querySelector(".mapboxgl-canvas")
    // React fiber / __
  } catch {}

  let single = null
  try {
    const s = window.singleMap
    single = {
      type: typeof s,
      ctor: s?.constructor?.name,
      keys: s ? Object.keys(s).slice(0, 40) : [],
      protoFns: s
        ? Object.getOwnPropertyNames(Object.getPrototypeOf(s) || {})
            .filter((n) => typeof s[n] === "function")
            .slice(0, 50)
        : [],
      center: typeof s?.getCenter === "function" ? s.getCenter() : null,
      zoom: typeof s?.getZoom === "function" ? s.getZoom() : null,
    }
  } catch (e) {
    single = { err: String(e) }
  }

  let config = null
  try {
    config = dumpObj(window.TDT_CONFIG)
  } catch (e) {
    config = String(e)
  }

  // CSS modules for map type
  const classHits = [...document.querySelectorAll("[class*='Map'],[class*='map'],[class*='Layer'],[class*='layer'],[class*='Type'],[class*='type']")]
    .map((el) => String(el.className))
    .filter((c) => /img|yx|影像|Layer|MapType|base/i.test(c))
    .slice(0, 40)

  const allClass = [...new Set(
    [...document.querySelectorAll("*")]
      .flatMap((el) => String(el.className).split(/\s+/))
      .filter((c) => /Map_|Layer_|Type_|Img_|Yx_|Base_/i.test(c)),
  )].slice(0, 80)

  return { single, config, classHits, allClass }
})

fs.writeFileSync(OUT, JSON.stringify(info, null, 2))
console.log(JSON.stringify(info, null, 2))
await browser.close()
