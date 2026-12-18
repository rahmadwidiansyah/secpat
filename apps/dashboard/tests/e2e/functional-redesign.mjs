#!/usr/bin/env node
// Functional redesign acceptance check for the supervisor dashboard.
//
// Requires the dashboard and API containers to be running and the demo seed
// present. The script only creates records prefixed with `UJI-` and removes
// them through the UI where possible; see the plan's cleanup SQL for the
// schedule/assignment rows.
//
// Usage:
//   BASE_URL=http://127.0.0.1:5175 node tests/e2e/functional-redesign.mjs
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { chromium } from 'playwright';

const BASE_URL = process.env.BASE_URL || 'http://127.0.0.1:5175';
const SUPERVISOR = {
  username: process.env.SUPERVISOR_USERNAME || 'supervisor',
  password: process.env.SUPERVISOR_PASSWORD || 'Supervisor#123',
};
const ARTIFACTS = process.env.ARTIFACTS || '/tmp/opencode/secpat-functional-redesign';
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

async function login(page) {
  await page.goto(`${BASE_URL}/login`);
  await page.getByLabel('Username').fill(SUPERVISOR.username);
  await page.getByLabel('Password').fill(SUPERVISOR.password);
  await page.getByRole('button', { name: 'Masuk' }).click();
  await page.waitForURL('**/overview', { timeout: 20000 });
}

async function expectHeading(page, heading) {
  await page.getByRole('heading', { name: heading, exact: true }).waitFor({ timeout: 15000 });
}

async function screenshot(page, name) {
  await page.screenshot({ path: path.join(ARTIFACTS, `${name}.png`), fullPage: true });
}

async function noHorizontalOverflow(page) {
  return page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth + 1);
}

async function rowWith(page, text) {
  const row = page.locator('table tbody tr', { hasText: text });
  await row.first().waitFor({ timeout: 15000 });
  return row.first();
}

function fieldControl(scope, labelText) {
  return scope.locator('label').filter({ hasText: labelText }).locator('select, input, textarea').first();
}

async function selectOptionContaining(select, text) {
  const value = await select.evaluate((element, needle) => {
    const option = Array.from(element.options).find(item => item.textContent?.includes(needle));
    return option?.value ?? '';
  }, text);
  assert.ok(value, `option containing "${text}" not found`);
  await select.selectOption(value);
}

async function pickFirstRealOption(select) {
  const value = await select.evaluate(element => {
    const option = Array.from(element.options).find(item => item.value !== '');
    return option?.value ?? '';
  });
  assert.ok(value, 'no selectable option found');
  await select.selectOption(value);
}

const browser = await chromium.launch();
const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
const page = await context.newPage();
page.on('console', message => {
  if (message.type() === 'error') consoleErrors.push(message.text());
});
page.on('pageerror', error => consoleErrors.push(`pageerror: ${error.message}`));

