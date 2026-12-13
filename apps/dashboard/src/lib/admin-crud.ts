import type { AdminColumn, AdminField } from '../types/admin';

export function createFormDefaults(fields: AdminField[]): Record<string, unknown> {
  const form: Record<string, unknown> = {};
  for (const field of fields) {
    form[field.key] = field.defaultValue !== undefined
      ? field.defaultValue
      : field.type === 'checkbox'
        ? false
        : '';
  }
  return form;
}

export function buildFieldPayload(fields: AdminField[], form: Record<string, unknown>): Record<string, unknown> {
  const body: Record<string, unknown> = {};
  for (const field of fields) {
    const value = form[field.key];
    body[field.key] = field.type === 'checkbox' ? Boolean(value) : value;
  }
  return body;
}

export function editFormValues(fields: AdminField[], row: Record<string, unknown>): Record<string, unknown> {
  const form: Record<string, unknown> = {};
  for (const field of fields) {
    let value = row[field.key] !== undefined ? row[field.key] : createFormDefaults([field])[field.key];
    if (field.type === 'time' && typeof value === 'string') value = value.slice(0, 5);
    form[field.key] = value;
  }
  return form;
}

export function validateRequiredFields(fields: AdminField[], form: Record<string, unknown>): string[] {
  return fields
    .filter(field => field.required && (form[field.key] === undefined || form[field.key] === '' || form[field.key] === null))
    .map(field => `${field.label} wajib diisi.`);
}

export function columnLabel(column: AdminColumn): string {
  return typeof column === 'string' ? column : column.label ?? column.key;
}

export function columnValue(column: AdminColumn, row: Record<string, unknown>): string {
  const value = typeof column === 'string'
    ? row[column]
    : column.format
      ? column.format(row)
      : row[column.key];
  return value === undefined || value === null || value === '' ? '-' : String(value);
}
