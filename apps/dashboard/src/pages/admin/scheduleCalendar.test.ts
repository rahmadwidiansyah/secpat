import { describe, expect, it } from 'vitest';

import {
  buildMonthGrid,
  formatDayHeading,
  groupSchedulesByDate,
  monthTitle,
  shiftMonth,
} from './scheduleCalendar';

describe('grid kalender bulanan', () => {
  it('Desember 2026 mulai dari Senin 30 November dan berakhir kelipatan 7', () => {
    const grid = buildMonthGrid(2026, 11, new Date(2026, 11, 15));

    expect(grid[0].date).toBe('2026-11-30');
    expect(grid[0].inMonth).toBe(false);
    expect(grid.length % 7).toBe(0);
    expect(grid.find((c) => c.date === '2026-12-31')?.inMonth).toBe(true);
    expect(grid.filter((c) => c.isToday).map((c) => c.date)).toEqual(['2026-12-15']);
  });

  it('Februari 2027 yang mulai Senin pas empat minggu', () => {
    const grid = buildMonthGrid(2027, 1, new Date(2027, 1, 10));

    expect(grid[0].date).toBe('2027-02-01');
    expect(grid[0].inMonth).toBe(true);
    expect(grid).toHaveLength(28);
    expect(grid[27].date).toBe('2027-02-28');
  });

  it('semua hari dalam bulan selalu terwakili', () => {
    const grid = buildMonthGrid(2026, 11, new Date(2026, 11, 1));
    const inMonth = grid.filter((c) => c.inMonth);

    expect(inMonth).toHaveLength(31);
    expect(inMonth[0].date).toBe('2026-12-01');
    expect(inMonth[30].date).toBe('2026-12-31');
  });
});

describe('pengelompokan jadwal per tanggal', () => {
  it('duty_date ISO dan polos mengelompok ke kunci yang sama', () => {
    const grouped = groupSchedulesByDate([
      { duty_date: '2026-12-15T00:00:00.000Z' },
      { duty_date: '2026-12-15' },
      { duty_date: '2026-12-16' },
    ]);

    expect(grouped.get('2026-12-15')).toHaveLength(2);
    expect(grouped.get('2026-12-16')).toHaveLength(1);
    expect(grouped.has('2026-12-17')).toBe(false);
  });
});

describe('navigasi dan judul Bahasa Indonesia', () => {
  it('shiftMonth melintasi batas tahun', () => {
    expect(shiftMonth(2026, 11, 1)).toEqual({ year: 2027, month: 0 });
    expect(shiftMonth(2026, 0, -1)).toEqual({ year: 2025, month: 11 });
    expect(shiftMonth(2026, 5, -7)).toEqual({ year: 2025, month: 10 });
  });

  it('judul bulan dan tanggal panjang berbahasa Indonesia', () => {
    expect(monthTitle(2026, 11)).toBe('Desember 2026');
    expect(formatDayHeading('2026-12-15')).toBe('Selasa, 15 Desember 2026');
  });
});
