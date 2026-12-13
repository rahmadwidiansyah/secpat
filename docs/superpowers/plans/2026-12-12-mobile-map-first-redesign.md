# Mobile Map-First Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn the Flutter app into a map-first guard app: an offline isometric compound map built from bundled site layouts and local SQLite data, a new header plus `Peta Patroli` / `Daftar Tugas` tabs, a drawer with the old screens, a swipe dock for duty/patrol actions, and read-only incident detail — without server or dashboard changes.

**Architecture:** A pure-Dart map domain (site layout model, georeference, layout selection, placement engine, projection) feeds a `CustomPainter` that draws from a `MapSnapshot` assembled out of Drift. A `SiteMapController` holds camera and layer state so tab switches do not reset the map. The shell is rebuilt around `SiteMapController` + bloc state; duty/patrol writes still go through the existing blocs and outbox unchanged.

**Tech Stack:** Flutter 3 / Dart, Drift + SQLCipher, flutter_bloc, geolocator, `CustomPainter`, `shared_preferences`, `rootBundle` assets.

**Spec:** `docs/superpowers/specs/2026-12-12-mobile-map-first-redesign-design.md`

## Global Constraints

- No new Flutter or platform dependencies. Everything uses packages already in `apps/mobile/pubspec.yaml`.
- SQLite stays the offline source of truth. The map only reads; it never writes and never calls the network.
- `syncAll()`, `syncPush()`, `syncPull()`, the outbox, media uploads, QR signing, evidence rules, and the random-selfie policy are untouched.
- Server and dashboard are not modified. `apps/server` and `apps/dashboard` must stay untouched by this plan.
- User-facing copy is Indonesian, matching the existing app voice.
- Dark and light themes both work; the blue accent is never the only signal.
- Respect `MediaQuery.disableAnimationsOf(context)` (reduced motion) and system text scale.
- `pubspec.yaml` assets are scoped to `assets/map/`; do not declare the existing empty placeholder folders.
- **No commits.** The working tree holds unrelated in-flight changes on `main` and the owner has not asked to commit. Each task ends with a test/analyze verification step instead of a commit step.
- Verification commands: `cd apps/mobile && flutter test` and `cd apps/mobile && flutter analyze`.
- The existing test suite (currently 320 tests) must stay green; only `bottom_nav_bar_test.dart` and `main_shell_test.dart` may be replaced, and their replacement must cover the same concerns.

## Review Focus

- A checkpoint with no GPS, no anchor, and no matching building must never be drawn at a guessed position; it must be listed as unplaced and still be scannable from the tasks tab.
- GPS disabled, permission denied, or `deniedForever` must render the map without a guard beacon, without a modal loop, and without blocking any map control.
- A light-theme user or a 2.0 text-scale user must still read every pin label and reach every map control; markers must expose semantics and controls must be real buttons.
- An expired or not-yet-open schedule must not enable the start dock, and a double activation must not create two duty check-ins or two patrol sessions.
- Extreme rotate/zoom/3D toggling and a tiny screen must keep marker hit targets aligned with the drawn pins, and must never throw.

---

## Phase 1 — Map foundation and new shell

### Task 1: Blue accent and navy glass tokens

**Files:**
- Modify: `apps/mobile/lib/core/theme/app_theme.dart` (`GlassColors` fields, constructor, `copyWith`, `lerp`, `GlassColors.dark`, `GlassColors.light`)
- Create: `apps/mobile/test/core/theme/app_theme_accent_test.dart`

**Interfaces:**
- Produces: `GlassColors.accent`, `GlassColors.accentText`, `GlassColors.accentSoft`, `GlassColors.accentBorder` (all `Color`, all `required` in the constructor).
- Consumes: nothing from other tasks.

- [ ] **Step 1: Write the failing test**

```dart
// apps/mobile/test/core/theme/app_theme_accent_test.dart
void main() {
  test('dark memakai aksen biru desain', () {
    expect(GlassColors.dark.accent, const Color(0xFF2563EB));
    expect(GlassColors.dark.accentText, const Color(0xFF60A5FA));
  });

  test('light memakai aksen biru gelap desain', () {
    expect(GlassColors.light.accent, const Color(0xFF1D4ED8));
  });

  test('lerp ikut menginterpolasi aksen', () {
    final mid = GlassColors.dark.lerp(GlassColors.light, 0.5)!;
    expect(mid.accent, isNot(GlassColors.dark.accent));
    expect(mid.accent, isNot(GlassColors.light.accent));
  });

  test('tombol utama tetap kontras, bukan biru', () {
    final theme = buildAppTheme(Brightness.dark);
    expect(theme.colorScheme.primary, GlassColors.dark.textPrimary);
    expect(theme.extension<GlassColors>()!.accent, GlassColors.dark.accent);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/core/theme/app_theme_accent_test.dart`
Expected: FAIL — `accent` is not defined on `GlassColors`.

- [ ] **Step 3: Add the four fields and dark/light values**

Dark: `accent = Color(0xFF2563EB)`, `accentText = Color(0xFF60A5FA)`, `accentSoft = Color(0x292563EB)` (~`rgba(37,99,235,0.16)`), `accentBorder = Color(0x593B82F6)` (~`rgba(59,130,246,0.35)`).

Light: `accent = Color(0xFF1D4ED8)`, `accentText = Color(0xFF1D4ED8)`, `accentSoft = Color(0x1A1D4ED8)`, `accentBorder = Color(0x401D4ED8)`.

Nudge the dark surfaces to the design navy in the same edit: `canvas` `Color(0xFF090C12)`, `card` `Color(0xCC121722)`, `elevated` `Color(0xE619202E)`, `nav` `Color(0xE60D111A)`, `sheet` `Color(0xF50F131C)`, `input` `Color(0xBF1C2332)`. Light canvas `Color(0xFFF1F5F9)`.

Wire all four into `copyWith` and `lerp` using the existing `mix` helper.

- [ ] **Step 4: Run tests**

Run: `cd apps/mobile && flutter test test/core/theme/app_theme_accent_test.dart && flutter analyze`
Expected: PASS, no analyzer issues.

---

### Task 2: Site layout model and JSON parsing

**Files:**
- Create: `apps/mobile/lib/features/map/domain/site_layout.dart`
- Create: `apps/mobile/test/features/map/domain/site_layout_test.dart`

**Interfaces:**
- Produces: `class SiteLayout`, `class GeoTransform`, `class SiteBuilding`, `class SiteTower`, `class CheckpointAnchor`, `class BuildingNode`, `class PlanBounds`, `SiteLayout.fromJson(Map<String, dynamic> json)`, `SiteLayout.parse(String source)`.
- Produces: `GeoTransform.fromJson`, `GeoTransform.geoFromPlan(Offset plan) -> ({double latitude, double longitude})`, `GeoTransform.planFromGeo({required double latitude, required double longitude}) -> Offset`.
- Consumes: nothing.

Exact shapes:

```dart
class SiteLayout {
  final String id, title, subtitle;
  final GeoTransform? geo;          // null for the auto schematic
  final PlanBounds bounds;
  final List<SiteBuilding> buildings;
  final SiteTower? tower;
  final List<List<Offset>> plazas;
  final List<List<Offset>> roads;
  final Offset? flag;
  final List<CheckpointAnchor> checkpointAnchors;
  final bool isSchematic;
}

class SiteBuilding {
  final String id, name, sub, style;
  final double x, y, w, d, h;
  final List<String> aliases, zones;
  Rect get footprint;               // Rect.fromCenter(center: Offset(x, y), width: w, height: d)
}

class CheckpointAnchor { final String code, name; final double x, y; Offset get plan; }
class BuildingNode { final String id, name; final List<String> aliases; }
class PlanBounds { final double minX, minY, maxX, maxY; }
```

`SiteLayout.fromJson` must throw `FormatException` when `id`, `title`, or `bounds` is missing. Missing optional collections parse to `const []`. `checkpointAnchors` accepts the design's list form only (objects with `code`/`name`/`x`/`y`), not a map.

- [ ] **Step 1: Write the failing test**

```dart
void main() {
  const json = '''
  {"id":"t","title":"T","subtitle":"S",
   "geo":{"lat0":-7.0,"latPerX":0,"latPerY":-0.000004,"lng0":110.0,"lngPerX":0.000004,"lngPerY":0},
   "bounds":{"minX":-10,"minY":-10,"maxX":10,"maxY":10},
   "buildings":[{"id":"B","name":"Gedung B","sub":"x","x":1,"y":2,"w":4,"d":6,"h":8,
                 "style":"office","aliases":["b"],"zones":["Z1"]}],
   "tower":{"x":0,"y":0,"h":10,"name":"Tower"},
   "plazas":[[[0,0],[1,0],[1,1]]],
   "roads":[[[0,0],[2,2]]],
   "flag":{"x":1,"y":1},
   "checkpointAnchors":[{"code":"CP-1","name":"Pos","x":3,"y":4}]}''';

  test('mem-parse semua bagian layout', () {
    final layout = SiteLayout.parse(json);
    expect(layout.buildings.single.footprint, const Rect.fromLTRB(-1, -1, 3, 5));
    expect(layout.checkpointAnchors.single.plan, const Offset(3, 4));
    expect(layout.roads.single.length, 2);
    expect(layout.flag, const Offset(1, 1));
    expect(layout.isSchematic, isFalse);
  });

  test('menolak JSON tanpa id atau bounds', () {
    expect(() => SiteLayout.parse('{"title":"T"}'), throwsFormatException);
  });

  test('koleksi opsional menjadi daftar kosong', () {
    final layout = SiteLayout.parse(
      '{"id":"t","title":"T","bounds":{"minX":0,"minY":0,"maxX":1,"maxY":1}}');
    expect(layout.plazas, isEmpty);
    expect(layout.checkpointAnchors, isEmpty);
    expect(layout.geo, isNull);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/features/map/domain/site_layout_test.dart`
Expected: FAIL — `site_layout.dart` does not exist.

- [ ] **Step 3: Implement the model and parsing**

Add `factory SiteLayout.fromJson` / `parse` plus private `_list`, `_map`, `_num` helpers. `geoFromPlan` is `Offset`-in / record-out; `planFromGeo` solves the 2×2 linear system from the six coefficients (throw `StateError` when the determinant is ~0).

