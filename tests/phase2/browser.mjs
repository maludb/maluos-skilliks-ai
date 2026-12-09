// Run by hand against a running instance (a sign-on URL from bin/dev_handoff.php and an output directory):
//   PLAYWRIGHT=/path/to/node_modules/playwright/index.mjs node tests/phase2/browser.mjs <sso url> <dir>
// Drives the shell at 1280 and 375 px: HTMX navigation, the pinned form header, the unsaved-changes guard,
// no horizontal scroll, no console or HTTP errors. Screenshots land in <dir>.
const { chromium } = await import(process.env.PLAYWRIGHT || '/home/maludb/maludb-os-core/web/node_modules/playwright/index.mjs');
const [url, out] = process.argv.slice(2);
const base = new URL(url).origin;
const browser = await chromium.launch();
const errors = [];
for (const [name, w, h] of [['desktop', 1280, 800], ['phone', 375, 740]]) {
  const ctx = await browser.newContext({ viewport: { width: w, height: h } });
  const page = await ctx.newPage();
  page.on('console', m => { if (m.type() === 'error') errors.push(name + ': ' + m.text()); });
  page.on('pageerror', e => errors.push(name + ' pageerror: ' + e.message));
  page.on('response', r => { if (r.status() >= 400) errors.push(name + ' ' + r.status() + ' ' + r.url()); });
  if (name === 'desktop') await page.goto(url); else { await ctx.addCookies(globalThis.cookies); await page.goto(base + '/'); }
  if (name === 'desktop') globalThis.cookies = await ctx.cookies();
  await page.waitForLoadState('networkidle');
  await page.screenshot({ path: `${out}/${name}-my-work.png` });
  // navigate by HTMX, as a person would
  if (name === 'phone') { await page.click('#mobile-collapse'); await page.waitForTimeout(400); await page.screenshot({ path: `${out}/${name}-nav.png` }); }
  await page.click('#nav-settings a');
  await page.waitForSelector('#settings-form');
  await page.waitForTimeout(300);
  const overflow = await page.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth);
  console.log(name, 'settings: horizontal overflow px =', overflow, '| url =', page.url(), '| title =', await page.title());
  await page.fill('#settings-form-field-display-name', 'Skilliks AI');
  await page.waitForTimeout(200);
  console.log(name, 'unsaved badge visible =', await page.isVisible('#settings-form-unsaved'), '| save visible =', await page.isVisible('#settings-form-save-btn'));
  await page.screenshot({ path: `${out}/${name}-settings.png` });
  if (name === 'desktop') {
    await page.click('#settings-form-save-btn'); await page.waitForTimeout(800);
    console.log('after save: title =', await page.title(), '| url =', page.url());
    await page.goto(base + '/settings/health'); await page.waitForLoadState('networkidle');
    await page.screenshot({ path: `${out}/${name}-health.png` });
    await page.fill('#assistant-input', 'What is waiting for me?'); await page.click('#assistant-send-btn'); await page.waitForTimeout(1500);
    console.log('assistant reply =', (await page.textContent('#assistant-reply')).trim().replace(/\s+/g, ' '));
  } else {
    page.once('dialog', d => { console.log('leave prompt =', d.message()); d.dismiss(); });
    await page.click('#mobile-collapse'); await page.waitForTimeout(300); await page.click('#nav-my-work a'); await page.waitForTimeout(500);
  }
  await ctx.close();
}
console.log(errors.length ? 'ERRORS:\n' + [...new Set(errors)].join('\n') : 'no console or HTTP errors');
await browser.close();
