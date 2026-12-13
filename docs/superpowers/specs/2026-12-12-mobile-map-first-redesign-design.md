# Mobile Map-First Redesign — Design

Date: 2026-12-12
Status: Proposed
Scope: `apps/mobile` (Flutter). Server and dashboard are not changed in this phase.

## Intent

The Flutter app today is a list-first duty/patrol tool. The new mobile design
(`secpat.html`) is map-first: the guard opens the app, sees the compound map
with checkpoints and active incidents, and moves to a "Daftar Tugas" tab for
schedule, patrol checklist, and the swipe action. The design's map is a
simplified sketch; the richer map lives in the desktop prototype
(`secpat-dekstop-2.html`) and is the one we want on mobile.

This design brings the desktop compound map into the Flutter app, restyles the
shell around it, and converts the remaining design screens into a phased plan.
Features that the current server cannot support honestly are explicitly
deferred instead of mocked.

## Goals

- A real, interactive isometric compound map in Flutter, offline-first.
- Checkpoints and incidents placed from data, not hardcoded fake pins.
- A map-first shell that keeps the existing duty/patrol/incident behaviour.
- The design's visual language (blue accent, navy glass) without new packages.
- Each phase shippable and testable on its own; existing tests keep passing.

## Non-goals

- Server-side map geometry, building footprints, or a map editor.
- Guard-authored incident follow-up notes or guard "resolve incident"
  (supervisor-only today).
- Discipline-points data (no model exists), push notifications, and FCM UI.
- Patrol replay, route editing, or the dashboard's overview analytics.
- Changes to patrol evidence rules, selfie policy, sync, or QR signing.

## Anti-goals

- Drawing fabricated pins for checkpoints/incidents with no known location.
- Pretending a local placeholder is server data (e.g. a fake "0 poin" or a
  fake "16 putaran minggu ini").
- A map so heavy that the app drops below the current list performance or
  breaks offline use.
- Replacing the duty/patrol state machines with UI-only state.

## Constraints

- No new Flutter or platform packages. `CustomPainter`, `geolocator`,
  `drift`, `flutter_bloc`, and `shared_preferences` are already present.
- The app currently declares no bundled assets (`pubspec.yaml` has only
  `uses-material-design: true`), so this phase adds an `assets:` entry scoped
  to `assets/map/` and does not touch the existing empty placeholder folders.
- SQLite remains the offline source of truth. The map reads from SQLite and
  only asks GPS for the live beacon.
- `syncAll()` and the outbox/media pipeline are untouched.
- Indonesian user-facing copy, consistent with the existing app.
- Dark and light themes both work; reduced-motion and text scaling respected.
- The dashboard test contract strings and server API remain unchanged.

## What Exists Today

- Shell: `MainShell` with `GlassTopBar`, `SyncBanner`, a 4-item bottom nav
  (`Tugas`, `Insiden`, `Inbox`, `Profil`) and an `IndexedStack`.
- Duty: `DutyHomeScreen` (idle/active/completed) plus `ScheduleListScreen`
  (check-in button). Active duty has a "Mulai Patroli" button that pushes
  `PatrolScreen`.
- Patrol: `PatrolScreen` lists route checkpoints and pushes
  `QrScannerScreen`, which handles QR validation, checklist, photos, the
  random selfie, and evidence reasons. Completion is a button at the bottom.
- Incidents: `IncidentReportScreen` (form + history) and
  `UrgentInboxScreen` (acknowledge). Local Drift tables and outbox exist.
- Profile: theme switch, face verification, emergency call, logout.
- Local data available for a map: `checkpoints` (lat/lng, zone),
  `zones`, `buildings`, `patrol_sessions`, `patrol_events`, `incidents`
  (lat/lng nullable), assigned route/checkpoint snapshots.
- There is no map, no site geometry, and no design-token accent colour.

## Approaches Considered

### Map geometry

