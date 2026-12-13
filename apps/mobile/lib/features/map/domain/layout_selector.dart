import 'dart:math' as math;

import 'site_layout.dart';

/// Lowercase, `&` becomes `dan`, punctuation and hyphens become spaces, and
/// repeated whitespace collapses. Used everywhere a checkpoint, zone, or
/// building name has to be compared with an asset alias.
String normalizeSiteName(String value) {
  final lowered = value.toLowerCase().replaceAll('&', ' dan ');
  final cleaned = lowered.replaceAll(RegExp(r'[^a-z0-9]+'), ' ');
  return cleaned.trim().replaceAll(RegExp(r'\s+'), ' ');
}

/// Picks the bundled layout that best matches the names known to SQLite.
///
/// A layout must match at least two distinct names and strictly beat every
/// other layout; anything less falls back to [buildSchematicLayout], which
/// never invents a real-world position.
SiteLayout selectLayout({
  required List<SiteLayout> layouts,
  required List<BuildingNode> buildings,
  required Set<String> knownNames,
}) {
  final known = knownNames
      .map(normalizeSiteName)
      .where((name) => name.isNotEmpty)
      .toSet();

  SiteLayout? winner;
  var bestScore = 0;
  var bestId = '';

  for (final layout in layouts) {
    final keys = <String>{
      for (final building in layout.buildings)
        ...building.aliases.map(normalizeSiteName),
      for (final anchor in layout.checkpointAnchors) ...[
        normalizeSiteName(anchor.code),
        normalizeSiteName(anchor.name),
      ],
    }..remove('');

    final score = known.where(keys.contains).length;
    if (score < 2) continue;

    final beatsBest = score > bestScore;
    final tiesButEarlier = score == bestScore && layout.id.compareTo(bestId) < 0;
    if (winner == null || beatsBest || tiesButEarlier) {
      winner = layout;
      bestScore = score;
      bestId = layout.id;
    }
  }

  return winner ?? buildSchematicLayout(buildings);
}

const _cellWidth = 120.0;
const _cellHeight = 96.0;
const _columns = 4;
const _buildingWidth = 96.0;
const _buildingDepth = 72.0;

/// Deterministic grid of the buildings SQLite knows about, used when no
/// bundled layout matches. Has no georeference, so GPS pins are ignored.
SiteLayout buildSchematicLayout(List<BuildingNode> buildings) {
  final entries = <SiteBuilding>[];
  final nodes = buildings.isEmpty
      ? const [BuildingNode(id: 'empty', name: 'Kompleks')]
      : buildings;

  for (var index = 0; index < nodes.length; index++) {
    final node = nodes[index];
    final column = index % _columns;
    final row = index ~/ _columns;
    final normalized = normalizeSiteName(node.name);

    entries.add(
      SiteBuilding(
        id: node.id,
        name: node.name,
        x: column * _cellWidth,
        y: -row * _cellHeight,
        w: _buildingWidth,
        d: _buildingDepth,
        h: 18,
        style: 'office',
        aliases: [if (normalized.isNotEmpty) normalized],
      ),
    );
  }

  var minX = double.infinity;
  var minY = double.infinity;
  var maxX = double.negativeInfinity;
  var maxY = double.negativeInfinity;
  for (final entry in entries) {
    final footprint = entry.footprint;
    minX = math.min(minX, footprint.left);
    minY = math.min(minY, footprint.top);
    maxX = math.max(maxX, footprint.right);
    maxY = math.max(maxY, footprint.bottom);
  }

  const padding = 60.0;
  return SiteLayout(
    id: 'schematic',
    title: 'Skematik otomatis',
    subtitle: 'Tata letak perkiraan dari data gedung',
    bounds: PlanBounds(
      minX: minX - padding,
      minY: minY - padding,
      maxX: maxX + padding,
      maxY: maxY + padding,
    ),
    buildings: entries,
    isSchematic: true,
  );
}
