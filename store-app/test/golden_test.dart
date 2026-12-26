import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store_app/data/db.dart';
import 'package:store_app/main.dart';
import 'package:store_app/state/store_controller.dart';

Future<void> loadFonts() async {
  final manrope = FontLoader('Manrope')
    ..addFont(Future.value(ByteData.sublistView(
        File('assets/fonts/Manrope-Regular.ttf').readAsBytesSync())));
  await manrope.load();
  final home = Platform.environment['HOME']!;
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(File(
            '$home/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync())));
  await icons.load();
}

void main() {
  setUpAll(loadFonts);

  Future<StoreController> seeded() async {
    final store = await StoreDb.inMemory(seedDemo: true);
    final c = StoreController(store);
    await c.refresh();
    return c;
  }

  testWidgets('desktop golden 1440', (tester) async {
    tester.view.physicalSize = const Size(1440, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final c = await tester.runAsync(seeded);
    await tester.pumpWidget(StoreApp(controller: c!));
    await tester.pumpAndSettle();
    await expectLater(
        find.byType(StoreApp), matchesGoldenFile('../screenshots/desktop.png'));
  });

  testWidgets('mobile golden 390x844 one frame', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final c = await tester.runAsync(seeded);
    await tester.pumpWidget(StoreApp(controller: c!));
    await tester.pumpAndSettle();
    await expectLater(
        find.byType(StoreApp), matchesGoldenFile('../screenshots/mobile.png'));
  });
}
