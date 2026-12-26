import type {
  PatrolCheckpointDetail,
  PatrolEventDetail,
  PatrolMedia,
} from '../api/patrol';

export type PatrolMediaWithCheckpoint = PatrolMedia & {
  checkpoint?: PatrolCheckpointDetail | null;
};

export interface PatrolAlertCounts {
  unlinkedMedia: number;
  openFindings: number;
  flaggedEvents: number;
}

export function mediaRoleLabel(role?: string | null): string {
  if (role === 'checkpoint_photo') return 'Foto checkpoint';
  if (role === 'random_selfie') return 'Selfie acak';
  if (role === 'finding_photo') return 'Foto temuan';
  if (role === 'finding_resolution_photo') return 'Foto penyelesaian';
  return role ? role.replace(/_/g, ' ') : 'Bukti belum tertaut';
}

function isGenericCaption(caption: string): boolean {
  const normalized = caption.trim().toLowerCase().replace(/[.!?:-]+$/g, '').replace(/\s+/g, ' ');
  return [
    '',
    'foto',
    'photo',
    'checkpoint',
    'foto checkpoint',
    'checkpoint photo',
    'photo checkpoint',
  ].includes(normalized);
}

export function evidenceTitle(item: PatrolMediaWithCheckpoint): string {
  const caption = item.caption?.trim() ?? '';
  const checkpointName = item.checkpoint?.name?.trim() ?? '';
  if (caption && !isGenericCaption(caption)) return caption;
  if (checkpointName) return checkpointName;
  return caption || mediaRoleLabel(item.media_role);
}

export function evidenceSubtitle(item: PatrolMediaWithCheckpoint): string {
  const role = mediaRoleLabel(item.media_role);
  const checkpoint = item.checkpoint;
  if (checkpoint?.code) return `${role} · ${checkpoint.code}`;
  if (checkpoint?.name) return `${role} · ${checkpoint.name}`;
  return role;
}

function asRecord(value: unknown): Record<string, unknown> | null {
  return value && typeof value === 'object' && !Array.isArray(value)
    ? value as Record<string, unknown>
    : null;
}

function stringValue(value: unknown): string | null {
  return typeof value === 'string' && value.trim() ? value : null;
}

function payloadCheckpointRefs(payload: unknown): {
  checkpointIds: string[];
  sessionCheckpointIds: string[];
} {
  const root = asRecord(payload);
  if (!root) return { checkpointIds: [], sessionCheckpointIds: [] };
  const data = asRecord(root.data);
  const context = asRecord(root.context);
  const checkpointIds = [
    root.checkpoint_id,
    data?.checkpoint_id,
    context?.checkpoint_id,
  ].map(stringValue).filter((value): value is string => value !== null);
  const sessionCheckpointIds = [
    root.session_checkpoint_id,
    data?.session_checkpoint_id,
    context?.session_checkpoint_id,
  ].map(stringValue).filter((value): value is string => value !== null);
  return { checkpointIds, sessionCheckpointIds };
}

export function resolveEventCheckpoint(
  event: PatrolEventDetail,
  checkpoints: PatrolCheckpointDetail[],
): PatrolCheckpointDetail | null {
  const payloadRefs = payloadCheckpointRefs(event.payload);
  const sessionRefs = [
    event.session_checkpoint_id,
    ...payloadRefs.sessionCheckpointIds,
  ].map(stringValue).filter((value): value is string => value !== null);
  for (const ref of sessionRefs) {
    const match = checkpoints.find((checkpoint) => checkpoint.id === ref);
    if (match) return match;
  }
  const masterRefs = [
    event.checkpoint_id,
    ...payloadRefs.checkpointIds,
  ].map(stringValue).filter((value): value is string => value !== null);
  for (const ref of masterRefs) {
    const masterMatch = checkpoints.find((checkpoint) => checkpoint.checkpoint_id === ref)
      ?? checkpoints.find((checkpoint) => checkpoint.id === ref);
    if (masterMatch) return masterMatch;
  }
  return null;
}

export function formatEventCheckpointTitle(
  label: string,
  event: PatrolEventDetail,
  checkpoints: PatrolCheckpointDetail[],
): string {
  const checkpoint = resolveEventCheckpoint(event, checkpoints);
  if (!checkpoint?.name) return label;
  return `${label} · ${checkpoint.name}`;
}

export function eventMediaLabel(
  media: PatrolMedia,
  event: PatrolEventDetail,
  checkpoints: PatrolCheckpointDetail[],
): string {
  if (media.media_role === 'checkpoint_photo') {
    const checkpoint = resolveEventCheckpoint(event, checkpoints);
    if (checkpoint?.name) return `Foto ${checkpoint.name}`;
  }
  return mediaRoleLabel(media.media_role);
}

export function alertCountForTab(
  tab: string,
  counts: PatrolAlertCounts,
): number {
  if (tab === 'evidence') return counts.unlinkedMedia;
  if (tab === 'findings') return counts.openFindings;
  if (tab === 'activity') return counts.flaggedEvents;
  return 0;
}
