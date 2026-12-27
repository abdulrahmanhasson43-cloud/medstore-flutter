import 'package:flutter/material.dart';

import 'data/db.dart';
import 'screens/sections.dart';
import 'screens/today.dart';
import 'state/store_controller.dart';
import 'theme/tokens.dart';
import 'widgets/components.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await StoreDb.open();
  final controller = StoreController(store);
  await controller.refresh();
  runApp(StoreApp(controller: controller));
}

class StoreApp extends StatelessWidget {
  final StoreController controller;
  const StoreApp({super.key, required this.controller});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) => MaterialApp(
        title: 'Nuqta',
        locale: Locale(controller.ar ? 'ar' : 'en'),
        builder: (context, child) => Directionality(
          textDirection:
              controller.ar ? TextDirection.rtl : TextDirection.ltr,
          child: child!,
        ),
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          fontFamily: controller.ar ? 'Cairo' : 'Manrope',
          scaffoldBackgroundColor: T.walnut,
          brightness: Brightness.dark,
          colorScheme: const ColorScheme.dark(
            primary: T.cream,
            onPrimary: T.walnut,
            secondary: T.bark,
            onSecondary: T.cream,
            surface: T.walnut,
            onSurface: T.cream,
            error: T.ember,
          ),
          useMaterial3: true,
          // No shadow elevation anywhere: depth is walnut -> bark only.
          cardTheme: const CardThemeData(
            color: T.bark,
            elevation: 0,
            margin: EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
              side: BorderSide(color: T.cork),
            ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: T.bark,
              foregroundColor: T.cream,
              side: const BorderSide(color: T.cork),
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(36)),
              textStyle: T.s(14, FontWeight.w500, T.cream),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: T.cream,
              side: const BorderSide(color: T.cream),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22.5)),
              textStyle: T.s(14, FontWeight.w500, T.cream),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: T.cream,
              textStyle: T.s(14, FontWeight.w500, T.cream),
            ),
          ),
          chipTheme: ChipThemeData(
            backgroundColor: Colors.transparent,
            selectedColor: T.bark,
            side: const BorderSide(color: T.cream),
            labelStyle: T.s(13, FontWeight.w500, T.cream),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22.5)),
          ),
          dialogTheme: const DialogThemeData(
            backgroundColor: T.walnut,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
              side: BorderSide(color: T.cork),
            ),
          ),
          switchTheme: SwitchThemeData(
            trackOutlineColor:
                const WidgetStatePropertyAll(Colors.transparent),
            thumbColor: WidgetStateProperty.resolveWith(
                (s) => s.contains(WidgetState.selected) ? T.cream : T.driftwood),
            trackColor: WidgetStateProperty.resolveWith(
                (s) => s.contains(WidgetState.selected) ? T.bark : T.cork),
          ),
          dividerTheme: const DividerThemeData(color: T.cork, thickness: 1),
          iconTheme: const IconThemeData(color: T.cream),
          listTileTheme: const ListTileThemeData(
            iconColor: T.cream,
            textColor: T.cream,
          ),
        ),
        home: Shell(controller: controller),
        ),
      );
}

const sectionIcons = <IconData>[
  Icons.home_outlined,
  Icons.point_of_sale,
  Icons.inventory_2_outlined,
  Icons.receipt_long_outlined,
  Icons.bar_chart,
];

List<String> sectionLabels(StoreController c) => [
      c.t('TODAY', 'اليوم'),
      c.t('SELL', 'بيع'),
      c.t('INVENTORY', 'المخزون'),
      c.t('CREDIT', 'الآجل'),
      c.t('REPORTS', 'التقارير'),
    ];