- [ ] **Step 4: Run tests**

Run: `cd apps/mobile && flutter test test/features/map/domain/site_layout_test.dart && flutter analyze`

---

### Task 3: Georeference round-trip against the design anchors

**Files:**
- Modify: `apps/mobile/lib/features/map/domain/site_layout.dart` (only if Task 2 left `GeoTransform` incomplete)
- Create: `apps/mobile/test/features/map/domain/geo_transform_test.dart`

**Interfaces:**
- Consumes: `GeoTransform.fromJson` from Task 2.
- Produces: the fit constants used by the assets in Task 5 (documented here so the asset author cannot invent them).

- [ ] **Step 1: Write the failing test**

```dart
const _geo = GeoTransform(
  lat0: -7.0388978, latPerX: 9.7144e-8, latPerY: -3.69379e-6,
  lng0: 110.487450, lngPerX: 3.81368e-6, lngPerY: -6.14977e-8,
);

double _metres(double lat1, double lng1, double lat2, double lng2) {
  const mPerLat = 111320.0;
  final dx = (lng2 - lng1) * mPerLat * 0.9907;
  final dy = (lat2 - lat1) * mPerLat;
  return math.sqrt(dx * dx + dy * dy);
}

test('semua anchor desain berada dalam 12 m dari posisi rencana', () {
  const anchors = <(double, double, double, double)>[
    (-15, 22, -7.03902, 110.48735),   // STUDIO
    (-118, 142, -7.03945, 110.48692), // GPO
    (14, -102, -7.03855, 110.48748),  // MUSEUM
    (112, -125, -7.03842, 110.48791), // BADMINTON
    (92, 20, -7.03901, 110.48782),    // TENIS
    (-88, 34, -7.03906, 110.48712),   // TOWER
    (-4, 250, -7.03985, 110.48742),   // CP-POS-UTAMA
    (-74, 246, -7.03978, 110.48718),  // CP-MUSHOLA
    (-118, 142, -7.03945, 110.48692), // CP-GPO-LOBBY
    (-182, 44, -7.03908, 110.48681),  // CP-KANTIN
    (-15, 55, -7.03902, 110.48735),   // CP-STD-LOBBY
    (14, -102, -7.03855, 110.48748),  // CP-MUSEUM
    (112, -125, -7.03842, 110.48791), // CP-GOR-INDOOR
    (92, 20, -7.03901, 110.48782),    // CP-TENIS
  ];
  for (final (x, y, lat, lng) in anchors) {
    final g = _geo.geoFromPlan(Offset(x, y));
    expect(_metres(g.latitude, g.longitude, lat, lng), lessThan(12.0),
        reason: 'anchor ($x,$y)');
  }
});

test('planFromGeo membalik geoFromPlan', () {
  for (final p in const [Offset(-182, 44), Offset(0, 0), Offset(112, -125)]) {
    final g = _geo.geoFromPlan(p);
    final back = _geo.planFromGeo(latitude: g.latitude, longitude: g.longitude);
    expect(back.dx, closeTo(p.dx, 0.01));
    expect(back.dy, closeTo(p.dy, 0.01));
  }
});

test('transformasi degenerat ditolak', () {
  expect(() => const GeoTransform(lat0: 1, latPerX: 0, latPerY: 0,
      lng0: 1, lngPerX: 0, lngPerY: 0).planFromGeo(latitude: 1, longitude: 1),
      throwsStateError);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/features/map/domain/geo_transform_test.dart`
Expected: FAIL — `planFromGeo` missing or constants wrong.

- [ ] **Step 3: Implement the inverse solve**

`solve` uses Cramer's rule on `[[latPerX, latPerY], [lngPerX, lngPerY]]`; determinant guard `1e-18`.

- [ ] **Step 4: Run tests**

Run: `cd apps/mobile && flutter test test/features/map/domain/geo_transform_test.dart && flutter analyze`

---

### Task 4: Layout selection and auto schematic

**Files:**
- Create: `apps/mobile/lib/features/map/domain/layout_selector.dart`
- Create: `apps/mobile/test/features/map/domain/layout_selector_test.dart`

**Interfaces:**
- Produces: `SiteLayout selectLayout({required List<SiteLayout> layouts, required List<BuildingNode> buildings, required Set<String> knownNames})`.
- Produces: `SiteLayout buildSchematicLayout(List<BuildingNode> buildings)`.
- Consumes: `SiteLayout`, `SiteBuilding`, `BuildingNode`, `PlanBounds` from Task 2.

Rules to implement exactly:

- Normalize a name: lowercase, replace `&` with `dan`, strip anything that is not `a-z0-9 `, collapse spaces.
- Normalize names exactly as above, then score a layout = number of distinct `knownNames` that **equal** one of its building `aliases`, its anchor `code`, or its anchor `name`. No substring or token matching.
- A bundled layout wins when `score >= 2` and strictly beats every other layout; ties go to the layout with the lower id (stable).
- Otherwise return `buildSchematicLayout(buildings)`.
- Schematic geometry: grid cells of 120 × 96 plan units, 4 columns, origin `(0,0)`, each building 96 × 72, title `Skematik otomatis`, `isSchematic: true`, `geo: null`, building `aliases` = `[normalized(name)]`, `style: 'office'`, `zones: const []`.

- [ ] **Step 1: Write the failing test**

```dart
void main() {
  final tvri = _layout('tvri-jateng', [
    _building('STUDIO', ['studio', 'lobby utama']),
    _building('GPO', ['gpo']),
  ], anchors: [_anchor('CP-POS-UTAMA', 'Pos Satpam & Gerbang')]);
  final demo = _layout('demo-utama', [
    _building('UTAMA', ['gedung utama', 'lantai 1']),
    _building('PARKIR', ['gedung parkir', 'parkir 1']),
  ], anchors: [_anchor('CP-U1-LOBBY', 'Lobby Utama')]);

  test('nama TVRI memilih layout TVRI', () {
    final picked = selectLayout(
      layouts: [demo, tvri],
      buildings: const [],
      knownNames: {'Studio Utama', 'Gedung GPO', 'CP-POS-UTAMA'},
    );
    expect(picked.id, 'tvri-jateng');
  });

  test('nama seeder memilih layout demo', () {
    final picked = selectLayout(
      layouts: [demo, tvri],
      buildings: const [],
      knownNames: {'Gedung Utama', 'Lantai 1', 'Parkir 1', 'CP-U1-LOBBY'},
    );
    expect(picked.id, 'demo-utama');
  });

  test('nama asing jatuh ke skematik otomatis', () {
    final picked = selectLayout(
      layouts: [demo, tvri],
      buildings: const [BuildingNode(id: 'b1', name: 'Gedung X', aliases: [])],
      knownNames: {'Gedung X'},
    );
    expect(picked.isSchematic, isTrue);
    expect(picked.buildings.single.name, 'Gedung X');
    expect(picked.geo, isNull);
  });

  test('satu kecocokan tidak cukup untuk memilih layout', () {
    final picked = selectLayout(
      layouts: [tvri], buildings: const [], knownNames: {'Gedung GPO'},
    );
    expect(picked.isSchematic, isTrue);
  });

  test('skematik menata gedung di grid tanpa tumpang tindih', () {
    final picked = buildSchematicLayout(const [
      BuildingNode(id: 'a', name: 'A', aliases: []),
      BuildingNode(id: 'b', name: 'B', aliases: []),
      BuildingNode(id: 'c', name: 'C', aliases: []),
      BuildingNode(id: 'd', name: 'D', aliases: []),
      BuildingNode(id: 'e', name: 'E', aliases: []),
    ]);
    final rects = picked.buildings.map((b) => b.footprint).toList();
    for (var i = 0; i < rects.length; i++) {
      for (var j = i + 1; j < rects.length; j++) {
        expect(rects[i].overlaps(rects[j]), isFalse);
      }
    }
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/features/map/domain/layout_selector_test.dart`
Expected: FAIL — file missing.

- [ ] **Step 3: Implement selection and schematic generation**

Keep `_normalize` in this file and export it as `String normalizeSiteName(String)`; Task 6 uses the same function.

- [ ] **Step 4: Run tests**

Run: `cd apps/mobile && flutter test test/features/map/domain/layout_selector_test.dart && flutter analyze`

---

### Task 5: Bundle the TVRI and demo site layouts

**Files:**
- Create: `apps/mobile/assets/map/tvri_jateng_site.json`
- Create: `apps/mobile/assets/map/demo_utama_site.json`
- Modify: `apps/mobile/pubspec.yaml` (add `assets:` under `flutter:`)
- Create: `apps/mobile/test/features/map/data/layout_assets_test.dart`

**Interfaces:**
- Produces: asset keys `assets/map/tvri_jateng_site.json` and `assets/map/demo_utama_site.json`.
- Consumes: `SiteLayout.parse` from Task 2.

- [ ] **Step 1: Write the failing test**

```dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('layout TVRI lengkap dan sesuai desain', () async {
    final raw = await rootBundle.loadString('assets/map/tvri_jateng_site.json');
    final layout = SiteLayout.parse(raw);
    expect(layout.id, 'tvri-jateng');
    expect(layout.buildings.length, 14);
    expect(layout.checkpointAnchors.length, 8);
    expect(layout.roads.length, 2);
    expect(layout.plazas.length, 1);
    expect(layout.flag, isNotNull);
    expect(layout.tower, isNotNull);
    expect(layout.geo, isNotNull);
    expect(layout.bounds.minX, lessThan(0));
    expect(layout.buildings.map((b) => b.id), containsAll(['STUDIO', 'GPO', 'MUSEUM']));
  });

  test('layout demo mencakup 8 kode checkpoint seeder', () async {
    final raw = await rootBundle.loadString('assets/map/demo_utama_site.json');
    final layout = SiteLayout.parse(raw);
    expect(layout.id, 'demo-utama');
    expect(layout.buildings.length, 2);
    expect(layout.checkpointAnchors.map((a) => a.code), {
      'CP-U1-LOBBY', 'CP-U1-PINTU', 'CP-U2-LIFT', 'CP-U2-ATAP',
      'CP-P1-GERBANG', 'CP-P1-RAMP', 'CP-P2-BASEMENT', 'CP-P2-POS',
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/features/map/data/layout_assets_test.dart`
Expected: FAIL — assets not bundled (`Unable to load asset`).

