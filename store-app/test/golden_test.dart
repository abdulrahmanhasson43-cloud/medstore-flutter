import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store_app/data/db.dart';
import 'package:store_app/main.dart';
import 'package:store_app/state/store_controller.dart';
import 'package:store_app/theme/tokens.dart';
import 'package:store_app/widgets/components.dart';

Future<void> loadFonts() async {
  final manrope = FontLoader('Manrope')
    ..addFont(Future.value(ByteData.sublistView(
        File('assets/fonts/Manrope-Regular.ttf').readAsBytesSync())));
  await manrope.load();
  final cairo = FontLoader('Cairo')
    ..addFont(Future.value(ByteData.sublistView(
        File('assets/fonts/Cairo.ttf').readAsBytesSync())));
  await cairo.load();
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
    addTearDown(() => c!.store.db.close());
    await tester.runAsync(() => c!.setArabic(false));
    await tester.pumpWidget(StoreApp(controller: c!));
    await tester.pump(const Duration(seconds: 2));
    await expectLater(
        find.byType(StoreApp), matchesGoldenFile('../screenshots/desktop.png'));
  });

  testWidgets('mobile golden 390x844 Arabic default, scrolls', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final c = await tester.runAsync(seeded);
    addTearDown(() => c!.store.db.close());
    await tester.pumpWidget(StoreApp(controller: c!));
    await tester.pump(const Duration(seconds: 2));
    await expectLater(
        find.byType(StoreApp), matchesGoldenFile('../screenshots/mobile.png'));
    // Legend dots live inside the Week frame, above Latest invoices.
    final legend = tester.getRect(find.text('مدفوع'));
    final invoices = tester.getRect(find.text('آخر فواتير'));
    expect(legend.bottom, lessThan(invoices.top));
    // Home scrolls: decision card appears after a drag.
    await tester.drag(
        find.byType(SingleChildScrollView), const Offset(0, -500));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('قرار النهاردة'), findsOneWidget);
  });

  testWidgets('mobile inventory Arabic with picker', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final c = await tester.runAsync(seeded);
    addTearDown(() => c!.store.db.close());
    await tester.pumpWidget(StoreApp(controller: c!));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('المخزون'));
    await tester.pump(const Duration(seconds: 2));
    await expectLater(find.byType(StoreApp),
        matchesGoldenFile('../screenshots/inventory-ar.png'));
  });

  testWidgets('mobile settings Arabic', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final c = await tester.runAsync(seeded);
    addTearDown(() => c!.store.db.close());
    await tester.pumpWidget(StoreApp(controller: c!));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump(const Duration(seconds: 2));
    await expectLater(find.byType(StoreApp),
        matchesGoldenFile('../screenshots/settings-ar.png'));
  });

  testWidgets('logo variants sheet', (tester) async {
    tester.view.physicalSize = const Size(900, 300);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    const variants = [
      ('base', 'الأساسي'),
      ('ramadan', 'رمضان'),
      ('eid_fitr', 'عيد الفطر'),
      ('eid_adha', 'عيد الأضحى'),
      ('summer', 'صيف'),
      ('winter', 'شتاء'),
      ('new_year', 'رأس السنة'),
    ];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        backgroundColor: T.walnut,
        body: Center(
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final (id, label) in variants)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: T.ink,
                        borderRadius: BorderRadius.circular(28)),
                    child: LogoMark(size: 64, variant: id),
                  ),
                  const SizedBox(height: 10),
                  Text(label, style: T.s(14, FontWeight.w700, T.ink)),
                ]),
              ),
          ]),
        ),
      ),
    ));
    await tester.pump(const Duration(seconds: 2));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('../screenshots/logo-variants.png'));
  });

  testWidgets('mobile golden 390x844 English', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final c = await tester.runAsync(seeded);
    addTearDown(() => c!.store.db.close());
    await tester.runAsync(() => c!.setArabic(false));
    await tester.pumpWidget(StoreApp(controller: c!));
    await tester.pump(const Duration(seconds: 2));
    await expectLater(find.byType(StoreApp),
        matchesGoldenFile('../screenshots/mobile-en.png'));
  });

  for (final (label, file) in [
    ('بيع', 'sell-ar'),
    ('الآجل', 'credit-ar'),
    ('التقارير', 'reports-ar'),
  ]) {
    testWidgets('mobile $file Arabic', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final c = await tester.runAsync(seeded);
      addTearDown(() => c!.store.db.close());
      await tester.pumpWidget(StoreApp(controller: c!));
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.text(label));
      await tester.pump(const Duration(seconds: 2));
      await expectLater(find.byType(StoreApp),
          matchesGoldenFile('../screenshots/$file.png'));
    });
  }
}
