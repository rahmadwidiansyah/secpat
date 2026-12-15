import { describe, expect, it } from 'vitest';

import type { SiteBuilding } from './siteLayout';
import { compareBuildingRenderItems, type BuildingRenderItem } from './useSiteMapCanvas';

const building = (style: string, depth: number): BuildingRenderItem => ({
  kind: 'building',
  depth,
  building: { style } as SiteBuilding,
});

const label = (item: BuildingRenderItem) => (item.kind === 'building' ? item.building.style : item.kind);

describe('urutan render bangunan', () => {
  it('permukaan datar digambar sebelum bangunan bertingkat apa pun depth-nya', () => {
    const items: BuildingRenderItem[] = [
      building('office', -100),
      building('parking', 300),
      { kind: 'tower', depth: 50 },
      building('court', 200),
    ];

    const ordered = [...items].sort(compareBuildingRenderItems);

    expect(ordered.map(label)).toEqual(['court', 'parking', 'office', 'tower']);
  });

  it('bangunan bertingkat tetap diurutkan dari jauh ke dekat', () => {
    const items: BuildingRenderItem[] = [
      building('office', 10),
      building('office', -5),
      { kind: 'flag', depth: 3 },
    ];

    const ordered = [...items].sort(compareBuildingRenderItems);

    expect(ordered.map((item) => item.depth)).toEqual([-5, 3, 10]);
  });
});
