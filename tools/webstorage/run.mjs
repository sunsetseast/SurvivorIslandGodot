// Drives the exported probe in headless Chromium: phase 1, reload, phase 2.
import { chromium } from 'playwright';
const url = process.argv[2];
const browser = await chromium.launch();
const page = await browser.newPage();
const lines = [];
page.on('console', m => { const t = m.text(); if (t.includes('WEBSTORE') || t.includes('FAIL') || t.includes('ERROR')) { lines.push(t); console.log(t); } });
const wait = async (needle, ms) => { const end = Date.now() + ms; while (Date.now() < end) { if (lines.some(l => l.includes(needle))) return true; await new Promise(r => setTimeout(r, 500)); } return false; };
await page.goto(url);
if (!await wait('PHASE1', 240000)) { console.log('TIMEOUT phase 1'); process.exit(2); }
await page.reload();
if (!await wait('DONE', 240000)) { console.log('TIMEOUT phase 2'); process.exit(2); }
console.log('VERSION ' + browser.version());
await browser.close();
process.exit(lines.some(l => /failures=[1-9]|FAIL:/.test(l)) ? 1 : 0);
