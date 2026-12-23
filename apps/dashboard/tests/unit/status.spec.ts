import { describe, expect, it } from 'vitest';
import { formatStatusLabel, statusBadgeClass } from '../../src/lib/status';

describe('status badge and label helpers', () => {
  it('maps semantic operational statuses to expected badge variants', () => {
    expect(statusBadgeClass('active')).toBe('badge-green');
    expect(statusBadgeClass('completed')).toBe('badge-green');
    expect(statusBadgeClass('in_progress')).toBe('badge-amber');
    expect(statusBadgeClass('published')).toBe('badge-blue');
    expect(statusBadgeClass('pending')).toBe('badge-amber');
    expect(statusBadgeClass('submitted')).toBe('badge-neutral');
    expect(statusBadgeClass('verified')).toBe('badge-blue');
    expect(statusBadgeClass('rejected')).toBe('badge-red');
    expect(statusBadgeClass('revoked')).toBe('badge-red');
    expect(statusBadgeClass('cancelled')).toBe('badge-red');
    expect(statusBadgeClass('valid')).toBe('badge-green');
    expect(statusBadgeClass('warning')).toBe('badge-amber');
    expect(statusBadgeClass('invalid')).toBe('badge-red');
    expect(statusBadgeClass('unknown_custom')).toBe('badge-neutral');
  });

  it('formats known statuses in Indonesian/display text and falls back cleanly', () => {
    expect(formatStatusLabel('active')).toBe('Aktif');
    expect(formatStatusLabel('in_progress')).toBe('Dalam proses');
    expect(formatStatusLabel('submitted')).toBe('Terkirim');
    expect(formatStatusLabel('revoked')).toBe('Dicabut');
    expect(formatStatusLabel('fixed')).toBe('Berurutan');
    expect(formatStatusLabel('flexible')).toBe('Fleksibel');
    expect(formatStatusLabel('not_required')).toBe('Tidak diperlukan');
    expect(formatStatusLabel('inconclusive')).toBe('Tidak konklusif');
    expect(formatStatusLabel('not_checked')).toBe('Tidak diperiksa');
    expect(formatStatusLabel('warning')).toBe('Peringatan');
    expect(formatStatusLabel('valid')).toBe('Valid');
    expect(formatStatusLabel('pending_server_validation')).toBe('Menunggu validasi server');
    expect(formatStatusLabel('custom_status')).toBe('custom status');
    expect(formatStatusLabel(null)).toBe('-');
  });
});
