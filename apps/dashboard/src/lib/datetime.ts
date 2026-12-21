export function toDateTimeLocal(value: string | Date | null | undefined): string {
  if (!value) return '';
  const date = value instanceof Date ? value : new Date(value);
  if (Number.isNaN(date.getTime())) return '';
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}T${pad(date.getHours())}:${pad(date.getMinutes())}`;
}

/**
 * Reads a Zulu ISO timestamp as wall clock (`YYYY-MM-DDTHH:mm`) without
 * converting to the browser timezone. Shift and schedule times are stored as
 * wall clock in UTC, so the dashboard must show them unchanged.
 */
export function isoToWallClock(value: string | null | undefined): string {
  if (!value) return '';
  const match = /^(\d{4}-\d{2}-\d{2})T(\d{2}):(\d{2})/.exec(value);
  return match ? `${match[1]}T${match[2]}:${match[3]}` : toDateTimeLocal(value);
}

/**
 * Converts a wall clock (`YYYY-MM-DDTHH:mm`) to a Zulu ISO string without
 * shifting by the browser offset, matching how the server stores shift times.
 */
export function wallClockToIso(value: string | null | undefined): string {
  if (!value) return '';
  const match = /^(\d{4}-\d{2}-\d{2}T\d{2}:\d{2})(?::\d{2})?$/.exec(value);
  if (match) return `${match[1]}:00Z`;
  const date = new Date(value);
  return Number.isNaN(date.getTime()) ? '' : date.toISOString();
}

export function formatDateTime(value: string | Date | null | undefined, fallback = '-'): string {
  if (!value) return fallback;
  const date = value instanceof Date ? value : new Date(value);
  if (Number.isNaN(date.getTime())) return fallback;
  return date.toLocaleString('id-ID', { dateStyle: 'medium', timeStyle: 'short' });
}

export function todayLocalDate(today = new Date()): string {
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${today.getFullYear()}-${pad(today.getMonth() + 1)}-${pad(today.getDate())}`;
}

/** Validates a schedule edit before it reaches the API. */
export function scheduleTimeError(startsAt: string, endsAt: string): string | null {
  if (!startsAt || !endsAt) return null;
  const start = new Date(startsAt);
  const end = new Date(endsAt);
  if (Number.isNaN(start.getTime()) || Number.isNaN(end.getTime())) return null;
  return end.getTime() <= start.getTime() ? 'Jam selesai harus setelah jam mulai.' : null;
}

const pad2 = (n: number) => String(n).padStart(2, '0');

export function formatTime24(hour: number, minute: number): string {
  return `${pad2(hour)}:${pad2(minute)}`;
}

export function formatDateTimeField(value: string, withTime = true): string {
  if (!value) return '';
  const date = parseLocalDate(value);
  if (Number.isNaN(date.getTime())) return '';
  const day = date.toLocaleDateString('id-ID', { day: 'numeric', month: 'short', year: 'numeric' });
  return withTime ? `${day} · ${formatTime24(date.getHours(), date.getMinutes())}` : day;
}

export interface ParseDateTimeOptions {
  withTime?: boolean;
  /** Current value, used to fill the missing half of a partial input. */
  baseDate?: string;
}

