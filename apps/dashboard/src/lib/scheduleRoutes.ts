export type RouteTargetRow = {
  route_id: string;
  expected_patrol_count: number;
};

export type TemplateRoute = {
  route_id: string;
  expected_patrol_count?: number;
  sort_order?: number;
};

export function templateRows(routes: TemplateRoute[] | null | undefined): RouteTargetRow[] {
  return [...(routes ?? [])]
    .sort((a, b) => (a.sort_order ?? 0) - (b.sort_order ?? 0))
    .map((route) => ({
      route_id: route.route_id,
      expected_patrol_count: Number(route.expected_patrol_count) || 1,
    }));
}

export function validateRouteRows(rows: RouteTargetRow[]): string | null {
  if (!rows.length) return 'Pilih minimal satu rute.';
  const seen = new Set<string>();
  for (const row of rows) {
    if (!row.route_id) return 'Rute wajib dipilih pada setiap baris.';
    if (seen.has(row.route_id)) return 'Rute tidak boleh dipilih lebih dari sekali.';
    seen.add(row.route_id);
    const target = Number(row.expected_patrol_count);
    if (!Number.isInteger(target) || target < 1) {
      return 'Target putaran minimal 1.';
    }
    if (target > 50) {
      return 'Target putaran maksimal 50.';
    }
  }
  return null;
}

export function normalizeRouteRows(rows: RouteTargetRow[]): RouteTargetRow[] {
  return rows.map((row, index) => ({
    route_id: row.route_id,
    expected_patrol_count: Number(row.expected_patrol_count),
    sort_order: index,
  })) as RouteTargetRow[];
}
