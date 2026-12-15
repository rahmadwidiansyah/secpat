export interface CalendarCell {
  /** Tanggal lokal format YYYY-MM-DD. */
  date: string;
  day: number;
  inMonth: boolean;
  isToday: boolean;
}

const MONTH_NAMES_ID = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

const WEEKDAY_NAMES_ID = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];

function toDateString(d: Date): string {
  const mm = `${d.getMonth() + 1}`.padStart(2, '0');
  const dd = `${d.getDate()}`.padStart(2, '0');
  return `${d.getFullYear()}-${mm}-${dd}`;
}

/** Grid kalender Senin–Minggu untuk satu bulan, diisi hari bulan tetangga di ujungnya. */
export function buildMonthGrid(year: number, month: number, today: Date): CalendarCell[] {
  const first = new Date(year, month, 1);
  const startOffset = (first.getDay() + 6) % 7;
  const daysInMonth = new Date(year, month + 1, 0).getDate();
  const cellsCount = Math.ceil((startOffset + daysInMonth) / 7) * 7;
  const todayStr = toDateString(today);

  const cells: CalendarCell[] = [];
  for (let i = 0; i < cellsCount; i++) {
    const d = new Date(year, month, 1 - startOffset + i);
    const date = toDateString(d);
    cells.push({
      date,
      day: d.getDate(),
      inMonth: d.getMonth() === month && d.getFullYear() === year,
      isToday: date === todayStr,
    });
  }
  return cells;
}

export function groupSchedulesByDate<T extends { duty_date: string }>(rows: T[]): Map<string, T[]> {
  const grouped = new Map<string, T[]>();
  for (const row of rows) {
    const key = String(row.duty_date).slice(0, 10);
    const list = grouped.get(key);
    if (list) list.push(row);
    else grouped.set(key, [row]);
  }
  return grouped;
}

export function shiftMonth(
  year: number,
  month: number,
  delta: number,
): { year: number; month: number } {
  const total = year * 12 + month + delta;
  return {
    year: Math.floor(total / 12),
    month: ((total % 12) + 12) % 12,
  };
}

export function monthTitle(year: number, month: number): string {
  return `${MONTH_NAMES_ID[month]} ${year}`;
}

/** Judul panjang Bahasa Indonesia, mis. "Selasa, 15 Desember 2026". */
export function formatDayHeading(dateStr: string): string {
  const [y, m, d] = dateStr.slice(0, 10).split('-').map(Number);
  const dt = new Date(y, m - 1, d);
  return `${WEEKDAY_NAMES_ID[dt.getDay()]}, ${d} ${MONTH_NAMES_ID[m - 1]} ${y}`;
}
