import 'package:flutter/material.dart';

import 'screens/qr_scanner_screen.dart';
import 'screens/gps_logger_screen.dart';
import 'screens/camera_compress_screen.dart';
import 'screens/sqlcipher_screen.dart';
import 'screens/incident_report_screen.dart';
import 'screens/incident_inbox_screen.dart';
import 'features/face_verification/presentation/screens/face_verification_setup_screen.dart';

class PoCHome extends StatelessWidget {
  const PoCHome({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [
      _MenuItem(
        icon: Icons.face_retouching_natural,
        color: Colors.teal.shade700,
        title: 'Verifikasi Wajah',
        subtitle: 'Enrollment lokal dan status model biometrik',
        screen: const FaceVerificationSetupScreen(),
      ),
      _MenuItem(
        icon: Icons.report_problem_outlined,
        color: const Color(0xFFB42318),
        title: 'Lapor Insiden',
        subtitle: 'Tulis laporan, lampiran, dan prioritas urgent',
        screen: const IncidentReportScreen(),
      ),
      _MenuItem(
        icon: Icons.notifications_active_outlined,
        color: Colors.deepOrange.shade700,
        title: 'Inbox Urgent',
        subtitle: 'Terima dan konfirmasi laporan urgent',
        screen: const IncidentInboxScreen(),
      ),
      _MenuItem(
        icon: Icons.qr_code_scanner,
        color: Colors.blue.shade700,
        title: 'Screen 1 — QR Scanner',
        subtitle: 'Benchmark scan speed, success rate, debounce',
        screen: const QrScannerScreen(),
      ),
      _MenuItem(
        icon: Icons.my_location,
        color: Colors.green.shade700,
        title: 'Screen 2 — GPS Logger',
        subtitle: 'Time-to-fix, accuracy indoor vs outdoor',
        screen: const GpsLoggerScreen(),
      ),
      _MenuItem(
        icon: Icons.photo_camera,
        color: Colors.orange.shade700,
        title: 'Screen 3 — Camera + Kompresi',
        subtitle: 'File size, compression time, quality presets',
        screen: const CameraCompressScreen(),
      ),
      _MenuItem(
        icon: Icons.lock,
        color: Colors.purple.shade700,
        title: 'Screen 4 — SQLCipher',
        subtitle: 'DB open latency, read/write overhead vs plain',
        screen: const SqlCipherScreen(),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('SecPat — Phase 0 PoC'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(24),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Samsung SM-G780G · Android 13 · SDK 33',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 12,
              ),
            ),
          ),
        ),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final item = items[i];
          return Card(
            elevation: 2,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: CircleAvatar(
                backgroundColor: item.color.withValues(alpha: 0.12),
                child: Icon(item.icon, color: item.color),
              ),
              title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(item.subtitle, style: const TextStyle(fontSize: 12)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => item.screen),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final Widget screen;

  const _MenuItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.screen,
  });
}
