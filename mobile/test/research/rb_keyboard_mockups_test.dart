// Research B (kb-inline-01, #56–#58): renders the keyboard mockups on the
// host, light + dark, one PNG per scene (3×) and one contact sheet per topic
// (2×). Opt-in so the normal `flutter test` run skips it:
//   cd mobile && SHINSOKU_RESEARCH_RB=1 flutter test test/research/rb_keyboard_mockups_test.dart
// Output: ../build/ui-review/kb-inline-01/round-01/research-b/ (not in git).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/ui/theme.dart';

import '../host_review/host_fonts.dart';
import 'rb_keyboard_kit.dart';
import 'rb_keyboard_scenes.dart';

void main() {
  if (Platform.environment['SHINSOKU_RESEARCH_RB'] != '1') {
    test(
      'research B mockups (set SHINSOKU_RESEARCH_RB=1)',
      () {},
      skip: 'opt-in',
    );
    return;
  }
  final out = Directory('../build/ui-review/kb-inline-01/round-01/research-b');

  setUpAll(() async {
    out.createSync(recursive: true);
    await loadHostFonts(uiFontPath('en'));
  });

  Future<void> render(
    WidgetTester t,
    Widget child,
    Brightness brightness,
    String file,
    double ratio,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    debugDisableShadows = false;
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(2200, 1400);
    final boundary = GlobalKey();
    try {
      await t.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildSkTheme(brightness),
          home: Builder(
            builder: (context) => ColoredBox(
              color: kbColors(context).canvas,
              child: Align(
                alignment: Alignment.topLeft,
                child: RepaintBoundary(
                  key: boundary,
                  child: Material(
                    type: MaterialType.transparency,
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.runAsync(() async {
        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await render.toImage(pixelRatio: ratio);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('${out.path}/$file').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    } finally {
      debugDefaultTargetPlatformOverride = null;
      debugDisableShadows = true;
      t.view.reset();
    }
  }

  for (final brightness in Brightness.values) {
    for (final MapEntry(key: id, value: scene) in rbScenes.entries) {
      testWidgets('$id ${brightness.name}', (t) async {
        await render(
          t,
          scene.build(),
          brightness,
          '$id-${brightness.name}.png',
          3,
        );
      });
    }
    for (final topic in ['56', '57', '58']) {
      testWidgets('sheet $topic ${brightness.name}', (t) async {
        final scenes = rbScenes.values.where((s) => s.topic == topic).toList();
        // Phone-width scenes three per row; wider ones (Duo) on their own row.
        final sheet = Builder(
          builder: (context) => Container(
            color: kbColors(context).hairline,
            padding: const EdgeInsets.all(8),
            child: SizedBox(
              width: 3 * kbWidth + 2 * 8,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [for (final s in scenes) s.build()],
              ),
            ),
          ),
        );
        await render(
          t,
          sheet,
          brightness,
          'sheet-$topic-${brightness.name}.png',
          1.5,
        );
      });
    }
  }
}
