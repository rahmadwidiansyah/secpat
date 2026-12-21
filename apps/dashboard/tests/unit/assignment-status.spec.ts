import { describe, expect, it } from 'vitest';
import fixture from '../fixtures/assignment-execution.json';
import { executionStatusBadgeClass, executionStatusLabel, routeProgressLabel } from '../../src/lib/assignmentStatus';

describe('assignmentStatus', () => {
  it('maps every execution status to an Indonesian label', () => {
    expect(executionStatusLabel('cancelled')).toBe('Dibatalkan');
    expect(executionStatusLabel('not_started')).toBe('Belum mulai');
    expect(executionStatusLabel('missed')).toBe('Terlewat');
    expect(executionStatusLabel('on_duty')).toBe('Sedang bertugas');
    expect(executionStatusLabel('patrolling')).toBe('Sedang patroli');
    expect(executionStatusLabel('completed')).toBe('Selesai');
    expect(executionStatusLabel('incomplete')).toBe('Tidak lengkap');
    expect(executionStatusLabel('not_patrolled')).toBe('Tidak dikerjakan');
    expect(executionStatusLabel(null)).toBe('-');
  });

  it('covers every fixture status with a non-empty label', () => {
    for (const row of fixture.assignments) {
      expect(executionStatusLabel(row.execution_status)).not.toBe('-');
    }
  });

  it('assigns readable badge variants', () => {
    expect(executionStatusBadgeClass('completed')).toBe('badge-green');
    expect(executionStatusBadgeClass('on_duty')).toBe('badge-blue');
    expect(executionStatusBadgeClass('patrolling')).toBe('badge-amber');
    expect(executionStatusBadgeClass('missed')).toBe('badge-red');
    expect(executionStatusBadgeClass('not_patrolled')).toBe('badge-red');
    expect(executionStatusBadgeClass('not_started')).toBe('badge-neutral');
  });

  it('formats route progress as completed over target', () => {
    expect(routeProgressLabel(2, 3)).toBe('2/3 putaran');
    expect(routeProgressLabel(0, 1)).toBe('0/1 putaran');
  });
});
