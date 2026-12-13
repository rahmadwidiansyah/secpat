import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/page_header.dart';
import '../../domain/app_notification.dart';

/// Remembers which notification ids the guard has opened.
class ReadStateStore {
  static const _key = 'notification_read_ids';

  Future<Set<String>> readIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_key) ?? const []).toSet();
  }

  Future<void> markRead(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = (prefs.getStringList(_key) ?? const []).toSet()..add(id);
    await prefs.setStringList(_key, ids.toList());
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    required this.items,
    this.store,
  });

  final List<AppNotification> items;
  final ReadStateStore? store;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late List<AppNotification> _items = widget.items;

  Future<void> _open(AppNotification item) async {
    await widget.store?.markRead(item.id);
    if (!mounted) return;
    setState(() {
      _items = [
        for (final existing in _items)
          existing.id == item.id
              ? AppNotification(
                  id: existing.id,
                  title: existing.title,
                  body: existing.body,
                  at: existing.at,
                  isRead: true,
                )
              : existing,
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);

    return Scaffold(
      backgroundColor: glass.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageHeader(
              title: 'Notifikasi',
              subtitle: 'Dari data di perangkat ini',
            ),
            Expanded(
              child: _items.isEmpty
                  ? Center(
                      child: Text(
                        'Tidak ada notifikasi.',
                        style: TextStyle(color: glass.textMuted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                      itemCount: _items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        return GlassCard(
                          onTap: () => _open(item),
                          child: Row(
                            children: [
                              Icon(
                                item.isRead
                                    ? Icons.mark_email_read_outlined
                                    : Icons.mark_email_unread_outlined,
                                size: 17,
                                color: item.isRead
                                    ? glass.textMuted
                                    : glass.accentText,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      style: TextStyle(
                                        color: glass.textPrimary,
                                        fontWeight: item.isRead
                                            ? FontWeight.w500
                                            : FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      item.body,
                                      style: TextStyle(
                                        color: glass.textSecondary,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
