import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:secpat_mobile/core/security/secure_storage.dart';

/// Foto bukti diambil lewat API ber-token; tag Image.network tidak mengirim
/// header Authorization, jadi bytes dimuat dengan Dio lalu ditampilkan.
class AuthenticatedMediaImage extends StatefulWidget {
  const AuthenticatedMediaImage({
    super.key,
    required this.path,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholder,
  });

  final String? path;
  final BoxFit fit;
  final double? width;
  final double? height;

  /// Shown while loading or when the media is missing; defaults to an icon.
  final Widget? placeholder;

  @override
  State<AuthenticatedMediaImage> createState() => _AuthenticatedMediaImageState();
}

class _AuthenticatedMediaImageState extends State<AuthenticatedMediaImage> {
  Uint8List? _bytes;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AuthenticatedMediaImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) _load();
  }

  Future<void> _load() async {
    final path = widget.path;
    if (path == null || path.isEmpty) {
      setState(() => _failed = true);
      return;
    }

    try {
      final storage = context.read<SecureStorage>();
      final token = await storage.getAuthToken();
      final base = const String.fromEnvironment(
        'SECPAT_API_BASE_URL',
        defaultValue: 'https://patroli.widify.web.id',
      );
      final response = await Dio().get<List<int>>(
        '$base$path',
        options: Options(
          headers: {if (token != null) 'Authorization': 'Bearer $token'},
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 15),
        ),
      );
      if (!mounted) return;
      final data = response.data;
      setState(() {
        _bytes = data == null ? null : Uint8List.fromList(data);
        _failed = _bytes == null;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (_bytes != null) {
      return Image.memory(
        _bytes!,
        fit: widget.fit,
        width: widget.width,
        height: widget.height,
        gaplessPlayback: true,
      );
    }

    return Container(
      width: widget.width,
      height: widget.height,
      color: scheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: widget.placeholder ??
          Icon(
            _failed ? Icons.broken_image_outlined : Icons.image_outlined,
            size: 18,
            color: scheme.onSurfaceVariant,
          ),
    );
  }
}
