// script/render.js
const { chromium } = require("playwright");

async function launchBrowser() {
  // Try system Chrome, then system Edge. Both are typically installed on Windows.
  for (const channel of ["chrome", "msedge"]) {
    try {
      return await chromium.launch({ channel, headless: true });
    } catch (e) {
      // try next channel
    }
  }
  // Last resort: bundled Chromium (will fail if not installed)
  return await chromium.launch({ headless: true });
}

async function main() {
  const url = process.argv[2];
  if (!url) { console.error("Missing URL"); process.exit(1); }

  const browser = await launchBrowser();
  const context = await browser.newContext({
    userAgent:
      "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/118 Safari/537.36",
    viewport: { width: 1366, height: 850 },
    locale: "en-US",
  });
  const page = await context.newPage();

  try {
    await page.goto(url, { waitUntil: "domcontentloaded", timeout: 25000 });

    // Wait for one of the key PF elements to appear (don’t crash if not)
    const sels = [
      "[data-testid='listing-price']",
      "h1[data-testid='listing-title']",
      "[data-testid='listing-location']",
      "h1",
    ];
    for (const sel of sels) {
      try { await page.waitForSelector(sel, { timeout: 3000 }); break; } catch {}
    }
    await page.waitForTimeout(1200);

    console.log(await page.content());
    await browser.close();
  } catch (e) {
    await browser.close();
    console.error("RENDER_ERROR:" + (e?.message || String(e)));
    process.exit(2);
  }
}

main();
