import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:secpat_mobile/core/security/secure_storage.dart';
import 'package:secpat_mobile/features/incident/presentation/widgets/authenticated_media_image.dart';

/// Avatar pengguna: menampilkan foto profil dari API dan memungkinkan
/// mengganti/menghapusnya. Unggahan memakai Dio karena butuh Bearer token.
class ProfileAvatar extends StatefulWidget {
  const ProfileAvatar({super.key, required this.userId, this.name, this.size = 68});

  final String? userId;
  final String? name;
  final double size;

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  int _revision = 0;
  bool _busy = false;

  String? get _path =>
      widget.userId == null ? null : '/api/v1/auth/avatar/${widget.userId}';

  String get _base => const String.fromEnvironment(
    'SECPAT_API_BASE_URL',
    defaultValue: 'https://patroli.widify.web.id',
  );

  Future<Options> _options() async {
    final token = await context.read<SecureStorage>().getAuthToken();
    return Options(
      headers: {if (token != null) 'Authorization': 'Bearer $token'},
    );
  }

  Future<void> _pickAndUpload() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final form = FormData.fromMap({
        'photo': await MultipartFile.fromFile(
          picked.path,
          filename: picked.name,
        ),
      });
      await Dio().post(
        '$_base/api/v1/auth/avatar',
        data: form,
        options: await _options(),
      );
      if (mounted) setState(() => _revision++);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal mengunggah foto profil.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    setState(() => _busy = true);
    try {
      await Dio().delete(
        '$_base/api/v1/auth/avatar',
        options: await _options(),
      );
      if (mounted) setState(() => _revision++);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menghapus foto profil.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openSheet() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Ganti foto profil'),
              onTap: () => Navigator.of(sheetContext).pop('upload'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Hapus foto profil'),
              onTap: () => Navigator.of(sheetContext).pop('remove'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'upload') await _pickAndUpload();
    if (action == 'remove') await _remove();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: 'Foto profil',
      child: GestureDetector(
        onTap: _busy ? null : _openSheet,
        child: Stack(
          children: [
            ClipOval(
              child: SizedBox(
                width: widget.size,
                height: widget.size,
                child: AuthenticatedMediaImage(
                  key: ValueKey('avatar-$_revision'),
                  path: _path,
                  width: widget.size,
                  height: widget.size,
                  placeholder: _InitialAvatar(name: widget.name, size: widget.size),
                ),
              ),
            ),
            if (_busy)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: const BoxDecoration(color: Colors.black45),
                  child: Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: scheme.onPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary,
                ),
                child: Icon(Icons.edit, size: 12, color: scheme.onPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InitialAvatar extends StatelessWidget {
  const _InitialAvatar({required this.name, required this.size});

  final String? name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final parts = (name ?? '').trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final initials = parts.isEmpty ? '?' : parts.take(2).map((p) => p[0].toUpperCase()).join();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: scheme.primaryContainer,
      child: Text(
        initials,
        style: TextStyle(
          color: scheme.onPrimaryContainer,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.32,
        ),
      ),
    );
  }
}