- [ ] **Step 3: Write the two JSON assets and register them**

`tvri_jateng_site.json` uses the geo block from Task 3 verbatim and these building entries (id, name, x, y, w, d, h, style):
`STUDIO/-15/22/124/104/48/studio`, `GPO/-118/142/52/98/32/office`, `MUSEUM/14/-102/92/44/24/office`, `BADMINTON/112/-125/64/72/30/hall`, `TENIS/92/20/52/94/3/court`, `GUDANG_1/88/-215/38/48/20/office`, `GUDANG_2/88/-275/36/42/18/office`, `KANTIN/-182/44/24/58/16/office`, `POS_SATPAM/-4/250/22/22/16/guard`, `PARKIR_GERBANG/-32/248/20/28/2/parking`, `MUSHOLA/-74/246/44/42/24/mushola`, `PARKIR_SELATAN/-132/246/46/38/2/parking`, `PARKIR_BARAT/-114/44/36/24/2/parking`, `PARKIR_BELAKANG_GPO/-182/142/24/88/2/parking`.

Tower: `x:-88, y:34, h:96, name:"Tower Pemancar TVRI"`.
Plazas: `[[-82,84],[45,84],[45,192],[-82,192]]`.
Roads: `[[18,305],[18,205],[-156,205],[-156,-24],[-112,-56],[168,-56]]` and `[[18,205],[65,205],[158,145],[172,20],[168,-135],[135,-295]]`.
Flag: `x:-35, y:138`.
Anchors: the 8 from the spec (CP-POS-UTAMA `-4,250`; CP-MUSHOLA `-74,246`; CP-GPO-LOBBY `-118,142`; CP-KANTIN `-182,44`; CP-STD-LOBBY `-15,55`; CP-MUSEUM `14,-102`; CP-GOR-INDOOR `112,-125`; CP-TENIS `92,20`).
Aliases per building must include the normalized design names plus the obvious Indonesian shorthand (`studio`, `gedung studio utama`, `studio utama`, `gpo`, `gedung gpo`, `museum`, `badminton`, `gor`, `tenis`, `kantin`, `pos satpam`, `gerbang`, `mushola`, `parkir`), lowercase. Do **not** add generic single tokens (`utama`, `gedung`, `lobby`) that would false-match the demo seeder's `Gedung Utama` / `Lobby Utama` into the Studio footprint.

`demo_utama_site.json`: `id: demo-utama`, `title: "Skematik Kompleks Demo"`, no `geo`, `bounds` `-160..160` × `-120..120`, two buildings — `UTAMA` at `(0,0)` `90×60` `h:18` aliases `["gedung utama","lantai 1","lantai 2"]`, `PARKIR` at `(0,-90)` `90×50` `h:6` aliases `["gedung parkir","parkir 1","parkir 2"]` — one road polyline around them, and the 8 anchors placed on a readable ring inside their building.

In `pubspec.yaml`:

```yaml
flutter:
  uses-material-design: true
  assets:
    - assets/map/
```

- [ ] **Step 4: Run tests**

Run: `cd apps/mobile && flutter test test/features/map/data/layout_assets_test.dart && flutter analyze`

---

### Task 6: Placement engine (exact → anchor → approximate → unplaced)

**Files:**
- Create: `apps/mobile/lib/features/map/domain/map_models.dart`
- Create: `apps/mobile/lib/features/map/domain/placement_engine.dart`
- Create: `apps/mobile/test/features/map/domain/placement_engine_test.dart`

**Interfaces:**
- Produces: `enum PlacementSource { gps, anchor, approximate }`, `enum MapMarkerType { checkpoint, incident, building }`, `class MapPlacement`, `class UnplacedItem`, `class PlacementResult`.
- Produces: `class CheckpointMapRow { String id, code, name; double? latitude, longitude; String? zoneName, buildingName; }`
- Produces: `class IncidentMapRow { String id, title, status; String? checkpointId; double? latitude, longitude; String? zoneName, buildingName; bool isUrgent; }`
- Produces: `PlacementResult placeMarkers({required List<CheckpointMapRow> checkpoints, required List<IncidentMapRow> incidents, required SiteLayout layout, required Set<String> doneCheckpointIds, String? nextCheckpointId})`
- Consumes: `SiteLayout`, `normalizeSiteName` from Tasks 2 and 4.

Exact rules:

1. Checkpoint with both lat/lng, `layout.geo != null`, and a projected point
   inside `layout.bounds` → `layout.geo.planFromGeo`; `source: gps`. A point
   outside the bounds is treated as no GPS (fall through).
2. Else code (normalized) or name (normalized) equals an anchor's `code`/`name`
   → anchor `plan`; `source: anchor`.
3. Else building name matches a building `name`/alias, or zone name matches a
   building `zones` entry → centre of that building plus a deterministic ring
   offset: `indexInBuilding * 0.9` radians on radius `min(w, d) * 0.28`;
   `source: approximate`.
4. Else unplaced with `reason: 'Tanpa lokasi'`.
5. Incidents: the same 1–4, then `checkpointId` mapped to whatever placement
   that checkpoint received, then the incident's own `buildingName`/`zoneName`
   (the adapter resolves `building_id`/`zone_id`), then unplaced.
6. `MapPlacement.isDone` / `isNext` come from `doneCheckpointIds` / `nextCheckpointId`; `isUrgent` from `IncidentMapRow`.
7. Order of `placed`: checkpoints by sequence/anchor order then incidents, so painting order is stable.

- [ ] **Step 1: Write the failing test**

```dart
void main() {
  final layout = _layout(withGeo: true); // STUDIO at (0,0) 100x100, alias 'studio', zones ['Lantai 1']

  test('GPS dipakai lebih dulu dan diberi label gps', () {
    final r = placeMarkers(
      checkpoints: [const CheckpointMapRow(id: 'c1', code: 'CP-X', name: 'X',
          latitude: -7.0388978, longitude: 110.487450)],
      incidents: const [], layout: layout, doneCheckpointIds: const {},
    );
    expect(r.placed.single.source, PlacementSource.gps);
    expect(r.placed.single.plan.dx, closeTo(0, 0.5));
  });

  test('anchor dipakai saat GPS kosong', () { /* code matches anchor 'CP-POS-UTAMA' -> plan == anchor */ });

  test('nama anchor juga dicocokkan', () { /* name 'Pos Satpam & Gerbang' -> anchor */ });

  test('gedung cocok menaruh pin di dalam footprint dengan offset berbeda', () {
    final r = placeMarkers(
      checkpoints: const [
        CheckpointMapRow(id: 'c1', code: 'A', name: 'A', buildingName: 'Gedung Studio Utama'),
        CheckpointMapRow(id: 'c2', code: 'B', name: 'B', buildingName: 'Gedung Studio Utama'),
      ],
      incidents: const [], layout: layout, doneCheckpointIds: const {},
    );
    expect(r.placed.every((p) => layout.buildings.single.footprint.contains(p.plan)), isTrue);
    expect(r.placed[0].plan, isNot(r.placed[1].plan));
    expect(r.placed.first.source, PlacementSource.approximate);
  });

  test('GPS di luar batas kompleks diabaikan', () {
    // row lat/lng whose projected plan falls outside layout.bounds -> not PlacementSource.gps
  });

  test('tanpa GPS, anchor, atau gedung: tidak digambar', () {
    final r = placeMarkers(
      checkpoints: const [CheckpointMapRow(id: 'c1', code: 'ZZ', name: 'ZZ')],
      incidents: const [], layout: layout, doneCheckpointIds: const {},
    );
    expect(r.placed, isEmpty);
    expect(r.unplaced.single.id, 'c1');
    expect(r.unplaced.single.reason, 'Tanpa lokasi');
  });

  test('insiden memakai lokasi checkpoint-nya', () { /* checkpointId -> same plan as checkpoint placement */ });

  test('insiden memakai zoneName sendiri saat tanpa GPS dan checkpoint', () {
    final r = placeMarkers(
      checkpoints: const [],
      incidents: const [IncidentMapRow(id: 'i1', title: 'T', status: 'submitted',
          zoneName: 'Lantai 1')],
      layout: layout, doneCheckpointIds: const {},
    );
    expect(r.placed.single.source, PlacementSource.approximate);
    expect(layout.buildings.single.footprint.contains(r.placed.single.plan), isTrue);
  });

  test('schematic layout tidak memakai GPS', () {
    // layout.geo == null + row has lat/lng -> falls through to anchor/building/unplaced
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/features/map/domain/placement_engine_test.dart`
Expected: FAIL — file missing.

- [ ] **Step 3: Implement the engine**

No I/O, no Flutter widgets; only `dart:math`, `dart:ui` (`Offset`, `Rect`) and the domain models.

- [ ] **Step 4: Run tests**

Run: `cd apps/mobile && flutter test test/features/map/domain/placement_engine_test.dart && flutter analyze`

---

### Task 7: Projection, camera, and hit testing

**Files:**
- Modify: `apps/mobile/lib/features/map/domain/map_models.dart` (add `MapCamera`, `MapHit`, `MapSnapshot`)
- Create: `apps/mobile/lib/features/map/domain/map_projection.dart`
- Create: `apps/mobile/test/features/map/domain/map_projection_test.dart`

**Interfaces:**
- Produces: `class MapCamera { double yaw, pitch, zoom, panX, panY; bool is3D; MapCamera copyWith(...); }`
- Produces: `const MapCamera mapCamera3D`, `const MapCamera mapCamera2D` (`yaw -0.32, pitch 0.74`; `yaw 0, pitch 1.54`).
- Produces: `Offset projectPoint({required Offset plan, double z = 0, required MapCamera camera, required Size size})`, `double depthOf({required Offset plan, required MapCamera camera})`, `MapCamera clampCamera(MapCamera camera)`.
- Produces: `class MapHit { MapMarkerType type; String id; Offset screen; double radius; String label; }`, `MapHit? hitTest(List<MapHit> hits, Offset point)` (priority incident → checkpoint → building, then nearest).
- Consumes: `MapMarkerType` from Task 6.

`clampCamera`: `zoom` in `[0.65, 1.85]`, `pitch` in `[0.35, 1.54]`, `yaw` wrapped to `[-pi, pi]`, pan clamped to half the canvas.

