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
          scaffoldBackgroundColor: T.offWhite,
          colorScheme: ColorScheme.fromSeed(seedColor: T.mintDeep),
          useMaterial3: true,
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
      c.t('Today', 'اليوم'),
      c.t('Sell', 'بيع'),
      c.t('Inventory', 'المخزون'),
      c.t('Credit', 'الآجل'),
      c.t('Reports', 'التقارير'),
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
            backgroundColor: desktop ? T.backdrop : T.offWhite,
            body: SafeArea(
              child: desktop
                  ? Center(
                      child: Container(
                        margin: const EdgeInsets.all(28),
                        constraints: const BoxConstraints(
                            maxWidth: 1380, maxHeight: 1020),
                        decoration: BoxDecoration(
                          color: T.offWhite,
                          borderRadius: BorderRadius.circular(T.rShell),
                          border: Border.all(color: T.ink, width: 2.5),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(T.rShell),
                          child: Column(children: [
                            _desktopHeader(c),
                            Expanded(child: body),
                          ]),
                        ),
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
          Text(c.t('Nuqta', 'نُقطة'), style: T.s(19, FontWeight.w800, T.ink)),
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
                border: Border.all(color: T.line),
                color: Colors.white),
            child:
                const Icon(Icons.notifications_none, size: 21, color: T.ink),
          ),
          const SizedBox(width: 12),
          _gear(c),
          const SizedBox(width: 12),
          Text(c.t('Owner', 'المالك'), style: T.s(14.5, FontWeight.w700, T.ink)),
        ]),
      );

  Widget _mobileHeader(StoreController c) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
        child: Row(children: [
          const LogoMark(size: 30),
          const SizedBox(width: 9),
          Text(c.t('Nuqta', 'نُقطة'), style: T.s(19, FontWeight.w800, T.ink)),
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
                border: Border.all(color: T.line),
                color: Colors.white),
            child:
                const Icon(Icons.notifications_none, size: 20, color: T.ink),
          ),
          const SizedBox(width: 8),
          _gear(c),
        ]),
      );

  Widget _gear(StoreController c) => Material(
        color: section == 5 ? T.yellow : Colors.white,
        shape: CircleBorder(side: BorderSide(color: T.line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => setState(() => section = 5),
          child: const SizedBox(
            width: 42,
            height: 42,
            child: Icon(Icons.settings_outlined, size: 20, color: T.ink),
          ),
        ),
      );

  Widget _langPill(StoreController c) => Material(
        color: T.ink,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => c.setArabic(!c.ar),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(c.ar ? 'EN' : 'عربي',
                style: T.s(12.5, FontWeight.w800, T.yellow)),
          ),
        ),
      );

  Widget _mobileBar() => Container(
        margin: const EdgeInsets.fromLTRB(14, 6, 14, 14),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: T.ink,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
                color: T.ink.withValues(alpha: .25),
                blurRadius: 18,
                offset: const Offset(0, 8)),
          ],
        ),
        child: Row(children: [
          for (var i = 0; i < sectionIcons.length; i++)
            Expanded(
              child: Material(
                color: section == i ? T.yellow : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => setState(() => section = i),
                  child: SizedBox(
                    height: 56,
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(sectionIcons[i],
                              size: 22,
                              color: section == i ? T.ink : Colors.white),
                          const SizedBox(height: 3),
                          Text(sectionLabels(widget.controller)[i],
                              style: T.s(10.5, FontWeight.w700,
                                  section == i ? T.ink : Colors.white)),
                        ]),
                  ),
                ),
              ),
            ),
        ]),
      );
}