1. **Bundled georeferenced site plan in the app (chosen).** Port the desktop
   compound geometry into a JSON asset, bundle it in the APK, and project
   real GPS coordinates onto it with an affine transform derived from the
   design's own GPS anchors. Checkpoint and incident pins come from SQLite.
   Works offline, needs no server work, and can be swapped per site later.
2. **Server-driven geometry.** Add building footprints and checkpoint map
   coordinates to the server, expose them in bootstrap, and edit them in the
   dashboard. Most correct for many sites, but it is a full-stack project and
   delays the map the user asked to see first.
3. **GPS-only schematic.** Plot pins on a plain grid without building
   geometry. Honest anywhere, but it is not the design's map and loses the
   compound context that makes the screen useful.

The first option is chosen. The design carries 22 usable anchors (14 buildings,
the tower, and 8 checkpoints). Fitting one affine transform to all of them gives
a mean residual of ~5 m and a worst case of ~10 m. That is schematic accuracy,
not survey accuracy, which is exactly the right claim for a compound overview:
pins land in the right building, not on the right tile. The UI must therefore
label GPS-derived pins as approximate, never as surveyed positions.

### Shell transition

1. **Big-bang replacement.** Delete the bottom nav and rebuild all tabs in one
   change. Fastest to the final look, highest regression risk.
2. **Phased replacement (chosen).** Phase 1 ships the map tab and new header
   while the existing Tugas/Insiden screens remain reachable. Phase 2 merges
   the task flows into the new tab and removes the old bottom nav. Phase 3
   adds the drawer subpages.

## Design

### 1. Visual foundation

Add a blue accent to the existing glass system instead of re-theming from
scratch:

- `GlassColors` gains `accent`, `accentText`, `accentSoft`, `accentBorder`.
  Dark: `#2563EB`, `#60A5FA`, `rgba(37,99,235,0.16)`,
  `rgba(59,130,246,0.35)`. Light: `#1D4ED8`, `#1D4ED8`,
  `rgba(29,78,216,0.10)`, `rgba(29,78,216,0.25)`.
- Nudge the dark glass surfaces toward the design's navy values
  (`canvas #090C12`, card `rgba(18,23,34,0.80)`, nav `rgba(13,17,26,0.90)`,
  input `rgba(28,35,50,0.75)`); keep the existing success/danger/warning
  semantics.
- Light palette follows the design's `#F1F5F9` canvas and white glass.
- Primary buttons stay high-contrast (near-white on dark, near-black on
  light); blue is for links, selected tabs, map accents, and info badges.
- Use the platform font (no new font files). Type scale stays as configured.
- `SyncPill` moves into the header metrics row; the sync banner stays below
  the header.

### 2. Shell and navigation

`MainShell` becomes:

```
Scaffold(
  drawer: MainDrawer,
  body: Column(
    IdentityHeader,   // avatar, name, duty state/timer, metric chips
    TopTabBar,        // "Peta Patroli" | "Daftar Tugas"
    SyncBanner,
    Expanded(IndexedStack(MapTab, TasksTab)),
  ),
)
```

- Tapping the avatar opens the drawer.
- The shell owns duty/patrol bootstrap, because the map is the landing screen
  and `DutyHomeScreen` no longer mounts first. On `Authenticated` it dispatches
  `LoadSchedules(userId)`, `ActiveDutySessionSubscriptionRequested(userId)`,
  `ActivePatrolSessionLoaded(userId)`, and
  `ActivePatrolSessionSubscriptionRequested(userId)`, and re-dispatches
  `LoadSchedules` when master sync or a duty transition changes the schedule
  set. A guard who kills the app mid-round must see that round restored from
  SQLite; `startPatrolSession` already returns the existing active session, so
  the shell must also reflect it before offering "Mulai Putaran".
- Header metrics: open/urgent incident count, sync state (tap = sync now),
  checkpoint progress (`done/total` for the active round, `–` when no round).
- Top tabs use the existing animated indicator approach; switching tabs keeps
  map camera and task scroll position.
