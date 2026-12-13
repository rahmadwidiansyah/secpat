import { describe, expect, it } from 'vitest';
import type { AdminField } from '../../src/types/admin';
import { buildFieldPayload, columnLabel, columnValue, createFormDefaults, editFormValues, validateRequiredFields } from '../../src/lib/admin-crud';

const fields: AdminField[] = [
  { key: 'code', label: 'Kode', required: true },
  { key: 'name', label: 'Nama', required: true },
  { key: 'description', label: 'Deskripsi', type: 'textarea' },
  { key: 'is_active', label: 'Aktif', type: 'checkbox', defaultValue: true },
  { key: 'building_id', label: 'Gedung', type: 'select', required: true },
];

describe('admin CRUD helpers', () => {
  it('creates defaults only for configured fields', () => {
    expect(createFormDefaults(fields)).toEqual({
      code: '',
      name: '',
      description: '',
      is_active: true,
      building_id: '',
    });
  });

  it('builds a payload with only configured field keys', () => {
    expect(buildFieldPayload(fields, { id: 'x', code: 'BLD', name: 'Gedung', is_active: 1, building_id: 'b1', relation: {} })).toEqual({
      code: 'BLD',
      name: 'Gedung',
      description: undefined,
      is_active: true,
      building_id: 'b1',
    });
  });

  it('reports required fields with their labels', () => {
    expect(validateRequiredFields(fields, { code: '', name: 'Gedung', building_id: null })).toEqual([
      'Kode wajib diisi.',
      'Gedung wajib diisi.',
    ]);
  });

  it('normalizes time fields from API values for edit forms', () => {
    const timeFields: AdminField[] = [
      { key: 'code', label: 'Kode' },
      { key: 'name', label: 'Nama' },
      { key: 'starts_at', label: 'Mulai', type: 'time' },
      { key: 'ends_at', label: 'Selesai', type: 'time' },
      { key: 'is_active', label: 'Aktif', type: 'checkbox' },
    ];
    expect(editFormValues(timeFields, { id: 's1', code: 'SH', name: 'Shift', starts_at: '23:00:00', ends_at: '23:30:00', is_active: true })).toEqual({
      code: 'SH',
      name: 'Shift',
      starts_at: '23:00',
      ends_at: '23:30',
      is_active: true,
    });
  });

  it('resolves column labels and formatted values', () => {
    expect(columnLabel('code')).toBe('code');
    expect(columnLabel({ key: 'building_id', label: 'Gedung' })).toBe('Gedung');
    expect(columnValue('code', { code: 'BLD' })).toBe('BLD');
    expect(columnValue({ key: 'building_id', format: row => row.building_name as string }, { building_id: 'b1', building_name: 'Gedung Utama' })).toBe('Gedung Utama');
    expect(columnValue('missing', {})).toBe('-');
  });
});
