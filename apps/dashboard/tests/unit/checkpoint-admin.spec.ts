import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const page = readFileSync(resolve(process.cwd(), 'src/pages/admin/CheckpointAdmin.vue'), 'utf8');
const styles = readFileSync(resolve(process.cwd(), 'src/styles.css'), 'utf8');

describe('CheckpointAdmin contract', () => {
  it('supports checkpoint scan and checklist settings', () => {
    expect(page).toContain('requires_photo');
    expect(page).toContain('selfie_eligible');
    expect(page).toContain('gps_required');
    expect(page).toContain('checklist_items');
    expect(page).toContain('item_key');
    expect(page).toContain('is_required');
    expect(page).toContain('sort_order');
  });

  it('loads the saved checkpoint before editing its checklist', () => {
    expect(page).toContain("admin.get('/admin/checkpoints'");
    expect(page).toContain('checklistItems');
  });

  it('scopes the room picker to the selected zone', () => {
    expect(page).toContain('roomsForZone');
    expect(page).toContain('v-for="room in group.rooms"');
    expect(page).toContain('roomGroups');
    expect(page).toContain('@change="onZoneChange"');
  });

  it('creates checkpoints from a room with auto-filled fields and safe defaults', () => {
    for (const token of [
      'checkpointDraft',
      'CHECKPOINT_DEFAULTS',
      'Dari ruangan',
      'Checkpoint area',
      '@change="onRoomChange"',
      'regenerateCode',
      'codeTouched',
      'code-input-row',
    ]) {
      expect(page).toContain(token);
    }
  });

  it('lets a supervisor delete a checkpoint with confirmation and in-use feedback', () => {
    for (const token of [
      'removeCheckpoint',
      "admin.remove('/admin/checkpoints'",
      'window.confirm',
      'RESOURCE_IN_USE',
      'Nonaktifkan saja',
      'Hapus checkpoint',
      'Menghapus',
    ]) {
      expect(page).toContain(token);
    }
  });

  it('renders options as labelled choice cards with section guidance and unstretched controls', () => {
    for (const token of [
      'choice-card',
      'choice-card-copy',
      'choice-card-title',
      'choice-card-help',
      'form-section-head',
      'form-section-help',
      'form-empty',
      'GPS wajib',
      'Petugas harus berada dalam radius GPS saat checkpoint dikunjungi',
      'Wajib diisi',
      "input:not([type='checkbox'])",
    ]) {
      expect(page).toContain(token);
    }
    expect(styles).toContain('.choice-card');
    expect(styles).toContain('input:focus-visible');
  });

  it('batch creates checkpoints from selected rooms with progress and per-item results', () => {
    for (const token of [
      'Tambah massal',
      'batchSelectedIds',
      'batchGroups',
      'batchShowAll',
      'batchRequiresPhoto',
      'batchSelfieEligible',
      'submitBatch',
      'sortRoomsForBatch',
      'Checkpoint nonaktif',
      'Sudah ada:',
    ]) {
      expect(page).toContain(token);
    }
  });
});