class Shell extends StatefulWidget {
  final StoreController controller;
  const Shell({super.key, required this.controller});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int section = 0;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        if (c.loading || c.dashboard == null) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        return LayoutBuilder(builder: (context, constraints) {
          final desktop = constraints.maxWidth >= 900;
          final body = switch (section) {
            0 => TodayScreen(
                c: c,
                desktop: desktop,
                go: (s) => setState(() => section = s)),
            1 => SellScreen(c: c, desktop: desktop),
            2 => InventoryScreen(c: c, desktop: desktop),
            3 => CreditScreen(c: c),
            4 => ReportsScreen(c: c),
            _ => SettingsScreen(c: c),
          };
          return Scaffold(
            backgroundColor: T.walnut,
            body: SafeArea(
              child: desktop
                  ? Center(
                      child: Container(
                        constraints: const BoxConstraints(
                            maxWidth: 1380, maxHeight: 1020),
                        child: Column(children: [
                          _desktopHeader(c),
                          Expanded(child: body),
                        ]),
                      ),
                    )
                  : Column(children: [
                      _mobileHeader(c),
                      Expanded(child: body),
                      _mobileBar(),
                    ]),
            ),
          );
        });
      },
    );
  }

  Widget _desktopHeader(StoreController c) => Padding(
        padding: const EdgeInsets.fromLTRB(28, 20, 28, 16),
        child: Row(children: [
          const LogoMark(size: 32),
          const SizedBox(width: 10),
          Text(c.t('NUQTA', 'نُقطة'), style: T.s(14, FontWeight.w500, T.cream)),
          const SizedBox(width: 34),
          for (var i = 0; i < sectionIcons.length; i++) ...[
            NavPill(
              icon: sectionIcons[i],
              label: sectionLabels(c)[i],
              active: section == i,
              dark: false,
              onTap: () => setState(() => section = i),
            ),
            const SizedBox(width: 10),
          ],
          const Spacer(),
          if (c.demoData) ChipOutline(c.t('Demo data', 'بيانات تجريبية')),
          const SizedBox(width: 10),
          _langPill(c),
          const SizedBox(width: 12),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: T.cream),
                color: Colors.transparent),
            child: const Icon(Icons.notifications_none,
                size: 21, color: T.cream),
          ),
          const SizedBox(width: 12),
          _gear(c),
          const SizedBox(width: 12),
          Text(c.t('OWNER', 'المالك'), style: T.s(12, FontWeight.w500, T.cream)),
        ]),
      );

  Widget _mobileHeader(StoreController c) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
        child: Row(children: [
          const LogoMark(size: 30),
          const SizedBox(width: 9),
          Text(c.t('NUQTA', 'نُقطة'), style: T.s(14, FontWeight.w500, T.cream)),
          const Spacer(),
          if (c.demoData) ChipOutline(c.t('Demo', 'تجريبي')),
          const SizedBox(width: 8),
          _langPill(c),
          const SizedBox(width: 10),
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: T.cream),
                color: Colors.transparent),
            child: const Icon(Icons.notifications_none,
                size: 20, color: T.cream),
          ),
          const SizedBox(width: 8),
          _gear(c),
        ]),
      );

  Widget _gear(StoreController c) => Material(
        color: section == 5 ? T.bark : Colors.transparent,
        shape: const CircleBorder(side: BorderSide(color: T.cream)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => setState(() => section = 5),
          child: const SizedBox(
            width: 42,
            height: 42,
            child: Icon(Icons.settings_outlined, size: 20, color: T.cream),
          ),
        ),
      );

  Widget _langPill(StoreController c) => Material(
        color: Colors.transparent,
        shape: const StadiumBorder(side: BorderSide(color: T.cream)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => c.setArabic(!c.ar),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(c.ar ? 'EN' : 'عربي',
                style: T.s(12.5, FontWeight.w500, T.cream)),
          ),
        ),
      );

  Widget _mobileBar() => Container(
        decoration: const BoxDecoration(
          color: T.walnut,
          border: Border(top: BorderSide(color: T.cork)),
        ),
        padding: const EdgeInsets.fromLTRB(6, 8, 6, 10),
        child: Row(children: [
          for (var i = 0; i < sectionIcons.length; i++)
            Expanded(
              child: InkWell(
                onTap: () => setState(() => section = i),
                child: SizedBox(
                  height: 52,
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(sectionIcons[i],
                            size: 21,
                            color: section == i ? T.cream : T.driftwood),
                        const SizedBox(height: 4),
                        Text(sectionLabels(widget.controller)[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: T.s(10, FontWeight.w500,
                                section == i ? T.cream : T.driftwood)),
                        const SizedBox(height: 3),
                        // Active nav: dashed underline, per the files.
                        CustomPaint(
                          size: const Size(26, 1),
                          painter: _DashedLine(
                              section == i ? T.cream : Colors.transparent),
                        ),
                      ]),
                ),
              ),
            ),
        ]),
      );
}

class _DashedLine extends CustomPainter {
  final Color color;
  const _DashedLine(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, 0), Offset(x + 3.5, 0), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedLine old) => old.color != color;
}
