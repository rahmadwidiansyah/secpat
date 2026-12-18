import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/feature_empty_state.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/page_header.dart';
import '../../../map/domain/site_layout.dart';

class SiteHubZone {
  final String name;
  final int checkpointCount;

  const SiteHubZone({required this.name, this.checkpointCount = 0});
}

class SiteHubBuilding {
  final String name;
  final List<SiteHubZone> zones;

  const SiteHubBuilding({required this.name, this.zones = const []});
}

/// "Zona & Posko": the compound layout's buildings and their zones with
/// checkpoint counts. Reads only what was passed in.
class SiteHubScreen extends StatelessWidget {
  const SiteHubScreen({
    super.key,
    required this.layout,
    required this.buildings,
  });

  final SiteLayout layout;
  final List<SiteHubBuilding> buildings;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);

    return Scaffold(
      backgroundColor: glass.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(
              title: layout.title,
              subtitle: layout.subtitle.isEmpty ? 'Zona & Posko' : layout.subtitle,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                children: [
                  for (final building in buildings) ...[
                    GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.apartment,
                                  size: 17, color: glass.accentText),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  building.name,
                                  style: TextStyle(
                                    color: glass.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (building.zones.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Row(
                                children: [
                                  Icon(Icons.meeting_room_outlined,
                                      size: 14, color: glass.textMuted),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Belum ada zona tersinkron.',
                                    style: TextStyle(
                                      color: glass.textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            for (final zone in building.zones)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Row(
                                  children: [
                                    Icon(Icons.meeting_room_outlined,
                                        size: 14, color: glass.textMuted),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        zone.name,
                                        style: TextStyle(
                                          color: glass.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${zone.checkpointCount} checkpoint',
                                      style: TextStyle(
                                        color: glass.textMuted,
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (buildings.isEmpty)
                    const FeatureEmptyState(
                      icon: Icons.location_city_outlined,
                      title: 'Zona & Posko belum tersedia',
                      message: 'Data gedung dan zona akan muncul setelah sinkronisasi master berhasil.',
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
