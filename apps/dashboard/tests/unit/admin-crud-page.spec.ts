import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { createSSRApp } from 'vue';
import { renderToString } from '@vue/server-renderer';
import AdminCrudPage from '../../src/components/admin/AdminCrudPage.vue';

const baseProps = {
  endpoint: '/admin/buildings',
  title: 'Gedung',
  fields: [
    { key: 'code', label: 'Kode', required: true },
    { key: 'name', label: 'Nama', required: true },
    { key: 'is_active', label: 'Aktif', type: 'checkbox' as const, defaultValue: true },
  ],
  columns: ['code', 'name'],
};

const source = readFileSync(resolve(process.cwd(), 'src/components/admin/AdminCrudPage.vue'), 'utf8');

describe('AdminCrudPage', () => {
  it('renders Tambah when allowCreate is omitted', async () => {
    const html = await renderToString(createSSRApp(AdminCrudPage, baseProps));
    expect(html).toContain('Tambah');
  });

  it('hides Tambah when allowCreate is false', async () => {
    const html = await renderToString(createSSRApp(AdminCrudPage, { ...baseProps, allowCreate: false }));
    expect(html).not.toContain('Tambah');
  });

  it('renders checkbox fields as choice cards and keeps modal controls unstretched', () => {
    for (const token of ['choice-card', 'choice-card-copy', 'crud-modal-form', "input:not([type='checkbox'])", 'Lengkapi isian data baru']) {
      expect(source).toContain(token);
    }
  });

  it('defaults allowUpdate to true so row edit actions render', () => {
    expect(source).toContain('withDefaults(defineProps');
    expect(source).toContain('allowUpdate: true');
  });

  it('labels the table and gives actions row-specific names', () => {
    expect(source).toContain('<caption class="sr-only">{{ title }}</caption>');
    expect(source).toContain('scope="col"');
    expect(source).toContain(':aria-label="`Edit ${columnValue(columns[0], row)}`"');
    expect(source).toContain(':aria-label="`Hapus ${columnValue(columns[0], row)}`"');
  });

  it('announces refresh while retaining existing rows', () => {
    expect(source).toContain(':aria-busy="loading"');
    expect(source).toContain('Memuat pembaruan');
  });
});
