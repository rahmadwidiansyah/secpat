import { describe, expect, it } from 'vitest';
import type {
  PatrolCheckpointDetail,
  PatrolEventDetail,
  PatrolMedia,
} from '../../src/api/patrol';
import {
  alertCountForTab,
  evidenceSubtitle,
  evidenceTitle,
  formatEventCheckpointTitle,
  resolveEventCheckpoint,
} from '../../src/lib/patrolDetail';

const checkpoint: PatrolCheckpointDetail = {
  id: 'session-cp-1',
  checkpoint_id: 'master-cp-1',
  code: 'CP-01',
  name: 'Lobby Utama',
  zone_name: 'Zona Publik',
  building_name: 'Gedung A',
  planned_order: 1,
  is_required: true,
  photo_required: true,
  minimum_dwell_seconds: 30,
  status: 'visited',
  visited_at_device: '2026-12-24T01:12:00Z',
  visit_count: 1,
  checklist_results: [],
};

function makeEvent(overrides: Partial<PatrolEventDetail> = {}): PatrolEventDetail {
  return {
    id: 'event-1',
    event_type: 'patrol.checkpoint_scanned',
    validation_status: 'valid',
    received_at_server: '2026-12-24T01:12:05Z',
    media: [],
    ...overrides,
  };
}

function makeMedia(overrides: Partial<PatrolMedia> = {}): PatrolMedia {
  return {
    id: 'media-1',
    media_role: 'checkpoint_photo',
    caption: null,
    ...overrides,
  };
}

describe('patrol detail helpers', () => {
  it('resolves checkpoint names from direct event columns and legacy payload ids', () => {
    expect(resolveEventCheckpoint(makeEvent({ checkpoint_id: 'master-cp-1' }), [checkpoint]))
      .toEqual(checkpoint);
    expect(resolveEventCheckpoint(makeEvent({ session_checkpoint_id: 'session-cp-1' }), [checkpoint]))
      .toEqual(checkpoint);
    expect(resolveEventCheckpoint(
      makeEvent({ payload: { data: { checkpoint_id: 'master-cp-1' } } }),
      [checkpoint],
    )).toEqual(checkpoint);
    expect(resolveEventCheckpoint(makeEvent({ checkpoint_id: 'unknown' }), [checkpoint]))
      .toBeNull();
  });

  it('uses checkpoint name instead of generic checkpoint photo captions', () => {
    const generic = makeMedia({ caption: 'Foto checkpoint' });
    const named = { ...generic, checkpoint };
    expect(evidenceTitle(named)).toBe('Lobby Utama');
    expect(evidenceSubtitle(named)).toBe('Foto checkpoint · CP-01');

    expect(evidenceTitle(generic)).toBe('Foto checkpoint');
    expect(evidenceTitle(makeMedia({ caption: 'Selfie di area parkir' })))
      .toBe('Selfie di area parkir');
    expect(evidenceTitle(makeMedia({ caption: 'Selfie di area parkir', checkpoint })))
      .toBe('Selfie di area parkir');
  });

  it('appends checkpoint names to timeline labels', () => {
    const scanned = makeEvent({ checkpoint_id: 'master-cp-1' });
    expect(formatEventCheckpointTitle('Checkpoint dipindai', scanned, [checkpoint]))
      .toBe('Checkpoint dipindai · Lobby Utama');
    expect(formatEventCheckpointTitle('Patroli dimulai', makeEvent(), [checkpoint]))
      .toBe('Patroli dimulai');
  });

  it('maps attention counts to the relevant tabs only', () => {
    const alerts = { unlinkedMedia: 1, openFindings: 2, flaggedEvents: 3 };
    expect(alertCountForTab('evidence', alerts)).toBe(1);
    expect(alertCountForTab('findings', alerts)).toBe(2);
    expect(alertCountForTab('activity', alerts)).toBe(3);
    expect(alertCountForTab('checkpoint', alerts)).toBe(0);
  });
});
