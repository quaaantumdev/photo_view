import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_view/photo_view.dart';

/// A PNG picture of [width] x [height] pixels.
Future<Uint8List> _png({required int width, required int height}) async {
  final image = await createTestImage(width: width, height: height);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}

Widget _viewer({
  required ImageProvider imageProvider,
  required PhotoViewController controller,
  required PhotoViewScaleStateController scaleStateController,
}) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: Center(
      child: SizedBox(
        width: 400,
        height: 400,
        child: PhotoView(
          imageProvider: imageProvider,
          controller: controller,
          scaleStateController: scaleStateController,
          initialScale: PhotoViewComputedScale.contained * 0.5,
        ),
      ),
    ),
  );
}

/// Shows [imageProvider] in [tester]'s viewer, its picture decoded.
Future<void> _show(
  WidgetTester tester, {
  required ImageProvider imageProvider,
  required PhotoViewController controller,
  required PhotoViewScaleStateController scaleStateController,
}) async {
  await tester.runAsync(
      () => precacheImage(imageProvider, tester.binding.rootElement!));
  await tester.pumpWidget(_viewer(
    imageProvider: imageProvider,
    controller: controller,
    scaleStateController: scaleStateController,
  ));
  // the picture comes through the image stream, then the viewer builds with it
  await tester.pump();
  await tester.pump();
}

/// How wide the picture shows on screen, with the viewer's scale applied.
double _shownWidth(WidgetTester tester) {
  final image = find.byType(Image);
  return tester.getBottomRight(image).dx - tester.getTopLeft(image).dx;
}

void main() {
  testWidgets(
      'a picture zoomed into keeps its size on screen when a version with more pixels replaces it',
      (tester) async {
    final controller = PhotoViewController();
    final scaleStateController = PhotoViewScaleStateController();
    final small = MemoryImage(
        await tester.runAsync(() => _png(width: 100, height: 50)) as Uint8List);
    final large = MemoryImage(await tester
        .runAsync(() => _png(width: 400, height: 200)) as Uint8List);

    await _show(tester,
        imageProvider: small,
        controller: controller,
        scaleStateController: scaleStateController);
    controller.scale = 3.0;
    // the scale reaches the viewer through a stream, then it builds
    await tester.pump();
    await tester.pump();
    expect(scaleStateController.scaleState, PhotoViewScaleState.zoomedIn);
    expect(_shownWidth(tester), 300.0);

    await _show(tester,
        imageProvider: large,
        controller: controller,
        scaleStateController: scaleStateController);

    expect(controller.scale, 0.75);
    expect(_shownWidth(tester), 300.0);
    expect(scaleStateController.scaleState, PhotoViewScaleState.zoomedIn);
  });

  testWidgets(
      'a picture not zoomed into keeps its fit to the view when a version with more pixels replaces it',
      (tester) async {
    final controller = PhotoViewController();
    final scaleStateController = PhotoViewScaleStateController();
    final small = MemoryImage(
        await tester.runAsync(() => _png(width: 100, height: 50)) as Uint8List);
    final large = MemoryImage(await tester
        .runAsync(() => _png(width: 400, height: 200)) as Uint8List);

    await _show(tester,
        imageProvider: small,
        controller: controller,
        scaleStateController: scaleStateController);
    expect(_shownWidth(tester), 200.0);

    await _show(tester,
        imageProvider: large,
        controller: controller,
        scaleStateController: scaleStateController);

    expect(_shownWidth(tester), 200.0);
    expect(scaleStateController.scaleState, PhotoViewScaleState.initial);
  });
}