try {
  await step('supervisor logs in', async () => {
    await login(page);
    await expectHeading(page, 'Overview');
    await screenshot(page, '01-overview');
  });

  await step('creates and edits a building', async () => {
    await page.goto(`${BASE_URL}/admin/buildings`);
    await expectHeading(page, 'Gedung');
    await page.getByRole('button', { name: 'Tambah', exact: true }).click();
    await page.getByLabel('Kode', { exact: true }).fill('UJI-GEDUNG');
    await page.getByLabel('Nama', { exact: true }).fill('Gedung UJI');
    await page.getByLabel('Deskripsi', { exact: true }).fill('Data uji fungsional dashboard');
    await page.getByRole('button', { name: 'Simpan', exact: true }).click();
    await page.getByText('Data ditambahkan.').waitFor({ timeout: 15000 });
    await rowWith(page, 'UJI-GEDUNG');

    const row = await rowWith(page, 'UJI-GEDUNG');
    await row.getByRole('button', { name: 'Edit', exact: true }).click();
    await page.getByLabel('Nama', { exact: true }).fill('Gedung UJI Edit');
    await page.getByRole('button', { name: 'Simpan', exact: true }).click();
    await page.getByText('Data diperbarui.').waitFor({ timeout: 15000 });
    const updated = await rowWith(page, 'UJI-GEDUNG');
    assert.match(await updated.innerText(), /Gedung UJI Edit/);
    await screenshot(page, '02-buildings');
  });

  await step('creates a zone through the building dropdown and deletes it', async () => {
    await page.goto(`${BASE_URL}/admin/zones`);
    await expectHeading(page, 'Zona');
    await page.getByRole('button', { name: 'Tambah', exact: true }).click();
    await selectOptionContaining(fieldControl(page, 'Gedung'), 'UJI-GEDUNG');
    await page.getByLabel('Kode', { exact: true }).fill('UJI-ZONE');
    await page.getByLabel('Nama', { exact: true }).fill('Zona UJI');
    await page.getByLabel('Lantai', { exact: true }).fill('Lantai UJI');
    await page.getByRole('button', { name: 'Simpan', exact: true }).click();
    await page.getByText('Data ditambahkan.').waitFor({ timeout: 15000 });
    const row = await rowWith(page, 'UJI-ZONE');
    assert.match(await row.innerText(), /Gedung UJI Edit/);

    await row.getByRole('button', { name: 'Hapus', exact: true }).click();
    await page.locator('.dialog').getByRole('button', { name: 'Hapus', exact: true }).click();
    await page.getByText('Data dihapus.').waitFor({ timeout: 15000 });
    assert.equal(await page.locator('table tbody tr', { hasText: 'UJI-ZONE' }).count(), 0);
    await screenshot(page, '03-zones');
  });

  await step('creates and edits a shift with time inputs', async () => {
    await page.goto(`${BASE_URL}/admin/shifts`);
    await expectHeading(page, 'Shift');
    await page.getByRole('button', { name: 'Tambah', exact: true }).click();
    await page.getByLabel('Kode', { exact: true }).fill('UJI-SHIFT');
    await page.getByLabel('Nama', { exact: true }).fill('Shift UJI');
    await page.getByLabel('Jam mulai', { exact: true }).fill('23:00');
    await page.getByLabel('Jam selesai', { exact: true }).fill('23:30');
    await page.getByRole('button', { name: 'Simpan', exact: true }).click();
    await page.getByText('Data ditambahkan.').waitFor({ timeout: 15000 });
    const row = await rowWith(page, 'UJI-SHIFT');
    await row.getByRole('button', { name: 'Edit', exact: true }).click();
    await page.getByLabel('Jam selesai', { exact: true }).fill('23:45');
    await page.getByRole('button', { name: 'Simpan', exact: true }).click();
    await page.getByText('Data diperbarui.').waitFor({ timeout: 15000 });
    const updated = await rowWith(page, 'UJI-SHIFT');
    assert.match(await updated.innerText(), /23:45/);
    await screenshot(page, '04-shifts');
  });

  await step('creates a schedule, assigns a guard, publishes, and cancels', async () => {
    await page.goto(`${BASE_URL}/admin/schedules`);
    await expectHeading(page, 'Jadwal');
    await page.getByRole('button', { name: 'Tambah jadwal', exact: true }).click();
    await selectOptionContaining(fieldControl(page, 'Shift'), 'UJI-SHIFT');
    await page.getByLabel('Tanggal', { exact: true }).fill('2030-01-01');
    await page.getByLabel('Catatan', { exact: true }).fill('UJI-REDESIGN');
    await page.getByRole('button', { name: 'Simpan', exact: true }).click();
    await page.getByText('Jadwal dibuat sebagai draft.').waitFor({ timeout: 15000 });

    const scheduleRow = await rowWith(page, '2030-01-01');
    assert.match(await scheduleRow.innerText(), /Draf/);
    await scheduleRow.getByRole('link', { name: 'Atur penugasan' }).click();
    await expectHeading(page, 'Penugasan');

    const formCard = page.locator('section.card');
    await formCard.waitFor({ timeout: 15000 });
    await page.waitForFunction(() => {
      const card = document.querySelector('section.card');
      const selects = card ? card.querySelectorAll('select') : [];
      return selects.length > 0 && selects[0].value !== '';
    }, null, { timeout: 15000 });

    await pickFirstRealOption(fieldControl(formCard, 'Satpam'));
    await pickFirstRealOption(fieldControl(formCard, 'Rute'));
    await page.getByRole('button', { name: 'Simpan', exact: true }).click();
    await page.getByText('Penugasan ditambahkan.').waitFor({ timeout: 20000 });

    const assignmentRow = await rowWith(page, '2030-01-01');
    const satpam = (await assignmentRow.locator('td').nth(1).innerText()).trim();
    assert.ok(satpam.length > 0, 'assignment row has an empty guard cell');
    assert.doesNotMatch(satpam, /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i);
    await screenshot(page, '05-assignment');

    await page.goto(`${BASE_URL}/admin/schedules`);
    await expectHeading(page, 'Jadwal');
    const toPublish = await rowWith(page, '2030-01-01');
    await toPublish.getByRole('button', { name: 'Publish', exact: true }).click();
    await page.getByText('Jadwal dipublish.').waitFor({ timeout: 15000 });
    assert.match(await (await rowWith(page, '2030-01-01')).innerText(), /Published/);

    const toCancel = await rowWith(page, '2030-01-01');
    await toCancel.getByRole('button', { name: 'Batalkan', exact: true }).click();
    await page.locator('.dialog').getByRole('button', { name: 'Batalkan', exact: true }).click();
    await page.getByText('Jadwal dibatalkan.').waitFor({ timeout: 15000 });
    assert.match(await (await rowWith(page, '2030-01-01')).innerText(), /Dibatalkan/);
    await screenshot(page, '06-schedules');
  });

  await step('reports use relational dropdowns without errors', async () => {
    await page.goto(`${BASE_URL}/admin/reports`);
    await expectHeading(page, 'Laporan operasional');
    for (const label of ['Gedung', 'Rute', 'Satpam']) {
      await page.waitForFunction(name => {
        const labels = Array.from(document.querySelectorAll('.filters label'));
        const target = labels.find(item => item.textContent?.trim().startsWith(name));
        const select = target?.querySelector('select');
        return select && select.options.length > 1;
      }, label, { timeout: 15000 });
      await pickFirstRealOption(fieldControl(page, label));
    }
    await page.getByRole('button', { name: 'Terapkan', exact: true }).click();
    await page.getByRole('heading', { name: 'Kepatuhan penyelesaian', exact: true }).waitFor({ timeout: 20000 });
    assert.equal(await page.locator('.notice.error').count(), 0);
    await screenshot(page, '07-reports');
  });

  await step('incident detail separates status and priority actions', async () => {
    await page.goto(`${BASE_URL}/incidents`);
    await expectHeading(page, 'Insiden');
    const firstIncident = page.locator('.incident-row').first();
    await firstIncident.waitFor({ timeout: 15000 });
    await firstIncident.click();
    await expectHeading(page, 'Detail insiden');

    await page.getByRole('button', { name: 'Ubah status', exact: true }).click();
    await page.getByText('Perubahan status akan divalidasi server.').waitFor({ timeout: 15000 });
    assert.equal(await page.getByText('Alasan perubahan prioritas').count(), 0);
    await page.locator('.dialog').getByRole('button', { name: 'Batal', exact: true }).click();

    await page.getByRole('button', { name: 'Ubah prioritas', exact: true }).click();
    await page.getByText('Alasan perubahan prioritas').waitFor({ timeout: 15000 });
    await page.locator('.dialog').getByRole('button', { name: 'Batal', exact: true }).click();

    await page.getByRole('heading', { name: 'Tindak lanjut insiden', exact: true }).waitFor({ timeout: 15000 });
    await screenshot(page, '08-incident');
  });

  await step('force-complete only appears for a running patrol', async () => {
    await page.goto(`${BASE_URL}/admin/patrol`);
    const firstDetail = page.getByRole('link', { name: /Detail/i }).first();
    if (await firstDetail.count()) {
      await firstDetail.click();
      await expectHeading(page, 'Detail patroli');
      const badge = page.locator('.head-actions .badge').first();
      const statusText = (await badge.innerText()).trim();
      const forceButton = page.getByRole('button', { name: 'Tandai selesai', exact: true });
      if (!/Dalam proses|in_progress/i.test(statusText)) {
        assert.equal(await forceButton.count(), 0, `force-complete visible for ${statusText}`);
      }
    }
  });

  await step('key pages do not overflow at 1440px or 390px', async () => {
    const targets = [
      { path: '/overview', heading: 'Overview' },
      { path: '/admin/buildings', heading: 'Gedung' },
          { path: '/admin/schedules', heading: 'Jadwal' },
      { path: '/admin/reports', heading: 'Laporan operasional' },
    ];
    for (const viewport of [{ width: 1440, height: 900 }, { width: 390, height: 844 }]) {
      await page.setViewportSize(viewport);
      for (const target of targets) {
        await page.goto(`${BASE_URL}${target.path}`);
        await expectHeading(page, target.heading);
        await page.waitForTimeout(400);
        assert.equal(await noHorizontalOverflow(page), true, `${target.path} overflows at ${viewport.width}px`);
      }
    }
    await screenshot(page, '09-mobile-assignments');
    await page.setViewportSize({ width: 1440, height: 900 });
  });
} finally {
  await context.close();
  await browser.close();
}

if (consoleErrors.length) {
  console.log(`Console errors:\n${consoleErrors.join('\n')}`);
}

console.log(`\n${passed} passed, ${failed} failed`);
process.exit(failed ? 1 : 0);
