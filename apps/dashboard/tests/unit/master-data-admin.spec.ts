import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const read = (file: string) => readFileSync(resolve(process.cwd(), 'src/pages/admin', file), 'utf8');
const building = read('BuildingAdmin.vue');
const zone = read('ZoneAdmin.vue');
const shift = read('ShiftAdmin.vue');
const directory = read('BuildingDirectoryAdmin.vue');

describe('master data admin pages', () => {
  it('buildings expose description and active state', () => {
    for (const token of ["key: 'description'", "key: 'is_active'", "type: 'textarea'", "type: 'checkbox'"]) {
      expect(building).toContain(token);
    }
  });

  it('zones choose a building by dropdown and show its label', () => {
    expect(zone).toContain("key: 'building_id'");
    expect(zone).toContain("type: 'select'");
    expect(zone).toContain("admin.list('/admin/buildings'");
    expect(zone).toContain('floor_label');
    expect(zone).toContain('building?.name');
    expect(zone).not.toContain('Building ID');
  });

  it('shifts use time inputs and expose midnight crossing', () => {
    expect(shift).toContain("type: 'time'");
    expect(shift).toContain('crosses_midnight');
    expect(shift).toContain('is_active');
    expect(shift).not.toContain('Starts At');
  });

  it('auto-generates codes with a regenerate button and keeps manual edits', () => {
    const expectations: Array<[string, string]> = [
      [building, 'buildingCode'],
      [zone, 'zoneCode'],
      [shift, 'shiftCode'],
    ];
    for (const [source, generator] of expectations) {
      for (const token of [generator, 'regenerateCode', 'codeTouched', 'code-input-row', 'Buat ulang kode']) {
        expect(source).toContain(token);
      }
    }
  });

  it('uses labelled choice cards, section guidance, and unstretched checkbox controls in modal forms', () => {
    for (const token of [
      'choice-card',
      'form-section-head',
      'form-section-help',
      "input:not([type='checkbox'])",
    ]) {
      expect(building).toContain(token);
      expect(zone).toContain(token);
    }
    expect(building).toContain('Gedung aktif');
    expect(zone).toContain('Zona aktif');
    expect(zone).toContain('Gedung nonaktif ditandai dan tidak bisa dipilih untuk zona baru');
    for (const token of ['choice-card', 'form-section-head', 'form-section-help', 'Melewati tengah malam', 'Shift aktif', "input:not([type='checkbox'])", 'form-empty']) {
      expect(shift).toContain(token);
    }
    for (const token of ['form-section-head', 'form-section-help', 'directory-modal-form', 'Hapus ruangan', "input:not([type='checkbox'])", 'Status verifikasi']) {
      expect(directory).toContain(token);
    }
  });

  it('auto-generates floor and room codes in the directory without changing edited codes', () => {
    for (const token of [
      'floorCode',
      'roomCode',
      'regenerateFloorCode',
      'regenerateRoomCode',
      'regenerateFloorDraftCode',
      'regenerateRoomDraftCode',
      'roomCodeTouched',
      'floorCodeTouched',
      'code-input-row',
      'Buat ulang kode',
    ]) {
      expect(directory).toContain(token);
    }
  });
});
