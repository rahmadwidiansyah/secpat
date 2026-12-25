#!/usr/bin/env node
// Phase 1 browser acceptance check.
//
// Requires the dashboard dev server and an API instance on a non-production
// database seeded by tests/e2e/phase1-api-smoke.sh.
//
// Usage:
//   BASE_URL=http://127.0.0.1:5174 node tests/e2e/phase1-browser.mjs
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { chromium } from 'playwright';

const BASE_URL = process.env.BASE_URL || 'http://127.0.0.1:5174';
const SUPERVISOR = {
  username: process.env.SUPERVISOR_USERNAME || 'e2e-supervisor',
  password: process.env.SUPERVISOR_PASSWORD || 'e2e-supervisor-pass',
};
const GUARD = {
  username: process.env.GUARD_USERNAME || 'e2e-guard',
  password: process.env.GUARD_PASSWORD || 'e2e-guard-pass',
};
const ARTIFACTS = process.env.ARTIFACTS || '/tmp/opencode/secpat-phase1-browser';
const PNG_1X1 = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';
fs.mkdirSync(ARTIFACTS, { recursive: true });

let passed = 0;
let failed = 0;
const consoleErrors = [];

function ok(name) {
  passed += 1;
  console.log(`PASS ${name}`);
}

function fail(name, error) {
  failed += 1;
  console.log(`FAIL ${name}\n${error instanceof Error ? error.stack : error}`);
}

async function step(name, fn) {
  try {
    await fn();
    ok(name);
  } catch (error) {
    fail(name, error);
  }
}

async function login(page, { username, password }) {
  await page.goto(`${BASE_URL}/login`);
  await page.getByLabel('Username').fill(username);
  await page.getByLabel('Password').fill(password);
  await page.getByRole('button', { name: 'Masuk' }).click();
}

async function expectHeading(page, heading) {
  await page.getByRole('heading', { name: heading, exact: true }).waitFor({ timeout: 10000 });
}

async function screenshot(page, name) {
  await page.screenshot({ path: path.join(ARTIFACTS, `${name}.png`), fullPage: true });
}

async function noHorizontalOverflow(page) {
  return page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth + 1);
}

const pages = [
  { path: '/incidents', heading: 'Incident operations' },
  { path: '/admin/guards', heading: 'Satpam' },
  { path: '/admin/devices', heading: 'Perangkat' },
  { path: '/admin/buildings', heading: 'Gedung' },
  { path: '/admin/zones', heading: 'Zona' },
  { path: '/admin/checkpoints', heading: 'Checkpoint' },
  { path: '/admin/qr-codes', heading: 'QR code' },
  { path: '/admin/routes', heading: 'Rute' },
  { path: '/admin/shifts', heading: 'Shift' },
  { path: '/admin/schedules', heading: 'Jadwal' },
  { path: '/admin/duty', heading: 'Duty monitor' },
  { path: '/admin/patrol', heading: 'Patrol monitor' },
  { path: '/admin/face-verifications', heading: 'Review wajah' },
  { path: '/admin/reports', heading: 'Laporan operasional' },
  { path: '/admin/audit-logs', heading: 'Audit log' },
];

const browser = await chromium.launch();
const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
const page = await context.newPage();
page.on('console', (message) => {
  if (message.type() === 'error') consoleErrors.push(message.text());
});
page.on('pageerror', (error) => consoleErrors.push(`pageerror: ${error.message}`));

