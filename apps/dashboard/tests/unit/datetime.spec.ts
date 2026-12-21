import { describe, expect, it } from 'vitest';
import {
  addMonths,
  formatDateTime,
  formatDateTimeField,
  formatTime24,
  isoToWallClock,
  monthGrid,
  nextTimeSegment,
  parseDateTimeInput,
  parseTimeSegment,
  popoverPosition,
  scheduleTimeError,
  toDateTimeLocal,
  todayLocalDate,
  wallClockToIso,
} from '../../src/lib/datetime';

describe('datetime helpers', () => {
  it('round-trips a local wall clock through datetime-local', () => {
    const local = new Date(2026, 11, 10, 14, 30);
    expect(toDateTimeLocal(local.toISOString())).toBe('2026-12-10T14:30');
  });

  it('returns today as a local YYYY-MM-DD date', () => {
    expect(todayLocalDate(new Date(2026, 11, 10, 23, 59))).toBe('2026-12-10');
  });

  it('keeps shift wall-clock times unchanged in both directions', () => {
    expect(isoToWallClock('2026-12-21T16:00:00Z')).toBe('2026-12-21T16:00');
    expect(isoToWallClock('2026-12-21T23:00:00Z')).toBe('2026-12-21T23:00');
    expect(isoToWallClock(null)).toBe('');
    expect(wallClockToIso('2026-12-21T16:00')).toBe('2026-12-21T16:00:00Z');
    expect(wallClockToIso('2026-12-21T16:00:30')).toBe('2026-12-21T16:00:00Z');
    expect(wallClockToIso('')).toBe('');
  });

  it('formats invalid or missing values with a fallback', () => {
    expect(formatDateTime(null)).toBe('-');
    expect(formatDateTime('bukan-tanggal')).toBe('-');
  });

  it('rejects a schedule whose end is not after its start', () => {
    expect(scheduleTimeError('2026-12-10T10:15', '2026-12-09T17:11')).toBe('Jam selesai harus setelah jam mulai.');
    expect(scheduleTimeError('2026-12-10T10:15', '2026-12-10T10:15')).toBe('Jam selesai harus setelah jam mulai.');
    expect(scheduleTimeError('2026-12-10T10:15', '2026-12-10T11:15')).toBeNull();
    expect(scheduleTimeError('', '2026-12-10T11:15')).toBeNull();
  });
});

