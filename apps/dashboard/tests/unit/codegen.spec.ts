import { describe, expect, it } from 'vitest';
import {
  buildingCode,
  buildingSlug,
  checkpointCode,
  floorCode,
  floorSlug,
  roomCode,
  routeCode,
  shiftCode,
  slugifyCode,
  uniqueCode,
  zoneCode,
} from '../../src/lib/codegen';

describe('slugifyCode', () => {
  it('normalizes names into uppercase dash-separated codes', () => {
    expect(slugifyCode('Ruang Kepala Sub Bagian Tata Usaha')).toBe('RUANG-KEPALA-SUB-BAGIAN-TATA-USAHA');
    expect(slugifyCode('Café / Lobby__Utama', 16)).toBe('CAFE-LOBBY-UTAMA');
    expect(slugifyCode('   ')).toBe('BARU');
  });

  it('truncates without leaving a trailing dash', () => {
    const result = slugifyCode('Ruang Rapat Besar', 11);
    expect(result.length).toBeLessThanOrEqual(11);
    expect(result.endsWith('-')).toBe(false);
  });
});

describe('uniqueCode', () => {
  it('adds numeric suffixes while respecting the max length', () => {
    expect(uniqueCode('CP-A', [])).toBe('CP-A');
    expect(uniqueCode('CP-A', ['CP-A', 'CP-A-2'])).toBe('CP-A-3');
    expect(uniqueCode('ABCDEF', ['ABCDEF'], 8)).toBe('ABCDEF-2');
    expect(uniqueCode('ABCDEF', ['ABCDEF'], 8).length).toBeLessThanOrEqual(8);
  });

  it('compares existing codes case-insensitively', () => {
    expect(uniqueCode('cp-a', ['CP-A'])).toBe('cp-a-2');
  });
});

describe('building and floor generators', () => {
  it('strips building prefixes for nested codes', () => {
    expect(buildingSlug('TVRI-GPO')).toBe('GPO');
    expect(buildingSlug('BLD-CHECK')).toBe('CHECK');
    expect(buildingSlug('TVRI-GEDUNG_3')).toBe('GEDUNG-3');
  });

  it('maps floor labels to short codes', () => {
    expect(floorSlug('Lantai 2')).toBe('L2');
    expect(floorSlug('Basement')).toBe('BASEMENT');
  });

  it('generates building codes with unique suffixes and max length', () => {
    expect(buildingCode('Gedung Utama')).toBe('BLD-GEDUNG-UTAMA');
    expect(buildingCode('Gedung Utama', ['BLD-GEDUNG-UTAMA'])).toBe('BLD-GEDUNG-UTAMA-2');
    expect(buildingCode('Gedung dengan nama yang sangat panjang sekali').length).toBeLessThanOrEqual(30);
  });

  it('generates floor codes from floor numbers', () => {
    expect(floorCode(1)).toBe('L1');
    expect(floorCode(2, ['L2'])).toBe('L2-2');
    expect(floorCode(null)).toBe('L-BARU');
  });
});

describe('zone, room, checkpoint, shift, and route generators', () => {
  it('builds zone codes from building and floor', () => {
    expect(zoneCode('TVRI-GPO', 'Lantai 1')).toBe('Z-GPO-L1');
    expect(zoneCode('TVRI-GPO', 'Lantai 1', ['Z-GPO-L1'])).toBe('Z-GPO-L1-2');
    expect(zoneCode('TVRI-GEDUNG_3', 'Lantai 1').length).toBeLessThanOrEqual(30);
  });

  it('builds room codes from room names', () => {
    expect(roomCode('Ruang Rapat')).toBe('RUANG-RAPAT');
    expect(roomCode('Ruang Rapat', ['RUANG-RAPAT'])).toBe('RUANG-RAPAT-2');
    expect(roomCode('Ruang dengan nama yang sangat panjang sekali untuk diuji').length).toBeLessThanOrEqual(40);
  });

  it('builds checkpoint codes for room and area modes', () => {
    expect(
      checkpointCode({ buildingCode: 'TVRI-GPO', roomCode: 'SEKRE', name: 'Ruang Sekretariat' }),
    ).toBe('CP-GPO-SEKRE');
    expect(
      checkpointCode({ buildingCode: 'TVRI-KANTIN', name: 'Kantin & Parkir Barat' }),
    ).toBe('CP-KANTIN-KANTIN-PARKIR-BARAT');
    expect(
      checkpointCode(
        { buildingCode: 'TVRI-GPO', roomCode: 'SEKRE', name: 'Ruang Sekretariat' },
        ['CP-GPO-SEKRE'],
      ),
    ).toBe('CP-GPO-SEKRE-2');
    expect(
      checkpointCode({ buildingCode: 'TVRI-GPO', roomCode: 'SEKRE', name: 'Ruang Sekretariat' }).length,
    ).toBeLessThanOrEqual(40);
  });

  it('builds shift codes without the Shift prefix', () => {
    expect(shiftCode('Shift Pagi')).toBe('SH-PAGI');
    expect(shiftCode('Pagi')).toBe('SH-PAGI');
    expect(shiftCode('Shift Pagi', ['SH-PAGI'])).toBe('SH-PAGI-2');
  });

  it('builds route codes without the Rute prefix', () => {
    expect(routeCode('Rute Patroli TVRI')).toBe('R-PATROLI-TVRI');
    expect(routeCode('Rute Patroli TVRI', ['R-PATROLI-TVRI'])).toBe('R-PATROLI-TVRI-2');
  });
});