try {
  await step('unauthenticated visit redirects to login', async () => {
    await page.goto(`${BASE_URL}/incidents`);
    await page.waitForURL('**/login**');
    await expectHeading(page, 'Masuk TVRI Security');
    await screenshot(page, '01-login');
  });

  await step('invalid credentials show an alert', async () => {
    await login(page, { username: SUPERVISOR.username, password: 'wrong-password' });
    await page.getByRole('alert').waitFor({ timeout: 10000 });
    assert.match(await page.getByRole('alert').innerText(), /Login gagal/);
    assert.match(page.url(), /\/login$/);
  });

  await step('supervisor logs in and sees the overview', async () => {
    await login(page, SUPERVISOR);
    await page.waitForURL('**/overview', { timeout: 15000 });
    await expectHeading(page, 'Overview');
    await screenshot(page, '02-overview-supervisor');
    await page.goto(`${BASE_URL}/incidents`);
    await expectHeading(page, 'Incident operations');
    await page.getByText('Pintu darurat terbuka').waitFor({ timeout: 10000 });
  });

  for (const target of pages.slice(1)) {
    await step(`page ${target.path} renders ${target.heading}`, async () => {
      await page.goto(`${BASE_URL}${target.path}`);
      await expectHeading(page, target.heading);
      await page.waitForTimeout(500);
      assert.equal(await noHorizontalOverflow(page), true, 'page has horizontal overflow at 1440px');
      await screenshot(page, `page-${target.path.replaceAll('/', '-').replace(/^-/, '')}`);
    });
  }

  await step('incident detail shows the URGENT recipients section', async () => {
    await page.goto(`${BASE_URL}/incidents`);
    await expectHeading(page, 'Incident operations');
    await page.getByText('Pintu darurat terbuka').click();
    await page.getByRole('heading', { name: 'Penerima URGENT', exact: true }).waitFor({ timeout: 10000 });
    await page.getByRole('heading', { name: 'Lampiran', exact: true }).waitFor();
    await page.getByRole('heading', { name: 'Riwayat aksi', exact: true }).waitFor();
    await screenshot(page, '05-incident-recipients');
  });

  await step('supervisor uploads a resolution photo for an incident action', async () => {
    await page.goto(`${BASE_URL}/incidents`);
    await expectHeading(page, 'Incident operations');
    await page.getByText('Pintu darurat terbuka').click();
    await page.getByRole('heading', { name: 'Tindak lanjut', exact: true }).waitFor({ timeout: 10000 });
    await page.locator('input[type="file"]').setInputFiles({
      name: 'resolution.png',
      mimeType: 'image/png',
      buffer: Buffer.from(PNG_1X1, 'base64'),
    });
    await page.getByRole('button', { name: 'Tambah aksi' }).click();
    await page.getByText('Aksi ditambah.').waitFor({ timeout: 15000 });
    await page.getByRole('link', { name: 'Unduh resolution_photo' }).first().waitFor({ timeout: 10000 });
    await screenshot(page, '08-resolution-photo');
  });

  await step('patrol detail switches between exclusive checkpoint, evidence, findings, and audit tabs', async () => {
    await page.goto(`${BASE_URL}/admin/patrol`);
    await expectHeading(page, 'Patrol monitor');
    await page.locator('table tbody tr a').first().click();
    await expectHeading(page, 'Detail patroli');
    await page.getByRole('heading', { name: 'Checkpoint', exact: true }).waitFor();
    assert.equal(await page.getByRole('heading', { name: 'Galeri bukti', exact: true }).count(), 0);
    assert.equal(await page.getByRole('heading', { name: 'Timeline event', exact: true }).count(), 0);
    await page.getByRole('tab', { name: 'Bukti patroli' }).click();
    await page.getByRole('heading', { name: 'Galeri bukti', exact: true }).waitFor();
    assert.equal(await page.getByRole('heading', { name: 'Checkpoint', exact: true }).count(), 0);
    assert.match(page.url(), /[?&]tab=evidence/);
    await page.getByRole('tab', { name: 'Temuan' }).click();
    await page.getByRole('heading', { name: 'Temuan', exact: true }).waitFor();
    assert.equal(await page.getByRole('heading', { name: 'Galeri bukti', exact: true }).count(), 0);
    assert.match(page.url(), /[?&]tab=findings/);
    await page.getByRole('tab', { name: 'Aktivitas & audit' }).click();
    await page.getByRole('heading', { name: 'Timeline event', exact: true }).waitFor();
    assert.equal(await page.getByRole('heading', { name: 'Temuan', exact: true }).count(), 0);
    assert.match(page.url(), /[?&]tab=activity/);
    await screenshot(page, '06-patrol-detail');
  });

  await step('reports page loads data and exports the filtered CSV', async () => {
    await page.goto(`${BASE_URL}/admin/reports`);
    await page.getByRole('button', { name: 'Terapkan' }).click();
    await page.getByRole('heading', { name: 'Kepatuhan penyelesaian', exact: true }).waitFor({ timeout: 10000 });
    const [download] = await Promise.all([
      page.waitForEvent('download'),
      page.getByRole('button', { name: 'Ekspor CSV' }).click(),
    ]);
    assert.match(download.suggestedFilename(), /^operations-\d{4}-\d{2}-\d{2}-\d{4}-\d{2}-\d{2}\.csv$/);
    const filePath = await download.path();
    assert.ok(fs.statSync(filePath).size > 0, 'CSV download is empty');
    await screenshot(page, '07-reports');
  });

  await step('QR issue renders a preview and downloads PNG and PDF', async () => {
    await page.goto(`${BASE_URL}/admin/qr-codes`);
    await expectHeading(page, 'QR code');
    await page.getByLabel('Checkpoint').selectOption({ index: 1 });
    await page.getByRole('button', { name: 'Terbitkan QR' }).click();
    await page.locator('img[alt^="QR checkpoint"]').waitFor({ timeout: 15000 });
    for (const label of ['Unduh PNG', 'Unduh PDF']) {
      const [download] = await Promise.all([
        page.waitForEvent('download'),
        page.getByRole('button', { name: label }).click(),
      ]);
      const filePath = await download.path();
      assert.ok(fs.statSync(filePath).size > 0, `${label} produced an empty file`);
    }
  });

  await step('guard list reflects the created guard without fake data', async () => {
    await page.goto(`${BASE_URL}/admin/guards`);
    await expectHeading(page, 'Satpam');
    await page.getByText('e2e-guard').waitFor({ timeout: 10000 });
  });

  await step('keyboard focus moves to a focusable control', async () => {
    await page.goto(`${BASE_URL}/admin/guards`);
    await expectHeading(page, 'Satpam');
    await page.locator('body').click({ position: { x: 5, y: 5 } });
    await page.keyboard.press('Tab');
    const focused = await page.evaluate(() => ({
      tag: document.activeElement?.tagName ?? '',
      outline: getComputedStyle(document.activeElement).outlineStyle,
    }));
    assert.ok(['A', 'BUTTON', 'INPUT', 'SELECT'].includes(focused.tag), `unexpected focus target ${focused.tag}`);
    assert.notEqual(focused.outline, 'none', 'focused element has no visible outline');
  });

  await step('overview polls automatically while visible', async () => {
    let count = 0;
    const handler = (response) => {
      if (response.url().includes('/admin/overview') && response.status() === 200) count += 1;
    };
    page.on('response', handler);
    await page.goto(`${BASE_URL}/overview`);
    await expectHeading(page, 'Overview');
    await page.waitForTimeout(32000);
    page.off('response', handler);
    assert.ok(count >= 2, `expected at least 2 overview responses, saw ${count}`);
  });

  await step('mobile viewport has no horizontal overflow', async () => {
    await page.setViewportSize({ width: 390, height: 844 });
    for (const target of pages.slice(0, 4)) {
      await page.goto(`${BASE_URL}${target.path}`);
      await expectHeading(page, target.heading);
      await page.waitForTimeout(400);
      assert.equal(await noHorizontalOverflow(page), true, `${target.path} overflows at 390px`);
    }
    await screenshot(page, '03-mobile-guards');
    await page.setViewportSize({ width: 1440, height: 900 });
  });

  await step('supervisor logout returns to login and blocks admin routes', async () => {
    await page.goto(`${BASE_URL}/incidents`);
    await expectHeading(page, 'Incident operations');
    await page.getByRole('button', { name: 'Keluar' }).click();
    await page.waitForURL('**/login**', { timeout: 10000 });
    await page.goto(`${BASE_URL}/admin/guards`);
    await page.waitForURL('**/login**', { timeout: 10000 });
  });

  await step('guard account cannot reach the supervisor dashboard', async () => {
    await login(page, GUARD);
    await page.waitForTimeout(1500);
    assert.match(page.url(), /\/login$/, `guard landed on ${page.url()}`);
    await page.goto(`${BASE_URL}/admin/guards`);
    await page.waitForURL('**/login**', { timeout: 10000 });
    await expectHeading(page, 'Masuk TVRI Security');
    await screenshot(page, '04-guard-denied');
  });

  await step('browser console has no unexpected errors during the walkthrough', async () => {
    // Unauthenticated probes of /auth/me intentionally return 401; the browser
    // logs those as "Failed to load resource" errors.
    const unexpected = consoleErrors.filter((message) => !/status of 401/.test(message));
    assert.deepEqual(unexpected, [], unexpected.join('\n'));
  });
} finally {
  await browser.close();
  fs.writeFileSync(
    path.join(ARTIFACTS, 'summary.json'),
    JSON.stringify({ base_url: BASE_URL, passed, failed, console_errors: consoleErrors }, null, 2) + '\n',
  );
}

console.log(`\nResult: ${passed} passed, ${failed} failed`);
console.log(`Artifacts: ${ARTIFACTS}`);
process.exit(failed === 0 ? 0 : 1);
