export function slugifyCode(value: string, max = 40): string {
  const slug = value
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toUpperCase()
    .replace(/[^A-Z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
  const trimmed = slug.slice(0, max).replace(/-+$/g, '');
  return trimmed || 'BARU'.slice(0, max);
}

function fitCode(value: string, max: number): string {
  const trimmed = value.slice(0, max).replace(/-+$/g, '');
  return trimmed || value.slice(0, max);
}

export function uniqueCode(base: string, existing: Iterable<string>, max = 40): string {
  const used = new Set(Array.from(existing, (code) => String(code).trim().toUpperCase()));
  const normalized = fitCode(base.trim() || 'BARU', max);

  if (!used.has(normalized.toUpperCase())) return normalized;

  let counter = 2;
  while (counter < 10000) {
    const suffix = `-${counter}`;
    const candidate = `${fitCode(normalized, Math.max(1, max - suffix.length))}${suffix}`;
    if (!used.has(candidate.toUpperCase())) return candidate;
    counter++;
  }

  return fitCode(normalized, max);
}

export function buildingSlug(code: string): string {
  const stripped = code.trim().toUpperCase().replace(/^(TVRI|BLD)-/, '');
  return slugifyCode(stripped, 40);
}

export function floorSlug(label: string): string {
  const trimmed = label.trim();
  const numbered = /^lantai\s+(-?\d+)$/i.exec(trimmed);
  if (numbered) return `L${numbered[1]}`;
  return slugifyCode(trimmed, 40);
}

export function buildingCode(name: string, existing: Iterable<string> = [], max = 30): string {
  return uniqueCode(`BLD-${slugifyCode(name, max)}`, existing, max);
}

export function floorCode(
  floorNumber: number | string | null | undefined,
  existing: Iterable<string> = [],
  max = 30,
): string {
  const raw = typeof floorNumber === 'number'
    ? (Number.isFinite(floorNumber) ? String(floorNumber) : '')
    : String(floorNumber ?? '').trim();
  const body = raw === ''
    ? 'BARU'
    : /^-?\d+(?:\.\d+)?$/.test(raw)
      ? raw
      : slugifyCode(raw, max);
  return uniqueCode(`L${body === 'BARU' ? '-BARU' : body}`, existing, max);
}

export function zoneCode(
  buildingCodeValue: string,
  floorLabelOrName: string,
  existing: Iterable<string> = [],
  max = 30,
): string {
  return uniqueCode(`Z-${buildingSlug(buildingCodeValue)}-${floorSlug(floorLabelOrName)}`, existing, max);
}

export function roomCode(name: string, existing: Iterable<string> = [], max = 40): string {
  return uniqueCode(slugifyCode(name, max), existing, max);
}

export function checkpointCode(
  input: { buildingCode?: string | null; roomCode?: string | null; name?: string | null },
  existing: Iterable<string> = [],
  max = 40,
): string {
  const building = input.buildingCode?.trim() ? buildingSlug(input.buildingCode) : '';
  const body = input.roomCode?.trim()
    ? slugifyCode(input.roomCode, max)
    : slugifyCode(input.name ?? '', max);
  const base = building ? `CP-${building}-${body}` : `CP-${body}`;
  return uniqueCode(base, existing, max);
}

export function shiftCode(name: string, existing: Iterable<string> = [], max = 30): string {
  const body = name.trim().replace(/^shift[\s-]+/i, '');
  return uniqueCode(`SH-${slugifyCode(body, max)}`, existing, max);
}

export function routeCode(name: string, existing: Iterable<string> = [], max = 40): string {
  const body = name.trim().replace(/^rute[\s-]+/i, '');
  return uniqueCode(`R-${slugifyCode(body, max)}`, existing, max);
}