- [ ] **Step 1: Write the failing test**

```dart
void main() {
  const size = Size(400, 600);
  const cam = MapCamera(yaw: 0, pitch: 1.5707963267948966, zoom: 1, panX: 0, panY: 0, is3D: false);

  test('titik nol jatuh di tengah kanvas pada 2D datar', () {
    expect(projectPoint(plan: Offset.zero, camera: cam, size: size), const Offset(200, 300));
  });

  test('zoom memperbesar jarak dari pusat', () {
    final a = projectPoint(plan: const Offset(10, 0), camera: cam, size: size);
    final b = projectPoint(plan: const Offset(10, 0), camera: cam.copyWith(zoom: 2), size: size);
    expect((b.dx - 200) / (a.dx - 200), closeTo(2, 1e-9));
  });

  test('yaw memutar sumbu x', () {
    final p = projectPoint(plan: const Offset(10, 0),
        camera: cam.copyWith(yaw: math.pi / 2), size: size);
    expect(p.dx, closeTo(200, 1e-6));
    expect(p.dy, closeTo(310, 1e-6));
  });

  test('tinggi bangunan mengangkat layar', () {
    final ground = projectPoint(plan: Offset.zero, camera: cam, size: size);
    final top = projectPoint(plan: Offset.zero, z: 40, camera: cam, size: size);
    expect(top.dy, lessThan(ground.dy));
  });

  test('clamp membatasi zoom, pitch, dan yaw', () {
    final clamped = clampCamera(const MapCamera(
        yaw: 10, pitch: 3, zoom: 5, panX: 0, panY: 0, is3D: true));
    expect(clamped.zoom, 1.85);
    expect(clamped.pitch, 1.54);
    expect(clamped.yaw, lessThanOrEqualTo(math.pi));
  });

  test('hitTest memilih pin terdekat dan memprioritaskan insiden', () {
    final hits = [
      MapHit(type: MapMarkerType.checkpoint, id: 'c', screen: const Offset(100, 100), radius: 22, label: 'C'),
      MapHit(type: MapMarkerType.incident, id: 'i', screen: const Offset(104, 100), radius: 22, label: 'I'),
    ];
    expect(hitTest(hits, const Offset(101, 100))!.id, 'i');
    expect(hitTest(hits, const Offset(300, 300)), isNull);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/features/map/domain/map_projection_test.dart`
Expected: FAIL — file missing.

- [ ] **Step 3: Implement projection and hit testing**

Use the prototype formula from the spec. Hit radius minimum `22` logical px everywhere (44 dp target).

- [ ] **Step 4: Run tests**

Run: `cd apps/mobile && flutter test test/features/map/domain/map_projection_test.dart && flutter analyze`

---

### Task 8: Site map painter

**Files:**
- Create: `apps/mobile/lib/features/map/presentation/site_map_painter.dart`
- Create: `apps/mobile/test/features/map/presentation/site_map_painter_test.dart`

**Interfaces:**
- Produces: `class SiteMapPainter extends CustomPainter { SiteMapPainter({required MapSnapshot snapshot, required MapCamera camera, required MapPalette palette, bool showLabels = true}); final List<MapHit> hits; }`
- Produces: `class MapPalette` with `background`, `grid`, `plaza`, `road`, `roadLine`, `wall`, `roof`, `roofAccent`, `label`, `labelMuted`, `checkpointDone`, `checkpointNext`, `checkpointPending`, `incidentUrgent`, `incidentOpen`, `guard`, `ring`.
- Produces: `MapPalette.fromGlass(GlassColors glass, {required bool isDark})`.
- Consumes: `MapSnapshot`, `MapCamera`, `projectPoint`, `depthOf`, `MapHit` from Task 7; `GlassColors` from Task 1.

Paint order is the spec's nine layers. `hits` is cleared at the start of `paint`. `semanticsBuilder` returns one `CustomPainterSemantics` per placement with `label: placement.label`, `textDirection: TextDirection.ltr`, and a button action placeholder.

- [ ] **Step 1: Write the failing test**

```dart
void main() {
  test('painter mengumpulkan satu hit per marker yang tergambar', () {
    final painter = SiteMapPainter(
      snapshot: _snapshot(), camera: mapCamera3D, palette: _palette(),
    );
    final recorder = PictureRecorder();
    painter.paint(Canvas(recorder), const Size(400, 700));

    expect(painter.hits.where((h) => h.type != MapMarkerType.building).length,
        _snapshot().placements.length);
    for (final hit in painter.hits) {
      expect(hit.screen.dx, inInclusiveRange(-80, 480));
      expect(hit.screen.dy, inInclusiveRange(-80, 780));
      expect(hit.radius, greaterThanOrEqualTo(22));
    }
  });

  test('shouldRepaint hanya saat kamera, snapshot, atau palet berubah', () {
    final a = SiteMapPainter(snapshot: _snapshot(), camera: mapCamera3D, palette: _palette());
    final b = SiteMapPainter(snapshot: _snapshot(), camera: mapCamera3D, palette: _palette());
    expect(a.shouldRepaint(b), isFalse);
    final c = SiteMapPainter(snapshot: _snapshot(),
        camera: mapCamera3D.copyWith(zoom: 1.2), palette: _palette());
    expect(a.shouldRepaint(c), isTrue);
  });

  test('setiap marker punya label semantik', () {
    final painter = SiteMapPainter(snapshot: _snapshot(), camera: mapCamera3D, palette: _palette());
    painter.paint(Canvas(PictureRecorder()), const Size(400, 700));
    final semantics = painter.semanticsBuilder!(const Size(400, 700));
    expect(semantics.length, _snapshot().placements.length);
    expect(semantics.first.properties.label, contains('CP-'));
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/features/map/presentation/site_map_painter_test.dart`
Expected: FAIL — file missing.

- [ ] **Step 3: Implement the painter**

Draw the nine layers, collect `hits` for checkpoints/incidents/buildings, skip labels when `camera.zoom < 0.8` (avoid overlap), and use accent for the studio outline and the next-checkpoint ring. No `BackdropFilter`, no per-frame `saveLayer`.

- [ ] **Step 4: Run tests**

Run: `cd apps/mobile && flutter test test/features/map/presentation/site_map_painter_test.dart && flutter analyze`

---

### Task 9: Map data repository (SQLite → snapshot) and GPS stream

**Files:**
- Create: `apps/mobile/lib/features/map/data/layout_asset_loader.dart`
- Create: `apps/mobile/lib/features/map/data/site_map_repository.dart`
- Modify: `apps/mobile/lib/core/database/dao/users_dao.dart` (add `ZonesDao.getAllZones()`)
- Modify: `apps/mobile/lib/core/database/dao/patrol_sessions_dao.dart` (add `getPatrolSessionsForGuardSince`)
- Create: `apps/mobile/test/features/map/data/site_map_repository_test.dart`

**Interfaces:**
- Produces: `typedef LayoutJsonLoader = Future<List<String>> Function();`
- Produces: `typedef PositionStreamFactory = Stream<Position> Function();`
- Produces: `class SiteMapRepository { SiteMapRepository(AppDatabase db, {LayoutJsonLoader? jsonLoader, PositionStreamFactory? positions}); Future<SiteLayout> layout(); Future<MapSnapshot> load({required PatrolState? patrolState, String? guardUserId}); Stream<Position> guardPositions(); }`
- Produces: `Future<List<PatrolSession>> PatrolSessionsDao.getPatrolSessionsForGuardSince(String guardUserId, DateTime from)`
- Produces: `Future<List<Zone>> ZonesDao.getAllZones()`
- Consumes: `selectLayout`, `buildSchematicLayout` (Task 4), `placeMarkers` (Task 6), `SiteLayout` (Task 2), `MapSnapshot` (Task 7), `IncidentLocalDataSource.getOpenIncidents()` (existing), `CheckpointsDao.getActiveCheckpoints()` (existing), `BuildingsDao.getAllBuildings()` (existing).

`layout()` reads names from buildings, zones, checkpoint codes and names, passes them to `selectLayout`, caches the result, and re-evaluates only when the name set changes.

`load()` builds `CheckpointMapRow`s from checkpoints + zone/building maps, `IncidentMapRow`s from open incidents (status `submitted`, `acknowledged`, `in_progress`; `isUrgent` when priority id resolves to `urgent` via `getPriorities()`), passes `doneCheckpointIds` from `PatrolActive.completedEvents` and `nextCheckpointId` from `PatrolState.getNextRequiredCheckpoint()`, and returns a `MapSnapshot` with `totalCheckpoints` = required count.

`guardPositions()` mirrors the existing best-effort GPS policy: check `isLocationServiceEnabled`, request permission once, return `const Stream.empty()` on denial, otherwise `Geolocator.getPositionStream` with `LocationAccuracy.medium`, `distanceFilter: 5`. Production constructor passes no `positions` factory and the method falls back to geolocator; tests inject a controller stream.

- [ ] **Step 1: Write the failing test**

```dart
void main() {
  late AppDatabase db;
  late SiteMapRepository repo;

  setUp(() async {
    db = AppDatabase.forTesting();
    repo = SiteMapRepository(db, jsonLoader: () async => [_tvriJson, _demoJson]);
    await _seedDemoMaster(db); // 1 building, 1 zone, 2 checkpoints, 1 route
  });
  tearDown(() => db.close());

  test('layout seeder memilih demo-utama', () async {
    expect((await repo.layout()).id, 'demo-utama');
  });

  test('load menaruh checkpoint ber-anchor dan menandai sisanya', () async {
    final snap = await repo.load(patrolState: null, guardUserId: 'g1');
    expect(snap.placements.where((p) => p.type == MapMarkerType.checkpoint).length, 1);
    expect(snap.unplaced.length, 1);
  });

  test('round aktif memberi next + done dan rute', () async {
    final snap = await repo.load(patrolState: _activePatrol(), guardUserId: 'g1');
    expect(snap.nextPlacement?.isNext, isTrue);
    expect(snap.doneCount, 1);
  });

  test('insiden terbuka masuk snapshot, resolved tidak', () async { /* seed 2 incidents */ });

  test('guardPositions meneruskan stream injeksi', () async {
    final controller = StreamController<Position>();
    final injected = SiteMapRepository(db,
        jsonLoader: () async => [_demoJson], positions: () => controller.stream);
    final first = injected.guardPositions().first;
    controller.add(_position(1, 2));
    expect((await first).latitude, 1);
    await controller.close();
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/features/map/data/site_map_repository_test.dart`
Expected: FAIL — file missing.

