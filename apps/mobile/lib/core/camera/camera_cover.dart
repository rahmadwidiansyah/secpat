import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

/// Fits a camera preview of [aspectRatio] inside [box] without distortion by
/// growing it until it covers the box; the parent clips the overflow.
Size coverSize(Size box, double aspectRatio) {
  if (aspectRatio <= 0 || box.isEmpty) return box;
  final boxRatio = box.width / box.height;
  if (boxRatio > aspectRatio) {
    // Box is wider than the preview: matching width would leave vertical
    // gaps, so fill the width and let the height overflow.
    return Size(box.width, box.width / aspectRatio);
  }
  return Size(box.height * aspectRatio, box.height);
}

/// Camera feed that covers its parent without stretching. The sensor reports
/// a landscape ratio, so portrait screens use its inverse.
class CameraPreviewCover extends StatelessWidget {
  const CameraPreviewCover({super.key, required this.controller});

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    final portrait = MediaQuery.orientationOf(context) == Orientation.portrait;
    final ratio = controller.value.aspectRatio;
    final target = portrait && ratio > 1 ? 1 / ratio : ratio;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = coverSize(constraints.biggest, target);
        return ClipRect(
          child: OverflowBox(
            maxWidth: size.width,
            maxHeight: size.height,
            child: SizedBox(
              width: size.width,
              height: size.height,
              child: CameraPreview(controller),
            ),
          ),
        );
      },
    );
  }
}
