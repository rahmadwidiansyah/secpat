import { describe, expect, it } from 'vitest';
import {
  INCIDENT_LIST_REFRESH_MS,
  OPERATIONAL_MONITOR_REFRESH_MS,
  OVERVIEW_REFRESH_MS,
} from './refreshCadence';

describe('refresh cadence', () => {
  it('keeps operational screens at 30 seconds and incidents at 15 seconds', () => {
    expect(OVERVIEW_REFRESH_MS).toBe(30000);
    expect(OPERATIONAL_MONITOR_REFRESH_MS).toBe(30000);
    expect(INCIDENT_LIST_REFRESH_MS).toBe(15000);
  });
});