- [ ] **Step 3: Implement the loader and repository**

`LayoutAssetLoader.defaultLoader()` loads the two fixed asset keys with `rootBundle.loadString`. Do not glob.

- [ ] **Step 4: Run tests**

Run: `cd apps/mobile && flutter test test/features/map/data/site_map_repository_test.dart && flutter analyze`

---

### Task 10: Map tab with gestures, controls, inspector, HUD, legend

**Files:**
- Create: `apps/mobile/lib/features/map/presentation/site_map_controller.dart`
- Create: `apps/mobile/lib/features/map/presentation/screens/map_tab.dart`
- Create: `apps/mobile/lib/features/map/presentation/widgets/site_map_view.dart`
- Create: `apps/mobile/lib/features/map/presentation/widgets/map_inspector_card.dart`
- Create: `apps/mobile/lib/features/map/presentation/widgets/map_hud.dart`
- Create: `apps/mobile/lib/features/map/presentation/widgets/map_legend.dart`
- Create: `apps/mobile/test/features/map/presentation/map_tab_test.dart`

**Interfaces:**
- Produces: `class SiteMapController extends ChangeNotifier { SiteMapController({required SiteMapRepository repository}); SiteMapController.forTesting(MapSnapshot snapshot); MapSnapshot? snapshot; MapCamera camera; Position? guardPosition; bool loading, showLegend, showLabels; String? error; Future<void> refresh(); void rotateBy(Offset delta); void zoomBy(double factor); void toggleProjection(); void resetCamera(); void selectMarker(MapPlacement?); Future<void> startPositionUpdates(); void stopPositionUpdates(); }`
- Produces: `class MapTab extends StatelessWidget { const MapTab({super.key, required this.controller, required this.onScan, required this.onOpenIncident, required this.onOpenCheckpointDetail, required this.onReportIncident}); }`
- Consumes: Task 8 painter, Task 9 repository, Task 10 controller.

Interaction contract: one-finger drag → `yaw += dx * 0.008`, `pitch = clamp(pitch + dy * 0.006)`; two-finger pinch → `zoom = startZoom * scale`; two-finger drag → pan; button taps for zoom/3D/reset/legend. `selectMarker` sets the inspector and never opens a modal from a gesture.

- [ ] **Step 1: Write the failing widget tests**

```dart
testWidgets('tiga kontrol utama bisa ditekan dan mengubah kamera', (tester) async {
  final controller = SiteMapController.forTesting(_snapshot());
  await tester.pumpWidget(_wrap(MapTab(controller: controller, onScan: (_) {},
      onOpenIncident: (_) {}, onOpenCheckpointDetail: (_) {}, onReportIncident: () {})));

  await tester.tap(find.byTooltip('Tampilan 2D'));
  expect(controller.camera.is3D, isFalse);

  final before = controller.camera.zoom;
  await tester.tap(find.byTooltip('Perbesar peta'));
  expect(controller.camera.zoom, greaterThan(before));
});

testWidgets('mengetuk pin membuka inspector, bukan modal', (tester) async {
  final controller = SiteMapController.forTesting(_snapshot());
  await tester.pumpWidget(_wrap(MapTab(controller: controller, /* callbacks */)));
  final hit = controller.debugHits.firstWhere((h) => h.type == MapMarkerType.checkpoint);
  await tester.tapAt(hit.screen);
  await tester.pump();

  expect(find.textContaining('CP-POS-UTAMA'), findsWidgets);
  expect(find.text('Scan checkpoint'), findsOneWidget);
});

testWidgets('legenda disembunyikan tanpa menyembunyikan HUD', (tester) async {
  // snapshot with active round (nextPlacement != null)
  // tap tooltip 'Sembunyikan legenda'
  // expect legend text 'Legenda' absent, HUD text 'Checkpoint berikutnya' present
});

testWidgets('pin tanpa lokasi muncul di chip belum ada di peta', (tester) async {
  // snapshot with 1 unplaced
  // expect find.textContaining('1 checkpoint belum ada di peta')
});

testWidgets('tanpa izin GPS tetap merender peta tanpa beacon', (tester) async {
  // controller.guardPosition == null -> no 'Posisi Anda' marker, no crash
});
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `cd apps/mobile && flutter test test/features/map/presentation/map_tab_test.dart`
Expected: FAIL — widgets missing.

- [ ] **Step 3: Implement controller, view, and panels**

`SiteMapView` is a `RepaintBoundary` + `GestureDetector` + `AnimatedBuilder(animation: controller)` + `CustomPaint(painter: SiteMapPainter(...), size: ...)`. Store the last painted hits on the controller as `debugHits`/`hits` so taps hit-test without re-painting. Tap target handling uses `hitTest(controller.hits, localPosition)`.

Inspector: checkpoint shows code, name, source label (`Lokasi GPS` / `Titik peta` / `Perkiraan lokasi`), order, status; button `Scan checkpoint` when a round is active and not done, else `Lihat detail`. Incident shows priority, status, title, zone, button `Buka detail insiden`. Building shows name, `sub`, zones, checkpoint count.

HUD shows `Checkpoint berikutnya`, `CP #n: name`, and a scan button; visible only when `snapshot.nextPlacement != null`.

Unplaced chip: `'$n checkpoint belum ada di peta'`, tapping opens a bottom sheet listing names and the text `Atur lokasi checkpoint di dashboard agar muncul di peta.`

- [ ] **Step 4: Run tests**

Run: `cd apps/mobile && flutter test test/features/map/presentation/map_tab_test.dart && flutter analyze`

---

### Task 11: New shell — identity header, two tabs, drawer, no bottom nav

**Files:**
- Modify: `apps/mobile/lib/features/shell/presentation/screens/main_shell.dart`
- Create: `apps/mobile/lib/features/shell/presentation/widgets/identity_header.dart`
- Create: `apps/mobile/lib/features/shell/presentation/widgets/shell_top_tabs.dart`
- Create: `apps/mobile/lib/features/shell/presentation/widgets/main_drawer.dart`
- Delete: `apps/mobile/lib/features/shell/presentation/widgets/bottom_nav_bar.dart`
- Delete: `apps/mobile/test/features/shell/presentation/widgets/bottom_nav_bar_test.dart`
- Modify: `apps/mobile/test/features/shell/presentation/screens/main_shell_test.dart`

**Interfaces:**
- Produces: `IdentityHeader({required String name, required String role, required String dutyLabel, required String checkpointLabel, required int urgentCount, required VoidCallback onOpenDrawer, required VoidCallback onSyncTap})`.
- Produces: `ShellTopTabs({required int selectedIndex, required ValueChanged<int> onSelected})` with labels `Peta Patroli` and `Daftar Tugas`.
- Produces: `MainDrawer({required VoidCallback onClose, required ValueChanged<int> onOpenLegacy})` where `0..3` map to `Tugas`, `Insiden`, `Inbox`, `Profil`.
- Consumes: `MapTab` (Task 10), `SiteMapController` (Task 10), `SiteMapRepository` (Task 9), `DutyBloc`, `PatrolBloc`, `IncidentBloc`, `AuthBloc`, `SyncBloc` (all app-scoped).

Shell structure: `Scaffold(drawer: MainDrawer, body: Column(IdentityHeader, ShellTopTabs, SyncBanner, Expanded(IndexedStack(MapTab, DutyHomeScreen))))`. Both tabs are built eagerly; `IndexedStack` keeps camera and scroll. Drawer entries push the legacy screens with `Navigator.push` (not tabs).

Header metrics: `urgentCount` from `IncidentBloc`; duty label from `DutyBloc` (`Bertugas · 01:12:44` from `checkInDeviceAt`, `Belum bertugas` otherwise); checkpoint label `done/total` from `PatrolActive` or `–`.

`SiteMapRepository` and `SiteMapController` are created in `_MainShellState.initState` and disposed; `refresh()` runs on `DutyBloc`/`PatrolBloc` state changes, not on every frame.

- [ ] **Step 1: Write the failing shell test**

```dart
testWidgets('dua tab atas mengganti konten tanpa membuang kamera peta', (tester) async {
  await tester.pumpWidget(_harness());
  expect(find.text('Peta Patroli'), findsOneWidget);
  expect(find.text('Daftar Tugas'), findsOneWidget);

  final controller = tester.state<_MainShellState>(find.byType(MainShell)).mapController;
  final yaw = controller.camera.yaw;

  await tester.tap(find.text('Daftar Tugas'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Peta Patroli'));
  await tester.pumpAndSettle();

  expect(controller.camera.yaw, yaw);
});

testWidgets('drawer memuat semua tujuan lama', (tester) async {
  await tester.pumpWidget(_harness());
  await tester.tap(find.byTooltip('Buka menu'));
  await tester.pumpAndSettle();
  expect(find.text('Semua Laporan Insiden'), findsOneWidget);
  expect(find.text('Profil & Verifikasi Wajah'), findsOneWidget);
});

testWidgets('bottom nav tidak ada lagi', (tester) async {
  await tester.pumpWidget(_harness());
  expect(find.byType(NavigationBar), findsNothing);
  expect(find.byType(SecPatBottomNavBar), findsNothing);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/features/shell/presentation/screens/main_shell_test.dart`
Expected: FAIL — new widgets missing, `SecPatBottomNavBar` still referenced.

- [ ] **Step 3: Rebuild the shell and delete the old nav**

Add `@visibleForTesting SiteMapController get mapController => _mapController;`.

Drawer copy: header with name/role; `Jadwal & Tugas` (selects tab 1); `Semua Laporan Insiden`; `Zona & Posko`; `Notifikasi`; `Rekap Kinerja`; `Target & Pencapaian`; `Profil & Verifikasi Wajah`; `Pengaturan & Bantuan`; `Panggil Posko (SOS)`.

Entries that no task has built yet (hub/notifikasi/rekap/target) push a `_ComingSoonScreen(title)` that renders `Halaman ini belum tersedia.` and a back button; phase 3 replaces them.

