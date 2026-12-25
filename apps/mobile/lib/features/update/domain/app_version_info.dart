import 'package:equatable/equatable.dart';

/// Versi aplikasi yang sedang terpasang (dibaca dari PackageManager native).
class AppVersionInfo extends Equatable {
  const AppVersionInfo({required this.versionName, required this.versionCode});

  final String versionName;
  final int versionCode;

  @override
  List<Object?> get props => [versionName, versionCode];
}
