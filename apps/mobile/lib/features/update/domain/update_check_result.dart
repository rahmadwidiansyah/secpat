import 'package:secpat_mobile/features/update/domain/android_update_info.dart';

sealed class UpdateCheckResult {
  const UpdateCheckResult();
}

class UpdateAvailable extends UpdateCheckResult {
  const UpdateAvailable({required this.info, required this.fromCache});

  final AndroidUpdateInfo info;
  final bool fromCache;
}

class UpToDate extends UpdateCheckResult {
  const UpToDate({this.latest});

  final AndroidUpdateInfo? latest;
}

class UpdateCheckFailed extends UpdateCheckResult {
  const UpdateCheckFailed({required this.message});

  final String message;
}

class UpdateCheckSkipped extends UpdateCheckResult {
  const UpdateCheckSkipped();
}