- [ ] **Step 4: Run tests**

Run: `cd apps/mobile && flutter test test/features/shell && flutter analyze`

---

### Task 11b: Shell bootstrap for duty and patrol state

**Files:**
- Modify: `apps/mobile/lib/features/shell/presentation/screens/main_shell.dart`
- Create: `apps/mobile/test/features/shell/presentation/shell_bootstrap_test.dart`

**Interfaces:**
- Produces: `_MainShellState` dispatches, once per signed-in user id: `LoadSchedules(userId)`, `ActiveDutySessionSubscriptionRequested(userId)`, `ActivePatrolSessionLoaded(userId)`, `ActivePatrolSessionSubscriptionRequested(userId)`.
- Produces: `@visibleForTesting String? get bootstrappedUserId`.
- Consumes: `AuthBloc` (`Authenticated.user.id`), `DutyBloc`, `PatrolBloc`, and the existing events.

Why this task exists: `LoadSchedules` is currently only dispatched by `DutyHomeScreen.didChangeDependencies`, and `ActivePatrolSessionLoaded` / `ActivePatrolSessionSubscriptionRequested` are dispatched nowhere in `lib`. With the map as the landing screen and no `DutyHomeScreen` mount in phase 2, the header, map HUD, route polyline, and tasks tab would all read `DutyInitial` / `PatrolInitial`.

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('shell memuat jadwal dan sesi aktif sekali per pengguna', (tester) async {
  await tester.pumpWidget(_harness(userId: 'guard-1'));
  await tester.pump();

  verify(() => dutyBloc.add(const LoadSchedules('guard-1'))).called(1);
  verify(() => dutyBloc.add(const ActiveDutySessionSubscriptionRequested('guard-1'))).called(1);
  verify(() => patrolBloc.add(const ActivePatrolSessionLoaded('guard-1'))).called(1);
  verify(() => patrolBloc.add(const ActivePatrolSessionSubscriptionRequested('guard-1'))).called(1);

  await tester.pump();
  verifyNever(() => dutyBloc.add(const LoadSchedules('guard-1')));
});
```

```dart
testWidgets('sesi patroli yang dipulihkan langsung tampil sebagai putaran aktif', (tester) async {
  whenListen(patrolBloc, Stream<PatrolState>.value(_activeState()),
      initialState: _activeState());
  await tester.pumpWidget(_harness(userId: 'guard-1'));
  await tester.pumpAndSettle();
  expect(find.textContaining('checkpoint selesai'), findsWidgets);
  expect(find.text('Geser selesaikan putaran'), findsNothing); // not all required yet
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/features/shell/presentation/shell_bootstrap_test.dart`
Expected: FAIL — `bootstrappedUserId` missing and no events dispatched.

- [ ] **Step 3: Implement bootstrap**

Store `String? _bootstrappedUserId`. In `didChangeDependencies`, read `AuthBloc`; when `Authenticated` and the id differs from `_bootstrappedUserId`, set it and dispatch the four events. Listen to `PatrolBloc`/`DutyBloc` transitions to re-dispatch `LoadSchedules` after `PatrolCompleted` or `DutyCompleted`, and to refresh the map snapshot through `SiteMapController.refresh()`. Never dispatch from `build`.

- [ ] **Step 4: Run tests**

Run: `cd apps/mobile && flutter test test/features/shell && flutter analyze`

---

## Phase 2 — Tasks tab and swipe dock

### Task 12: Schedule status derivation and off-duty task list

**Files:**
- Create: `apps/mobile/lib/features/tasks/domain/schedule_status.dart`
- Create: `apps/mobile/lib/features/tasks/presentation/screens/tasks_tab.dart`
- Create: `apps/mobile/test/features/tasks/domain/schedule_status_test.dart`
- Create: `apps/mobile/test/features/tasks/presentation/tasks_tab_test.dart`

**Interfaces:**
- Produces: `enum ScheduleStatus { ready, upcoming, expired, done }`
- Produces: `ScheduleStatus deriveScheduleStatus(DutyAssignment assignment, DateTime now)`
- Produces: `class TasksTab extends StatelessWidget { const TasksTab({super.key, required this.onScan, required this.onStartRound, required this.onCompleteRound, required this.onCheckOut}); }`
- Consumes: `DutyAssignment.canCheckInAt`, `checkInOpensAt`, `checkInClosesAt` (existing), `DutyBloc`, `PatrolBloc`.

Rules: `done` when `assignmentStatus == 'completed'`; `ready` when `isActive && canCheckInAt(now)`; `upcoming` when `now.isBefore(checkInOpensAt)`; `expired` when `now.isAfter(checkInClosesAt)`; otherwise `upcoming`.

- [ ] **Step 1: Write the failing tests**

```dart
test('siap di dalam jendela check-in', () {
  expect(deriveScheduleStatus(_assignment(starts: 8, ends: 16, early: 30, grace: 15), DateTime.utc(2026, 12, 12, 9)), ScheduleStatus.ready);
});
test('belum waktunya sebelum jendela buka', () { /* 07:00 -> upcoming */ });
test('terlewat setelah jendela tutup', () { /* 17:00 -> expired */ });
test('selesai saat assignmentStatus completed', () { /* -> done */ });

testWidgets('kartu Siap menampilkan tombol mulai dan kartu Terlewat tidak', (tester) async {
  // two schedules: one ready, one expired
  // expect find.text('Siap') once, find.text('Terlewat') once
  // expect start button enabled only for the ready card
});
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `cd apps/mobile && flutter test test/features/tasks`
Expected: FAIL — file missing.

- [ ] **Step 3: Implement status derivation and the task list**

`TasksTab` renders three honest states: off duty (schedule list), on duty without a round (summary + `Mulai Putaran`), round active (delegates to Task 14 panels; until then a `GlassCard` with `done/required` and a scan button). Empty schedule list copy: `Tidak ada jadwal patroli hari ini.`

- [ ] **Step 4: Run tests**

Run: `cd apps/mobile && flutter test test/features/tasks && flutter analyze`

---

### Task 13: Swipe action dock

**Files:**
- Create: `apps/mobile/lib/features/tasks/presentation/widgets/slide_action_dock.dart`
- Create: `apps/mobile/test/features/tasks/presentation/slide_action_dock_test.dart`

**Interfaces:**
- Produces: `class SlideActionDock extends StatefulWidget { const SlideActionDock({super.key, required this.label, required this.icon, required this.onConfirmed, required this.semanticsLabel, this.enabled = true}); }`

Behaviour: thumb drags horizontally within the track; releasing past 65% calls `onConfirmed` once and springs back; tapping the thumb calls `onConfirmed` once. `enabled: false` renders a disabled track. Reduced motion: `animateTo` with `Duration.zero`. Exposes a `Semantics(button: true, label: semanticsLabel)` on the thumb.

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('menggeser melewati 65% memicu aksi sekali', (tester) async {
  var calls = 0;
  await tester.pumpWidget(_wrap(SlideActionDock(
      label: 'Geser untuk mulai', icon: Icons.play_arrow,
      semanticsLabel: 'Mulai tugas', onConfirmed: () async => calls++)));

  final thumb = find.byKey(const ValueKey('slide-dock-thumb'));
  await tester.drag(thumb, const Offset(400, 0));
  await tester.pumpAndSettle();
  expect(calls, 1);
});

testWidgets('menggeser sedikit tidak memicu aksi', (tester) async {
  // drag 40 px -> calls == 0, thumb kembali ke kiri
});

testWidgets('tap pada thumb juga memicu aksi (aksesibilitas)', (tester) async {
  // tap thumb -> calls == 1, semantics label 'Mulai tugas'
});

testWidgets('disabled tidak memicu aksi', (tester) async {
  // enabled: false -> drag/tap -> calls == 0
});
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `cd apps/mobile && flutter test test/features/tasks/presentation/slide_action_dock_test.dart`
Expected: FAIL — file missing.

- [ ] **Step 3: Implement the dock**

Use `LayoutBuilder` for track width and a `GestureDetector(onHorizontalDragUpdate/onHorizontalDragEnd)`; no physics simulation package.

- [ ] **Step 4: Run tests**

Run: `cd apps/mobile && flutter test test/features/tasks/presentation/slide_action_dock_test.dart && flutter analyze`

---

### Task 14: Round panel, checkpoint timeline, dock wiring, remove the temporary duty host

**Files:**
- Create: `apps/mobile/lib/features/tasks/presentation/widgets/round_progress_panel.dart`
- Create: `apps/mobile/lib/features/tasks/presentation/widgets/checkpoint_timeline.dart`
- Modify: `apps/mobile/lib/features/tasks/presentation/screens/tasks_tab.dart`
- Modify: `apps/mobile/lib/features/shell/presentation/screens/main_shell.dart` (swap `DutyHomeScreen` for `TasksTab`, wire dock callbacks)
- Modify: `apps/mobile/test/features/tasks/presentation/tasks_tab_test.dart`
- Modify: `apps/mobile/test/features/shell/presentation/screens/main_shell_test.dart`

**Interfaces:**
- Produces: `RoundProgressPanel({required PatrolSession session, required int done, required int requiredCount})`
- Produces: `CheckpointTimeline({required List<RouteCheckpoint> checkpoints, required Set<String> doneCheckpointIds, required ValueChanged<RouteCheckpoint> onScan, required bool enabled})`
- Consumes: `SlideActionDock` (Task 13), `deriveScheduleStatus` (Task 12), `StartPatrolRequested`, `CompletePatrolRequested`, `CheckInRequested`, `CheckOutRequested` (existing events).

Dock states: off duty + ready schedule selected → `Geser untuk mulai tugas` (`CheckInRequested`, then the guard starts a round); on duty + no round → `Geser untuk mulai putaran` (`StartPatrolRequested` with duty/assignment/route context resolved exactly as `PatrolScreen._maybeResolveFromDuty` does); all required done → `Geser selesaikan putaran` (`CompletePatrolRequested`); upcoming/expired/done → dock disabled with reason text.

`RoundProgressPanel` shows `done/required` checkpoint progress and, when an assignment is selected, `X dari Y putaran selesai` from completed local sessions versus `expectedPatrolCount`. It never renders a per-round index: the local session row always stores `run_number = 1` and the server-assigned number is not pulled back, so any "Putaran ke-N" would be a lie.

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('dock mulai putaran memakai konteks assignment aktif', (tester) async {
  // DutyBloc state SchedulesLoaded(activeDutySession, [assignment])
  // verify StartPatrolRequested payload after dock confirmation
});

testWidgets('tidak ada dock aktif saat jadwal terlewat', (tester) async {
  // expired only -> dock disabled, text 'Jadwal sudah terlewat'
});

testWidgets('semua checkpoint wajib selesai menampilkan selesaikan putaran', (tester) async {
  // PatrolActive with all required done -> find.textContaining('selesaikan putaran')
});

testWidgets('timeline menandai checkpoint selesai dan wajib', (tester) async {
  // expect check icon on done, 'Wajib' chip present, scan button disabled when enabled=false
});
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `cd apps/mobile && flutter test test/features/tasks test/features/shell`
Expected: FAIL — panels missing.

- [ ] **Step 3: Implement panels and wiring**

`TasksTab` becomes the single pane described in the spec. Scanning pushes `QrScannerScreen(session: activeSession, routeCheckpoint: rc)` and returns to the tab; the panel rebuilds from `PatrolBloc`. Remove `DutyHomeScreen` from the shell body but keep the file (still used by deep links/drawer entry `Tugas`).

- [ ] **Step 4: Run tests**

Run: `cd apps/mobile && flutter test && flutter analyze`

---

## Phase 3 — Drawer pages and incident detail

### Task 15: Incident feed with filters

**Files:**
- Create: `apps/mobile/lib/features/incident/presentation/screens/incident_feed_screen.dart`
- Create: `apps/mobile/test/features/incident/presentation/incident_feed_screen_test.dart`
- Modify: `apps/mobile/lib/features/shell/presentation/widgets/main_drawer.dart`

**Interfaces:**
- Produces: `class IncidentFeedScreen extends StatefulWidget { const IncidentFeedScreen({super.key, this.loadIncidents}); }`
- Produces: `enum IncidentFilter { all, urgent, inProgress, resolved }`, `List<Incident> applyIncidentFilter(List<Incident> items, IncidentFilter filter)`
- Consumes: `IncidentRepository.getIncidentHistory` (existing), `Incident.isUrgent` is derived from priority id; add `Set<String> urgentPriorityIds` parameter to the screen for testability.

Status mapping: `urgent` = priority resolves to urgent; `inProgress` = status `acknowledged` or `in_progress`; `resolved` = `resolved` or `closed`.

- [ ] **Step 1: Write the failing test**

```dart
test('filter memisahkan darurat, proses, dan selesai', () {
  final items = [_incident('a', status: 'submitted', priorityId: 'u'),
                 _incident('b', status: 'acknowledged', priorityId: 'n'),
                 _incident('c', status: 'resolved', priorityId: 'n')];
  expect(applyIncidentFilter(items, IncidentFilter.urgent).map((e) => e.id), ['a']);
  expect(applyIncidentFilter(items, IncidentFilter.inProgress).map((e) => e.id), ['b']);
  expect(applyIncidentFilter(items, IncidentFilter.resolved).map((e) => e.id), ['c']);
});

testWidgets('offline menampilkan data lokal, bukan layar kosong', (tester) async {
  // loader throws -> expect cached card + text 'Menampilkan data di perangkat.'
});
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `cd apps/mobile && flutter test test/features/incident/presentation/incident_feed_screen_test.dart`
Expected: FAIL — file missing.

- [ ] **Step 3: Implement feed and filters**

Filter pills use the existing chip styling. Card: report number, zone/checkpoint, priority badge, title, reporter, relative time.

- [ ] **Step 4: Run tests**

Run: `cd apps/mobile && flutter test test/features/incident/presentation/incident_feed_screen_test.dart && flutter analyze`

---

### Task 16: Read-only incident detail with acknowledge

**Files:**
- Create: `apps/mobile/lib/features/incident/data/models/incident_detail.dart`
- Modify: `apps/mobile/lib/features/incident/data/datasources/incident_remote_datasource.dart`
- Modify: `apps/mobile/lib/features/incident/domain/repositories/incident_repository.dart`
- Modify: `apps/mobile/lib/features/incident/data/repositories/incident_repository_impl.dart`
- Create: `apps/mobile/lib/features/incident/presentation/widgets/incident_detail_sheet.dart`
- Create: `apps/mobile/test/features/incident/domain/incident_detail_mapping_test.dart`
- Create: `apps/mobile/test/features/incident/presentation/incident_detail_sheet_test.dart`

**Interfaces:**
- Produces: `class IncidentDetail { Incident incident; List<IncidentActionView> actions; int attachmentCount; }`
- Produces: `class IncidentActionView { String id; String type; String? note; String? actorName; DateTime? occurredAt; int mediaCount; }`
- Produces: `IncidentDetail.fromJson(Map<String, dynamic> json)`
- Produces: `Future<IncidentDetail> getIncidentDetail(String incidentId)` on `IncidentRemoteDataSource` (GET `/api/v1/incidents/$incidentId`).
- Produces: `Future<IncidentDetail> getIncidentDetail(String incidentId)` on `IncidentRepository` with local fallback: on failure return `IncidentDetail(incident: cached, actions: const [], attachmentCount: cachedCount)`.
- Consumes: `acknowledgeIncident` (existing).

- [ ] **Step 1: Write the failing mapping test**

```dart
test('memetakan actions, aktor, dan lampiran', () {
  final detail = IncidentDetail.fromJson({
    'id': 'i1', 'title': 'T', 'status': 'acknowledged', 'reporter_user_id': 'g1',
    'actions': [
      {'id': 'a1', 'action_type': 'note', 'note': 'Sudah dicek', 'occurred_at': '2026-12-12T03:00:00Z',
       'actor': {'name': 'Supervisor'}, 'media': [{'id': 'm1'}]},
    ],
    'attachments': [{'id': 'x'}, {'id': 'y'}],
  });
  expect(detail.actions.single.actorName, 'Supervisor');
  expect(detail.actions.single.mediaCount, 1);
  expect(detail.attachmentCount, 2);
});
```

- [ ] **Step 2: Write the failing widget test**

```dart
testWidgets('detail menampilkan kronologi read-only tanpa aksi satpam', (tester) async {
  // pump IncidentDetailSheet(detail: _detail(), onAcknowledge: () {})
  expect(find.text('Kronologi'), findsOneWidget);
  expect(find.text('Sudah dicek'), findsOneWidget);
  expect(find.text('Tambah catatan'), findsNothing);
  expect(find.text('Tandai selesai'), findsNothing);
});

testWidgets('tombol acknowledge hanya untuk insiden darurat yang belum diakui', (tester) async {
  // urgent + status submitted -> find 'Akui insiden'
  // urgent + status acknowledged -> findsNothing
});
```

- [ ] **Step 3: Run tests to verify they fail**

Run: `cd apps/mobile && flutter test test/features/incident/domain/incident_detail_mapping_test.dart test/features/incident/presentation/incident_detail_sheet_test.dart`
Expected: FAIL — types missing.

- [ ] **Step 4: Implement detail fetch, mapping, and sheet**

The sheet is a `DraggableScrollableSheet`-free `showModalBottomSheet` body with max height 88%, internal scroll, photos as count + thumbnails when media payload is present, and the read-only copy `Tindak lanjut ditangani supervisor.` where the design had a note input.

- [ ] **Step 5: Run tests**

Run: `cd apps/mobile && flutter test test/features/incident && flutter analyze`

---

### Task 17: Site hub, notifications, recap, and targets pages

**Files:**
- Create: `apps/mobile/lib/features/site/presentation/screens/site_hub_screen.dart`
- Create: `apps/mobile/lib/features/notifications/domain/app_notification.dart`
- Create: `apps/mobile/lib/features/notifications/presentation/screens/notifications_screen.dart`
- Create: `apps/mobile/lib/features/recap/domain/performance_recap.dart`
- Create: `apps/mobile/lib/features/recap/presentation/screens/recap_screen.dart`
- Create: `apps/mobile/lib/features/recap/presentation/screens/targets_screen.dart`
- Modify: `apps/mobile/lib/features/shell/presentation/widgets/main_drawer.dart`
- Create: `apps/mobile/test/features/notifications/domain/app_notification_test.dart`
- Create: `apps/mobile/test/features/recap/domain/performance_recap_test.dart`
- Create: `apps/mobile/test/features/site/presentation/site_hub_screen_test.dart`

**Interfaces:**
- Produces: `class SiteHubScreen extends StatelessWidget { const SiteHubScreen({super.key, required this.layout, required this.buildings, required this.zones, required this.checkpointCounts}); }`
- Produces: `List<AppNotification> deriveNotifications({required List<Incident> urgentIncidents, required List<DutyAssignment> schedules, required Set<String> readIds, required DateTime now})`
- Produces: `class AppNotification { String id; String title; String body; DateTime at; bool isRead; }`
- Produces: `class PerformanceRecap { int roundsCompleted; int checkpointsScanned; List<int> dailyCounts; }`
- Produces: `PerformanceRecap buildRecap({required List<PatrolSession> sessions, required Map<String, int> eventsPerSession, required DateTime now})`
- Produces: `ReadStateStore` backed by `shared_preferences` (`Set<String> readIds()`, `Future<void> markRead(String id)`).
- Consumes: `PatrolSessionsDao.getPatrolSessionsForGuardSince` (Task 9), `PatrolEventsDao.getPatrolEventsBySession` (existing).

- [ ] **Step 1: Write the failing domain tests**

```dart
test('notifikasi diturunkan dari insiden darurat dan jadwal siap', () {
  final items = deriveNotifications(
    urgentIncidents: [_incident('i1', status: 'submitted', priorityId: 'u')],
    schedules: [_assignmentReady()],
    readIds: const {},
    now: DateTime.utc(2026, 12, 12, 9),
  );
  expect(items.map((e) => e.id), containsAll(['incident:i1', 'schedule:assignment-1']));
  expect(items.every((e) => !e.isRead), isTrue);
});

test('rekap hanya menghitung 7 hari terakhir dan sesi selesai', () {
  final recap = buildRecap(
    sessions: [_session('s1', completedAt: DateTime.utc(2026, 12, 11)), _session('s2', completedAt: DateTime.utc(2026, 12, 1))],
    eventsPerSession: const {'s1': 8, 's2': 5},
    now: DateTime.utc(2026, 12, 12),
  );
  expect(recap.roundsCompleted, 1);
  expect(recap.checkpointsScanned, 8);
  expect(recap.dailyCounts.length, 7);
});
```

- [ ] **Step 2: Write the failing hub widget test**

```dart
testWidgets('hub menampilkan judul lokasi dan zona per gedung', (tester) async {
  // layout title 'TVRI Stasiun Jawa Tengah', 1 building with 2 zones
  expect(find.text('TVRI Stasiun Jawa Tengah'), findsOneWidget);
  expect(find.text('Lantai 1'), findsOneWidget);
  expect(find.text('Adat istiadat'), findsNothing);
});
```

- [ ] **Step 3: Run tests to verify they fail**

Run: `cd apps/mobile && flutter test test/features/notifications test/features/recap test/features/site`
Expected: FAIL — files missing.

- [ ] **Step 4: Implement the four pages and wire the drawer**

Recap copy must state the source: `Berdasarkan data di perangkat. Riwayat yang belum tersinkron mungkin belum lengkap.` Bar chart is a `CustomPaint` or simple `Column` of scaled containers; no chart package.

`Target & Pencapaian` shows today's `expectedPatrolCount` vs completed rounds and active-round checkpoint completion; when there is no assignment, copy `Belum ada target hari ini.` Not shown: discipline points.

- [ ] **Step 5: Run tests**

Run: `cd apps/mobile && flutter test test/features/notifications test/features/recap test/features/site && flutter analyze`

---

### Task 18: Profile, settings, and SOS in the drawer

**Files:**
- Modify: `apps/mobile/lib/features/shell/presentation/widgets/main_drawer.dart`
- Create: `apps/mobile/lib/features/settings/presentation/screens/settings_screen.dart`
- Create: `apps/mobile/test/features/settings/presentation/settings_screen_test.dart`

**Interfaces:**
- Produces: `class SettingsScreen extends StatelessWidget` reading `ThemeModeScope` (existing) and `PackageInfo`-free version string from `const String appVersion = '0.1.0'` declared in the file (no new dependency).
- Consumes: `ThemeModeScope` (`maybeOf`), `EmergencyCallHelper` (existing), `LogoutRequested` (existing).

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('pengaturan mengganti tema dan menjelaskan mode offline', (tester) async {
  await tester.pumpWidget(_harness());
  expect(find.text('Mode gelap'), findsOneWidget);
  expect(find.textContaining('tetap tersimpan di perangkat'), findsOneWidget);
  expect(find.text('Keluar'), findsOneWidget);
});

testWidgets('SOS memakai dialog konfirmasi, bukan panggilan langsung', (tester) async {
  // tap 'Panggil Posko (SOS)' -> expect confirmation dialog with 'Batal'
});
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `cd apps/mobile && flutter test test/features/settings`
Expected: FAIL — file missing.

- [ ] **Step 3: Implement settings and finish the drawer**

Drawer keeps the phase-1 entries; `Profil & Verifikasi Wajah` pushes `ProfileScreen`, `Pengaturan & Bantuan` pushes `SettingsScreen`, `Panggil Posko (SOS)` uses the existing emergency helper with confirmation.

- [ ] **Step 4: Run tests**

Run: `cd apps/mobile && flutter test test/features/settings && flutter analyze`

---

## Phase 4 — Incident location data and final verification

### Task 19: Incident zone/building, GPS, and five photos

**Files:**
- Modify: `apps/mobile/lib/core/database/app_database.dart` (`Incidents` add `buildingId`, `zoneId`; `schemaVersion` 4 → 5; migration)
- Modify: `apps/mobile/lib/features/incident/domain/entities/incident.dart` (`buildingId`, `zoneId` + `copyWith`)
- Modify: `apps/mobile/lib/features/incident/domain/repositories/incident_repository.dart` (`CreateIncidentParams.buildingId`, `.zoneId`)
- Modify: `apps/mobile/lib/features/incident/data/repositories/incident_repository_impl.dart` (persist, outbox payload `building_id`/`zone_id`, remote mapping)
- Modify: `apps/mobile/lib/features/incident/data/datasources/incident_local_datasource.dart` (read/write new columns)
- Modify: `apps/mobile/lib/features/incident/presentation/screens/incident_report_screen.dart` (zone/building selector, `maxPhotos: 5`, GPS fill when the first photo captures a fix)
- Create: `apps/mobile/test/features/incident/data/incident_zone_mapping_test.dart`
- Create: `apps/mobile/test/core/database/incident_schema_v5_test.dart`

**Interfaces:**
- Produces: `Incident.buildingId`, `Incident.zoneId`, `CreateIncidentParams.buildingId`, `CreateIncidentParams.zoneId`.
- Produces: migration `if (from < 5) { await m.addColumn(incidents, incidents.buildingId); await m.addColumn(incidents, incidents.zoneId); }`.
- Consumes: `ZonesDao.getAllZones`, `BuildingsDao.getAllBuildings` (existing/Task 9).

Payload keys sent to the server: `building_id`, `zone_id` (already accepted by `POST /api/v1/incidents`).

- [ ] **Step 1: Write the failing tests**

```dart
test('payload outbox menyertakan building_id dan zone_id', () async {
  final incident = await repo.createIncident(CreateIncidentParams(
    title: 'T', description: 'D', priorityId: 'p1', buildingId: 'b1', zoneId: 'z1',
    occurredAtDevice: DateTime.utc(2026, 12, 12),
  ));
  final outbox = await db.outboxDao.getPendingOutbox(limit: 5);
  expect(outbox.single.payloadJson, contains('"building_id":"b1"'));
  expect(outbox.single.payloadJson, contains('"zone_id":"z1"'));
});

test('migrasi v4 ke v5 menambah kolom tanpa kehilangan baris', () async {
  // open a v4 schema file fixture, migrate, assert existing incident survives and columns exist
});
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `cd apps/mobile && flutter test test/features/incident/data/incident_zone_mapping_test.dart test/core/database/incident_schema_v5_test.dart`
Expected: FAIL — fields/columns missing.

- [ ] **Step 3: Implement schema, entity, payload, and form**

Form: a `DropdownButtonFormField<String>` for building, then zone filtered by building (`Batal` clears both); GPS captured best-effort exactly like `QrScannerScreen._captureLocation`, stored on the incident when available; photo section `maxPhotos: 5`.

- [ ] **Step 4: Run tests**

Run: `cd apps/mobile && flutter test && flutter analyze`

---

### Task 20: End-to-end verification

- [ ] Run `cd apps/mobile && flutter test` → all tests pass.
- [ ] Run `cd apps/mobile && flutter analyze` → no issues.
- [ ] Build: `cd apps/mobile && flutter build apk --debug --dart-define=SECPAT_API_BASE_URL=https://secpat.widify.cyou` → succeeds.
- [ ] If `adb devices` lists the device, install with `adb install -r build/app/outputs/flutter-apk/app-debug.apk`.
- [ ] Manual smoke on the device: log in as `guard01`; confirm the map renders with the demo schematic and pins; drag to rotate, pinch to zoom, toggle 2D/3D, reset; tap a checkpoint pin and use `Scan checkpoint`; deny location permission once and confirm the map still works; open the drawer and visit every entry; open `Daftar Tugas`, select a ready schedule, activate the dock, start a round, scan a checkpoint, finish the round; submit an incident with a building/zone and 5 photos; reopen `Semua Laporan Insiden` and confirm the detail sheet is read-only with a chronology.
- [ ] Capture `adb logcat -d | grep -i secpat` output for the smoke run and record it, plus any deviations, in `.superpowers/sdd/2026-12-12-mobile-map-first-redesign/progress.md`.

## Self-Review

- **Spec coverage:** accent tokens → Task 1; site layout model → Task 2; georeference → Task 3; layout selection/auto schematic → Task 4; bundled TVRI + demo layouts → Task 5; placement rules → Task 6; projection/camera/hit test → Task 7; painter/layers/semantics → Task 8; data adapter + collection queries + GPS stream → Task 9; map tab, controls, inspector, HUD, legend, unplaced chip → Task 10; shell header/tabs/drawer/no bottom nav → Task 11; shell duty/patrol bootstrap and mid-round restore → Task 11b; schedule status + tasks list → Task 12; swipe dock → Task 13; round panel/timeline/wiring → Task 14; incident feed + filters → Task 15; read-only detail + acknowledge → Task 16; hub/notifications/recap/targets → Task 17; profile/settings/SOS → Task 18; incident zone/building/GPS/5 photos + schema v5 → Task 19; accessibility/performance/offline checks → embedded in Tasks 8/10 and Task 20; deferred backend features are absent by design.
- **Step scan:** every task names exact files, exact signatures, and test assertions; no task says "handle edge cases" or "write tests for the above".
- **Type consistency:** `SiteLayout`, `SiteBuilding`, `CheckpointAnchor`, `BuildingNode`, `GeoTransform`, `PlacementSource`, `MapMarkerType`, `MapPlacement`, `UnplacedItem`, `PlacementResult`, `CheckpointMapRow`, `IncidentMapRow`, `MapCamera`, `MapHit`, `MapSnapshot`, `SiteMapRepository`, `SiteMapController`, `MapTab`, `IdentityHeader`, `ShellTopTabs`, `MainDrawer`, `TasksTab`, `SlideActionDock`, `RoundProgressPanel`, `CheckpointTimeline`, `ScheduleStatus`, `IncidentFilter`, `IncidentDetail`, `AppNotification`, `PerformanceRecap` each appear with one definition and are reused unchanged.
- **Review Focus mapping:** unplaced pins (Task 6 + Task 10 chip test), GPS denial (Task 9 test + Task 10 test + Task 20 smoke), light/large-text/semantics (Task 8 semantics test, Task 10 tooltip tests, Task 20), expired schedule and double activation (Task 12 + Task 13 + Task 14 tests), extreme camera/tiny screen (Task 7 clamp test + Task 8 bounds test).
- **Proportion:** the plan names interfaces and asserts behaviour; implementation bodies are left to the executor except the projection formula and the georeference constants, which the tests cannot infer.