- The bottom nav is removed in phase 1 with the new shell, not later: running
  two navigation models at once produces a confusing six-destination screen.
  `DutyHomeScreen`, `IncidentReportScreen`, `UrgentInboxScreen`, and
  `ProfileScreen` stay reachable from the drawer, and the Tasks tab hosts the
  existing duty screen until phase 2 replaces it with `TasksTab`.
- `Drawer` contents (phase 2/3): profile header; duty switch; "Jadwal &
  Tugas" (switch tab); "Semua Laporan Insiden"; "Zona & Posko"; "Notifikasi";
  "Rekap Kinerja"; "Target & Pencapaian"; "Profil & Verifikasi Wajah";
  "Pengaturan & Bantuan". "Poin Kedisiplinan" is hidden until data exists.
- Duty switch behaviour is honest: on duty it confirms check-out; off duty it
  moves to the tasks tab and asks the guard to pick a ready schedule. It never
  creates a duty session without an assignment.

### 3. Map engine

#### Coordinate model

- Plan coordinates are the design's local unit space (roughly 0.45 m per
  unit). The asset carries `bounds`.
- `MapCamera {yaw, pitch, zoom, panX, panY, is3D}`.
- Projection (same as the prototypes):
  `rx = x*cos(yaw) - y*sin(yaw)`, `ry = x*sin(yaw) + y*cos(yaw)`,
  `screenX = w/2 + panX + rx*zoom`,
  `screenY = h/2 + panY + (ry*sin(pitch) - z*cos(pitch))*zoom`.
- 3D is `pitch 0.74, yaw -0.32`; 2D is `pitch 1.54, yaw 0`. Toggling
  animates only when reduced motion is off.
- Georeference: the asset stores the affine transform
  `lat = lat0 + latPerX*x + latPerY*y`,
  `lng = lng0 + lngPerX*x + lngPerY*y`,
  fitted by least squares from the 22 design anchors:
  `lat0 = -7.0388978`, `latPerX = 9.7144e-8`, `latPerY = -3.69379e-6`,
  `lng0 = 110.487450`, `lngPerX = 3.81368e-6`, `lngPerY = -6.14977e-8`.
  Both directions are implemented (`planToGeo` / `geoToPlan`) and unit-tested
  against the design anchors with a 12 m tolerance (mean residual ~5 m, max
  ~10 m). The UI copy for a GPS-placed pin is "perkiraan dari GPS".
- Plan scale is roughly 0.45 m per unit; `bounds` spans 480 × 640 units.

#### Site layout asset

New files under `apps/mobile/assets/map/` (`tvri_jateng_site.json`,
`demo_utama_site.json`), registered in `pubspec.yaml`. The TVRI contents:

```json
{
  "id": "tvri-jateng",
  "title": "TVRI Stasiun Jawa Tengah",
  "subtitle": "Jl. Pucanggading, Mranggen",
  "geo": { "lat0": -7.0388978, "latPerX": 9.7144e-8, "latPerY": -3.69379e-6,
           "lng0": 110.487450, "lngPerX": 3.81368e-6, "lngPerY": -6.14977e-8 },
  "bounds": { "minX": -240, "minY": -320, "maxX": 240, "maxY": 320 },
  "buildings": [
    { "id": "STUDIO", "name": "Gedung Studio Utama",
      "sub": "Studio Siaran, Berita, Teknik & Master Control",
      "x": -15, "y": 22, "w": 124, "d": 104, "h": 48,
      "style": "studio", "aliases": ["studio", "utama", "lobby utama"],
      "zones": ["Studio 1", "Studio 2", "MCR", "Berita"] }
  ],
  "tower": { "x": -88, "y": 34, "h": 96, "name": "Tower Pemancar TVRI" },
  "plazas": [[[-82,84],[45,84],[45,192],[-82,192]]],
  "roads": [[[18,305],[18,205],[-156,205],[-156,-24],[-112,-56],[168,-56]],
            [[18,205],[65,205],[158,145],[172,20],[168,-135],[135,-295]]],
  "flag": { "x": -35, "y": 138 },
  "checkpointAnchors": [
    { "code": "CP-POS-UTAMA", "name": "Pos Satpam & Gerbang", "x": -4, "y": 250 },
    { "code": "CP-MUSHOLA", "name": "Area Mushola & Parkir", "x": -74, "y": 246 },
    { "code": "CP-GPO-LOBBY", "name": "Gedung GPO (TU & Kepsta)", "x": -118, "y": 142 },
    { "code": "CP-KANTIN", "name": "Kantin & Parkir Barat", "x": -182, "y": 44 },
    { "code": "CP-STD-LOBBY", "name": "Lobby Studio Utama", "x": -15, "y": 55 },
    { "code": "CP-MUSEUM", "name": "Museum TVRI", "x": 14, "y": -102 },
    { "code": "CP-GOR-INDOOR", "name": "Badminton Indoor", "x": 112, "y": -125 },
    { "code": "CP-TENIS", "name": "Lapangan Tenis Timur", "x": 92, "y": 20 }
  ]
}
```