export function parseDateTimeInput(raw: string, options: ParseDateTimeOptions = {}): string | null {
  const withTime = options.withTime ?? true;
  const text = raw.trim();
  if (!text) return '';

  const base = baseParts(options.baseDate);
  let year: number;
  let month: number;
  let day: number;
  let hour: number;
  let minute: number;

  const iso = /^(\d{4})-(\d{1,2})-(\d{1,2})(?:[ T](\d{1,2}):(\d{2}))?$/.exec(text);
  const dayFirst = /^(\d{1,2})[/-](\d{1,2})[/-](\d{4})(?:\s+(\d{1,2}):(\d{2}))?$/.exec(text);
  const timeOnly = /^(\d{1,2}):(\d{2})$/.exec(text);

  if (iso) {
    year = +iso[1];
    month = +iso[2];
    day = +iso[3];
    hour = iso[4] !== undefined ? +iso[4] : base.hour;
    minute = iso[5] !== undefined ? +iso[5] : base.minute;
    if (!withTime && iso[4] !== undefined) return null;
  } else if (dayFirst) {
    day = +dayFirst[1];
    month = +dayFirst[2];
    year = +dayFirst[3];
    hour = dayFirst[4] !== undefined ? +dayFirst[4] : base.hour;
    minute = dayFirst[5] !== undefined ? +dayFirst[5] : base.minute;
    if (!withTime && dayFirst[4] !== undefined) return null;
  } else if (timeOnly && withTime) {
    year = base.year;
    month = base.month;
    day = base.day;
    hour = +timeOnly[1];
    minute = +timeOnly[2];
  } else {
    return null;
  }

  if (!isRealDate(year, month, day) || hour > 23 || minute > 59) return null;
  const date = `${year}-${pad2(month)}-${pad2(day)}`;
  return withTime ? `${date}T${formatTime24(hour, minute)}` : date;
}

export function monthGrid(year: number, month: number): Array<{ date: Date; inMonth: boolean }> {
  const first = new Date(year, month, 1);
  const mondayOffset = (first.getDay() + 6) % 7;
  const start = new Date(year, month, 1 - mondayOffset);
  return Array.from({ length: 42 }, (_, index) => {
    const date = new Date(start.getFullYear(), start.getMonth(), start.getDate() + index);
    return { date, inMonth: date.getMonth() === month };
  });
}

export function addMonths(date: Date, delta: number): Date {
  return new Date(date.getFullYear(), date.getMonth() + delta, 1);
}

export function parseTimeSegment(raw: string, max: number): number | null {
  const digits = raw.trim();
  if (!/^\d+$/.test(digits)) return null;
  return Math.min(Number(digits), max);
}

/**
 * Draft state for a two-digit time segment: one digit stays editable,
 * the second digit commits (clamped to `max`).
 */
export function nextTimeSegment(raw: string, max: number): { draft: string; value: number | null; done: boolean } {
  const draft = raw.replace(/\D/g, '').slice(0, 2);
  if (!draft) return { draft: '', value: null, done: false };
  return { draft, value: Math.min(Number(draft), max), done: draft.length === 2 };
}

export interface AnchorRect { top: number; bottom: number; left: number; width: number }
export interface PopoverSize { width: number; height: number }
export interface ViewportSize { width: number; height: number }

export function popoverPosition(
  anchor: AnchorRect,
  size: PopoverSize,
  viewport: ViewportSize,
): { top: number; left: number } {
  const margin = 8;
  const gap = 6;
  let top = anchor.bottom + gap;
  if (top + size.height > viewport.height - margin) top = anchor.top - size.height - gap;
  top = Math.max(margin, Math.min(top, viewport.height - size.height - margin));
  const left = Math.max(margin, Math.min(anchor.left, viewport.width - size.width - margin));
  return { top, left };
}

function parseLocalDate(value: string): Date {
  const dateOnly = /^(\d{4})-(\d{2})-(\d{2})$/.exec(value);
  if (dateOnly) return new Date(+dateOnly[1], +dateOnly[2] - 1, +dateOnly[3]);
  return new Date(value);
}

function baseParts(baseDate?: string) {
  const date = baseDate ? baseDate.slice(0, 10) : todayLocalDate();
  const [year, month, day] = date.split('-').map(Number);
  const time = baseDate && baseDate.includes(':') ? baseDate.slice(11, 16) : '00:00';
  const [hour, minute] = time.split(':').map(Number);
  return { year, month, day, hour, minute };
}

function isRealDate(year: number, month: number, day: number): boolean {
  if (month < 1 || month > 12 || day < 1) return false;
  const date = new Date(year, month - 1, day);
  return date.getFullYear() === year && date.getMonth() === month - 1 && date.getDate() === day;
}
