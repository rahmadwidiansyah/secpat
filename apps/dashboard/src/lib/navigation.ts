// Single source for sidebar grouping so the topbar eyebrow never drifts from navigation.
export type NavSection = { label: string; paths: string[] };

export const NAV_SECTIONS: NavSection[] = [
  {
    label: 'Operasional',
    paths: ['/overview', '/map', '/incidents', '/admin/patrol', '/admin/duty'],
  },
  {
    label: 'Konfigurasi',
    paths: [
      '/admin/shifts',
      '/admin/schedules',
      '/admin/assignments',
      '/admin/routes',
      '/admin/checkpoints',
      '/admin/qr-codes',
      '/admin/buildings',
      '/admin/directory',
      '/admin/zones',
      '/admin/guards',
      '/admin/devices',
      '/admin/settings',
    ],
  },
  {
    label: 'Laporan & audit',
    paths: ['/admin/face-verifications', '/admin/reports', '/admin/audit-logs'],
  },
];

export function sectionForPath(path: string): string {
  const section = NAV_SECTIONS.find((item) =>
    item.paths.some((base) => path === base || path.startsWith(`${base}/`)),
  );
  return section?.label ?? 'Operasional';
}