The committed asset includes all 14 buildings (Studio Utama, GPO, Museum,
Badminton, Tenis, Bangunan Utara 1/2, Kantin, Pos Satpam, Mushola, and four
parking areas), the tower, the plaza, both road polylines, the flag, and the
design's 8 checkpoint anchors. Buildings carry `aliases` used to match server
building/zone names for approximate placement.

#### Layout selection and fallback

More than one layout can ship in `assets/map/`. A layout is a *schematic of a
known compound*, never a universal map, so the app must pick one honestly:

1. Normalize the names already in SQLite (buildings, zones, checkpoint codes
   and names) and score each bundled layout by how many of its `aliases` /
   anchors they hit.
2. The best-scoring layout wins when it scores at least 2 hits.
3. Otherwise the map renders an **auto schematic**: one slab per building row
   (or per zone when a checkpoint has no building), laid out on a regular grid
   in plan units, with checkpoints anchored inside their zone's slab. The
   header, legend, and inspector label this "Skematik otomatis". GPS-based
   placement needs a georeferenced layout, so with the auto schematic every
   pin is "Perkiraan lokasi" and no guard-position ring is drawn.
4. The selected layout id is stored in `shared_preferences` so the choice is
   stable across launches, and re-evaluated when master sync changes the
   building/zone set.

Two layouts ship in this phase:

- `tvri-jateng` — the full design map described above.
- `demo-utama` — a small two-slab schematic for the seeder data ("Gedung
  Utama" with Lantai 1/2, "Gedung Parkir" with Parkir 1/2) with anchors for
  `CP-U1-LOBBY`, `CP-U1-PINTU`, `CP-U2-LIFT`, `CP-U2-ATAP`, `CP-P1-GERBANG`,
  `CP-P1-RAMP`, `CP-P2-BASEMENT`, `CP-P2-POS`. It is a schematic of the
  fictional demo compound, not a claim about a real address; it exists so the
  map is populated and testable before a site has a real plan.

The `alias` match is exact after normalization (lowercase, `&` → `dan`,
punctuation → space, whitespace collapsed): a name counts only when it equals
an alias, an anchor code, or an anchor name as a whole string. The demo layout
therefore aliases `Gedung Utama`, `Gedung Parkir`, `Lantai 1`, `Lantai 2`,
`Parkir 1`, `Parkir 2`; the TVRI layout uses its broader aliases. A generic
"Gedung Utama" must not be scored into `STUDIO`, so there is no token or
substring matching step at all — unmatched data falls to the auto schematic.

#### Placement rules

Pins are placed in this order; the source is visible in the inspector:

1. **Exact** — checkpoint/incident has `latitude` and `longitude`, `layout.geo`
   is present, and the projected point falls inside `layout.bounds`: inverse
   georeference to plan coordinates. Inspector shows "Perkiraan dari GPS".
   A fix that projects outside the compound is treated as absent, because a
   wrong building is worse than an honest fallback.
2. **Anchor** — the checkpoint code or its name matches a `checkpointAnchors`
   entry (case-insensitive, ignoring punctuation), e.g. demo "Lobby Utama"
   does not match, but "Pos Satpam Utama" matches "Pos Satpam & Gerbang".
   Inspector shows "Titik peta".
3. **Approximate** — the checkpoint's building or zone name matches a
   building alias: place at a deterministic offset inside that building's
   footprint (index-based, so pins do not stack). Inspector shows
   "Perkiraan lokasi".
4. **Unplaced** — no match: the pin is not drawn. The checkpoint remains in
   the task list and in the map's "belum ada di peta" footer chip. We never
   invent a location.

Incidents follow the same order, then the incident's own `building_id` /
`zone_id` (resolved to names by the map adapter) as a fourth source before
falling to unplaced, and finally `checkpointId` mapped to whatever placement
that checkpoint received. An incident with a chosen zone but no GPS therefore
pins to that zone's building instead of vanishing.

#### Layers and painting

`SiteMapPainter` draws, in order:

1. background fill + architectural grid;
2. plaza and the flat parking aprons (parking entries are 2-unit slabs);
3. roads with dashed centre line on the entrance avenue;
4. flagpole;
5. buildings sorted back-to-front: extruded side quads, top face, name label
   when the legend is on and zoom is sufficient; studio gets the accent
   outline; tower gets its red lattice mast;
6. patrol route polyline (dashed, accent) when a round is active, connecting
   checkpoints in sequence order;
7. incident pins (red for urgent, amber otherwise, `!` glyph);
8. checkpoint pins (green done, accent next, navy pending, white ring);
9. guard beacon (green on duty, blue off duty) only when a GPS fix exists.

Marker hit positions are collected per paint into a list of
`MapHit {type, id, screen, radius, label}`. Hit-testing priority is incident,
checkpoint, building. Building hits use the projected top-face polygon.

#### Interaction and controls

- One-finger drag rotates yaw/pitch (as the prototype).
- Pinch zooms (clamped 0.65–1.85).
- Buttons: 3D/2D, zoom in/out, reset camera, toggle legend, sync now,
  report incident, centre on guard.
- Tap a pin → bottom inspector card:
  - checkpoint: code, name, status, planned order; "Scan checkpoint" when a
    round is active and the checkpoint is incomplete; "Lihat detail" otherwise
    (switches to the tasks tab and scrolls to it).
  - incident: priority, status, title, zone; "Buka detail insiden".
  - building: name, description, zones, checkpoint count.
- Next-checkpoint HUD floats at the top of the map when a round is active; it
  shows `CP #n: name` and a scan button. The legend is independently
  collapsible; hiding it does not hide the HUD.
- Map state (camera, layer visibility) lives in a `MapCubit`/controller scoped
  to the shell so tab switches do not reset it.

#### Data adapter

`SiteMapRepository` (pure Dart + Drift) provides:

- `Future<SiteLayout> loadLayout({required Set<String> knownNames})` — parses
  the bundled layouts once and caches them; selection follows the scoring
  rules above, deterministic for a given name set.
- `Future<MapSnapshot> load({required String? guardUserId,
  required PatrolState patrolState})`:
  - checkpoints: active checkpoints from SQLite joined to zone/building;
  - route: when `patrolState` is active, route checkpoints in sequence order
    plus completed checkpoint ids;
  - incidents: open local incidents (`submitted`, `acknowledged`,
    `in_progress`) for the guard;
  - placement: apply rules above and return placed/unplaced lists.
- `Stream<Position?> guardPosition()` — starts only while the map tab is
  visible, uses `Geolocator.getPositionStream` with medium accuracy and a
  15 s timeout fallback to `getLastKnownPosition`; permission denial returns
  an empty stream. Stop the subscription when the tab is hidden or disposed.

The map rebuilds when the patrol/duty state changes; no network call is made
to render it.

### 4. Tasks tab and swipe dock

Phase 2 replaces the duty/patrol navigation with one pane:

- **Off duty:** "Jadwal Patroli Hari Ini" list. Each card shows route, shift,
  window, rounds, and a derived status:
  - `Siap` when the assignment is active and `canCheckInAt(now)`;
  - `Belum waktunya` when now is before the window opens;
  - `Terlewat` when the window has closed.
  Selecting a ready card enables the bottom dock.
- **On duty, no active round:** duty summary (route, shift, timer), "Mulai
  Putaran" action. Starting calls the existing `StartPatrolRequested` with the
  assignment/route context resolved from `DutyBloc` + schedules.
- **Round active:** progress card (`done/required`), checkpoint timeline with
  status/photo/required chips, and scan actions. The dock is hidden. Starting
  a scan opens the existing `QrScannerScreen`; on return the list and map
  refresh from `PatrolBloc`. Progress copy uses completed rounds against
  `expectedPatrolCount`; the app never invents a per-round index, because the
  local session row always carries `run_number = 1` and the server-assigned
  number is not pulled back.
- **All required checkpoints done:** the dock returns with "Geser Selesaikan
  Putaran"; completing calls `CompletePatrolRequested`. After completion the
  guard can start another round (respecting `expectedPatrolCount`).
- **Check-out** stays in the drawer duty switch and the duty card, with the
  existing confirmation.
- The swipe dock is a reusable widget: drag thumb ≥ 65% of the track or tap
  it to activate; it exposes a semantics button alternative ("Mulai tugas" /
  "Selesaikan putaran") so it is usable without dragging. Reduced motion
  removes the spring animation.

The old `PatrolScreen` remains only as a fallback route for deep links until
phase 2 is complete; its UI is extracted into reusable panels
(`PatrolProgressPanel`, `CheckpointTimeline`, `CompleteRoundAction`) so the
tasks tab and the map share them.

### 5. Drawer subpages (phase 3)

- **Semua Laporan Insiden:** local feed from `/incidents` (remote refresh,
  local fallback), filter pills `Semua / Darurat / Dalam Proses / Selesai`.
  Card shows report number, zone/checkpoint, priority, title, reporter, time.
  Detail sheet shows description, photos/count, reporter, timeline of
  supervisor actions from `GET /incidents/{id}` (read-only), and
  "Acknowledge" for urgent incidents the guard received. No add-note and no
  resolve button.
- **Zona & Posko:** site header from the layout asset, then buildings with
  their zones and checkpoint counts from SQLite. Offline.
- **Notifikasi:** derived local list: unacknowledged urgent incidents and
  ready schedules. Read state stored in `shared_preferences`. No server
  notification API is implied.
- **Rekap Kinerja (7 hari):** local aggregation of completed patrol sessions
  and checkpoint events for the current guard. Shows rounds completed,
  checkpoints scanned, and a daily bar chart; labels the source as
  "Berdasarkan data di perangkat" because history may be partial.
- **Target & Pencapaian:** today's assignment expected rounds vs completed
  rounds, plus checkpoint completion for the active round.
- **Profil & Verifikasi Wajah:** existing profile content, restyled; face
  verification entry; theme.
- **Pengaturan & Bantuan:** theme mode, app version, offline explanation,
  emergency call, logout.
- **SOS:** existing `EmergencyCallHelper` dialog, restyled.
- **Poin Kedisiplinan:** not shown in this phase (no data source).

### 6. Incidents and map data (phase 3/4, mobile-only)

- Extend incident creation with optional GPS capture and a zone/building
  selector. The server already accepts `zone_id`, `building_id`,
  `latitude`, `longitude`, and `media_ids`.
- Add a Drift migration for incident `building_id`/`zone_id` (nullable) and
  include them in the local entity, outbox payload, and remote mapping.
- Raise the incident photo cap to 5 (design) while keeping the existing
  upload/outbox path.
- New incidents therefore get a real map location; legacy incidents without
  coordinates show in the feed but not as pins.
- Detail timeline uses `GET /incidents/{id}`; add a read-only actions model.
  Acknowledging an urgent incident continues to use the existing endpoint.

### 7. Accessibility, performance, offline

- Every marker has a semantic label; the painter exposes a
  `semanticsBuilder` and the tasks tab is the non-visual equivalent. Controls
  are buttons with tooltips, not gestures only.
- Pin tap targets ≥ 44 dp (hit radius ≥ 22 logical px).
- Colour is never the only signal: done = check, urgent = `!`, next = larger
  ring + accent.
- Legend, labels and text scale with the system text scaler; labels are
  suppressed at small zoom instead of overlapping.
- `RepaintBoundary` around the map; the painter is driven by a
  `ValueListenable<MapCamera>` so gestures repaint only the canvas. Static
  geometry is a small fixed list; no per-frame allocations beyond hit lists.
- The map reads SQLite and the bundled asset only. GPS is optional and stops
  when the tab is hidden.
- No BackdropFilter on top of the map; translucent cards sit on a solid
  canvas.

### 8. Testing

- Unit: asset parsing; affine round-trip vs design anchors; layout scoring
  (`tvri-jateng` for TVRI names, `demo-utama` for seeder names, auto schematic
  for unknown names); exact/anchor/approximate/unplaced placement; hit-test
  priority; camera clamp; schedule status derivation; recap aggregation;
  incident action mapping.
- Widget: header metrics; tab switching preserves camera; 3D/2D and legend
  toggles; pin tap opens the right inspector; dock visibility (off-duty ready,
  upcoming, expired; patrol running; all scanned); drawer entries; read-only
  incident detail (no add-note/resolve); reduce motion; light/dark.
- Regression: update `main_shell_test` and remove/replace
  `bottom_nav_bar_test` when the nav is removed; keep all other suites green.
- Device: build with `--dart-define=SECPAT_API_BASE_URL=...`, install on
  `RR8R9041F7T`, verify map pan/zoom/3D, GPS beacon, a scan round, and an
  incident report with location. Record logcat evidence.

### 9. Phasing

1. **Phase 1 — Map foundation:** tokens, layout assets + model + georeference
   + layout selection/auto schematic, painter, camera/gestures, marker
   adapter, inspector, new header + two tabs, map tab live, drawer with the
   old screens, bottom nav removed.
2. **Phase 2 — Tasks and dock:** replace the temporary duty host with
   `TasksTab` (schedules, duty summary, round timeline), swipe dock, map
   HUD/next-checkpoint sync, delete `bottom_nav_bar.dart` and its test.
3. **Phase 3 — Drawer and incidents:** feed/filters/detail (read-only),
   hub, notifications, recap, targets, profile/settings/SOS.
4. **Phase 4 — Map data completeness:** incident GPS + zone select + 5
   photos, incident/checkpoint pin coverage, legacy-data empty states.
5. **Deferred (needs backend):** guard follow-up notes, guard resolve,
   discipline points, real notification API/push, multi-site geometry.

## What Is Left to the Builder

- Exact painter style constants (shading, stroke widths, label collision) that
  do not change behaviour.
- Whether to cache the static geometry as a `Picture` per camera; measure
  first.
- How to lay out the inspector on very small screens (scroll vs max height).
- Whether the header shows all incidents or only urgent ones until the feed
  exists; the copy must not overstate the count.
- Local read-state key naming and the notification page's empty copy.

## Known Risks

- Demo seed data has no checkpoint GPS and its buildings ("Gedung Utama",
  "Gedung Parkir") are not the TVRI compound. The `demo-utama` schematic keeps
  that honest and populated; once real coordinates and TVRI-named master data
  exist, `tvri-jateng` takes over automatically. Pins are always labelled with
  their source.
- The design's compound is specific to TVRI Jateng. Other sites get the auto
  schematic until they ship a layout asset; the loader is isolated for that.
- Removing the bottom nav changes navigation tests and muscle memory; the
  drawer must expose every old destination during the transition.
- A custom painter map can regress accessibility if markers are only visual;
  the tasks tab and semantics builder are required, not optional.
