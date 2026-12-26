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
  Widget build(BuildContext context) => MaterialApp(
        title: 'Store',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          fontFamily: 'Manrope',
          scaffoldBackgroundColor: T.offWhite,
          colorScheme: ColorScheme.fromSeed(seedColor: T.mintDeep),
          useMaterial3: true,
        ),
        home: Shell(controller: controller),
      );
}

const sections = <(IconData, String)>[
  (Icons.home_outlined, 'Today'),
  (Icons.point_of_sale, 'Sell'),
  (Icons.inventory_2_outlined, 'Inventory'),
  (Icons.receipt_long_outlined, 'Credit'),
  (Icons.bar_chart, 'Reports'),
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
            _ => ReportsScreen(c: c),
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
          Text('Store', style: T.s(19, FontWeight.w800, T.ink)),
          const SizedBox(width: 34),
          for (var i = 0; i < sections.length; i++) ...[
            NavPill(
              icon: sections[i].$1,
              label: sections[i].$2,
              active: section == i,
              dark: false,
              onTap: () => setState(() => section = i),
            ),
            const SizedBox(width: 10),
          ],
          const Spacer(),
          if (c.demoData) const ChipOutline('Demo data'),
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
          Text('Owner', style: T.s(14.5, FontWeight.w700, T.ink)),
        ]),
      );

  Widget _mobileHeader(StoreController c) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
        child: Row(children: [
          const LogoMark(size: 30),
          const SizedBox(width: 9),
          Text('Store', style: T.s(19, FontWeight.w800, T.ink)),
          const Spacer(),
          if (c.demoData) const ChipOutline('Demo'),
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
        ]),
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
          for (var i = 0; i < sections.length; i++)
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
                          Icon(sections[i].$1,
                              size: 22,
                              color: section == i ? T.ink : Colors.white),
                          const SizedBox(height: 3),
                          Text(sections[i].$2,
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