describe('picker helpers', () => {
  it('pads hours and minutes to two digits', () => {
    expect(formatTime24(8, 5)).toBe('08:05');
    expect(formatTime24(0, 0)).toBe('00:00');
    expect(formatTime24(23, 59)).toBe('23:59');
  });

  it('renders an Indonesian date with 24-hour time', () => {
    expect(formatDateTimeField('2026-12-13T08:30', true)).toBe('13 Des 2026 · 08:30');
    expect(formatDateTimeField('2026-12-13', false)).toBe('13 Des 2026');
  });

  it('renders an empty string for empty or invalid values', () => {
    expect(formatDateTimeField('', true)).toBe('');
    expect(formatDateTimeField('bukan-tanggal', true)).toBe('');
  });

  it('accepts slash, dash, and ISO order with a time', () => {
    const baseDate = '2026-12-13T08:30';
    expect(parseDateTimeInput('13/12/2026 14:05', { baseDate })).toBe('2026-12-13T14:05');
    expect(parseDateTimeInput('13-12-2026 14:05', { baseDate })).toBe('2026-12-13T14:05');
    expect(parseDateTimeInput('2026-12-13 14:05', { baseDate })).toBe('2026-12-13T14:05');
  });

  it('combines a date-only input with the base time', () => {
    expect(parseDateTimeInput('13/12/2026', { baseDate: '2026-12-13T08:30' })).toBe('2026-12-13T08:30');
  });

  it('combines a time-only input with the selected date', () => {
    expect(parseDateTimeInput('14:05', { baseDate: '2026-12-13T08:30' })).toBe('2026-12-13T14:05');
  });

  it('rejects impossible calendar values instead of rolling them over', () => {
    const baseDate = '2026-12-13T08:30';
    expect(parseDateTimeInput('31/02/2026 10:00', { baseDate })).toBeNull();
    expect(parseDateTimeInput('29/02/2025 10:00', { baseDate })).toBeNull();
    expect(parseDateTimeInput('13/13/2026 10:00', { baseDate })).toBeNull();
    expect(parseDateTimeInput('13/12/2026 24:00', { baseDate })).toBeNull();
    expect(parseDateTimeInput('13/12/2026 10:60', { baseDate })).toBeNull();
  });

  it('accepts 29 February in a leap year', () => {
    expect(parseDateTimeInput('29/02/2024 10:00', { baseDate: '2026-12-13T08:30' })).toBe('2024-02-29T10:00');
  });

  it('returns an empty string for blank input and null for garbage', () => {
    expect(parseDateTimeInput('   ', { baseDate: '2026-12-13T08:30' })).toBe('');
    expect(parseDateTimeInput('kemarin', { baseDate: '2026-12-13T08:30' })).toBeNull();
  });

  it('parses date-only fields without a time', () => {
    expect(parseDateTimeInput('13/12/2026', { withTime: false })).toBe('2026-12-13');
    expect(parseDateTimeInput('13/12/2026 10:00', { withTime: false })).toBeNull();
  });

  it('returns six Monday-first weeks with neighbour days dimmed', () => {
    const grid = monthGrid(2026, 11); // December 2026, month is 0-based
    expect(grid).toHaveLength(42);
    expect(grid[0].date.getDay()).toBe(1); // Monday
    expect(grid[0].date.getDate()).toBe(30); // 30 Nov
    expect(grid[0].inMonth).toBe(false);
    expect(grid.filter((cell) => cell.inMonth)).toHaveLength(31);
  });

  it('moves across year boundaries without day overflow', () => {
    const next = addMonths(new Date(2026, 11, 31), 1);
    expect(next.getFullYear()).toBe(2027);
    expect(next.getMonth()).toBe(0);
    expect(next.getDate()).toBe(1);
  });

  it('clamps typed time segments to their range', () => {
    expect(parseTimeSegment('8', 23)).toBe(8);
    expect(parseTimeSegment('23', 23)).toBe(23);
    expect(parseTimeSegment('24', 23)).toBe(23);
    expect(parseTimeSegment('', 59)).toBeNull();
    expect(parseTimeSegment('ab', 59)).toBeNull();
  });

  it('flips the popover above the trigger when there is no room below', () => {
    const trigger = { top: 500, bottom: 530, left: 100, width: 200 };
    const pos = popoverPosition(trigger, { width: 320, height: 380 }, { width: 1280, height: 720 });
    expect(pos.top + 380).toBeLessThanOrEqual(trigger.top);
  });

  it('clamps the popover inside the viewport near the right edge', () => {
    const trigger = { top: 100, bottom: 130, left: 1200, width: 70 };
    const pos = popoverPosition(trigger, { width: 320, height: 380 }, { width: 1280, height: 720 });
    expect(pos.left).toBeGreaterThanOrEqual(8);
    expect(pos.left + 320).toBeLessThanOrEqual(1280 - 8);
  });

  it('keeps one typed digit as a segment draft', () => {
    expect(nextTimeSegment('2', 23)).toEqual({ draft: '2', value: 2, done: false });
    expect(nextTimeSegment('', 59)).toEqual({ draft: '', value: null, done: false });
  });

  it('commits a segment draft on the second digit and clamps it', () => {
    expect(nextTimeSegment('23', 23)).toEqual({ draft: '23', value: 23, done: true });
    expect(nextTimeSegment('29', 23)).toEqual({ draft: '29', value: 23, done: true });
  });

  it('ignores non-digits in a segment draft', () => {
    expect(nextTimeSegment('a', 59)).toEqual({ draft: '', value: null, done: false });
    expect(nextTimeSegment('1a2', 59)).toEqual({ draft: '12', value: 12, done: true });
  });
});
