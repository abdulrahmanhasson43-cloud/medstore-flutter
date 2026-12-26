import 'package:flutter/material.dart';

import '../data/db.dart';
import '../state/store_controller.dart';
import '../theme/tokens.dart';
import '../widgets/components.dart';

class TodayScreen extends StatelessWidget {
  final StoreController c;
  final bool desktop;
  final void Function(int section) go;
  const TodayScreen(
      {super.key, required this.c, required this.desktop, required this.go});

  @override
  Widget build(BuildContext context) {
    final d = c.dashboard!;
    return desktop ? _desktop(context, d) : _mobile(context, d);
  }

  Widget _alertStrip(BuildContext context, Dashboard d, {bool dark = false}) {
    if (d.lowStock.isEmpty) return const SizedBox.shrink();
    final first = d.lowStock.first;
    return Material(
      color: T.pink,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => go(2),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                desktop
                    ? 'Needs action: ${d.lowStock.length} low on stock — '
                        '${first.name} only ${first.stock} left (shelf ${first.shelf ?? '-'})'
                    : '${d.lowStock.length} low on stock — ${first.name} ${first.stock} left',
                style: T.s(13.5, FontWeight.w700, Colors.white),
              ),
            ),
            Text('Order', style: T.s(13.5, FontWeight.w800, Colors.white)),
            const Icon(Icons.chevron_right, color: Colors.white, size: 18),
          ]),
        ),
      ),
    );
  }

  Widget _salesCard(Dashboard d, {double waveHeight = 92, bool compact = false}) => Container(
        padding: EdgeInsets.all(compact ? 15 : 20),
        decoration: BoxDecoration(
            color: T.yellow, borderRadius: BorderRadius.circular(T.rCard)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('Sales today', style: T.s(15, FontWeight.w600, T.ink)),
            const Spacer(),
            ChipOutline(egp(d.monthSales)),
          ]),
          const SizedBox(height: 6),
          Text(egp(d.todaySales), style: T.s(compact ? 29 : 34, FontWeight.w800, T.ink)),
          const SizedBox(height: 8),
          LineWave(height: waveHeight),
          const SizedBox(height: 10),
          Row(children: [
            const ChipOutline('Month so far'),
            const SizedBox(width: 10),
            Text('goal ${egp(d.monthGoal)}',
                style: T.s(12, FontWeight.w600, T.ink)),
          ]),
        ]),
      );

  Widget _goalCard(Dashboard d) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: T.yellow, borderRadius: BorderRadius.circular(T.rCard)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Month goal', style: T.s(14, FontWeight.w600, T.ink)),
          const SizedBox(height: 4),
          Row(children: [
            Text('${(d.goalProgress * 100).round()}%',
                style: T.s(26, FontWeight.w800, T.ink)),
            const SizedBox(width: 14),
            Expanded(child: HatchedBar(progress: d.goalProgress, height: 20)),
          ]),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text('${egp(d.monthSales)} of ${egp(d.monthGoal)}',
                style: T.s(12, FontWeight.w600, T.ink), maxLines: 1),
          ),
        ]),
      );

  Widget _flowCard(String label, int amount, Color amountColor,
          {required bool dark}) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
            color: dark ? T.cardDark : T.ink,
            borderRadius: BorderRadius.circular(T.rCard)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: T.s(12.5, FontWeight.w600, T.greyText)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(egp(amount),
                style: T.s(20, FontWeight.w800, amountColor), maxLines: 1),
          ),
        ]),
      );

  Widget _budgetCard(Dashboard d, {bool compact = false}) => Container(
        padding: EdgeInsets.all(compact ? 13 : 18),
        decoration: BoxDecoration(
            color: T.panel, borderRadius: BorderRadius.circular(T.rCard)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('Week', style: T.s(17, FontWeight.w800, Colors.white)),
            const SizedBox(width: 8),
            Text('cash / credit / expenses',
                style: T.s(12, FontWeight.w500, T.greyText)),
          ]),
          const SizedBox(height: 12),
          Expanded(child: StackedBars(days: d.week, compact: compact)),
          const SizedBox(height: 10),
          Wrap(spacing: 16, runSpacing: 6, children: const [
            LegendDot(T.mintPale, 'Cash'),
            LegendDot(Color(0xFFC7D2E0), 'Credit'),
            LegendDot(T.mint, 'Expenses'),
          ]),
        ]),
      );

  Widget _lastSales(Dashboard d) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(T.rCard),
            border: Border.all(color: T.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('Latest invoices',
                style: T.s(16, FontWeight.w800, T.ink)),
            const Spacer(),
            Material(
              color: T.ink,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => go(4),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Text('View all',
                      style: T.s(12, FontWeight.w700, Colors.white)),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          if (d.lastSales.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Text('No sales yet — sell your first item.',
                  style: T.s(13.5, FontWeight.w600, T.greyText)),
            ),
          for (final s in d.lastSales.take(4))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                      color: s.method == 'cash'
                          ? const Color(0xFFDFF7EE)
                          : const Color(0xFFFCE7F1),
                      borderRadius: BorderRadius.circular(12)),
                  child: Icon(
                      s.method == 'cash'
                          ? Icons.payments_outlined
                          : Icons.receipt_long_outlined,
                      size: 20,
                      color: T.ink),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            s.method == 'cash'
                                ? 'Cash sale #${s.id}'
                                : 'Credit — ${s.customerName ?? ''}',
                            style: T.s(14, FontWeight.w700, T.ink)),
                        Text('${s.items} items',
                            style: T.s(12, FontWeight.w500, T.greyText)),
                      ]),
                ),
                Text(egp(s.total), style: T.s(14, FontWeight.w800, T.ink)),
              ]),
            ),
        ]),
      );

  Widget _decisionCard(Dashboard d) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: T.ink, borderRadius: BorderRadius.circular(T.rCard)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.calculate_outlined, color: T.mint, size: 19),
            const SizedBox(width: 8),
            Text('Decision of the day',
                style: T.s(13, FontWeight.w700, T.mint)),
          ]),
          const SizedBox(height: 10),
          Text(d.decisionTitle,
              style: T.s(19, FontWeight.w800, Colors.white)),
          const SizedBox(height: 6),
          Text(d.decisionBody,
              style: T.s(13, FontWeight.w500, const Color(0xFFC9CDD6), h: 1.45)),
          const Spacer(),
          Text('Calculated from profit, speed and tied money — not a chatbot.',
              style: T.s(11, FontWeight.w500, T.greyText)),
        ]),
      );

  Widget _desktop(BuildContext context, Dashboard d) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
      child: Column(children: [
        if (d.lowStock.isNotEmpty) ...[
          _alertStrip(context, d),
          const SizedBox(height: 14),
        ],
        Expanded(
          flex: 58,
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
                color: T.panel, borderRadius: BorderRadius.circular(T.rPanel)),
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 27, child: _salesCard(d)),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 24,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Expanded(flex: 40, child: _goalCard(d)),
                      const SizedBox(height: 14),
                      Expanded(
                          flex: 30,
                          child: _flowCard(
                              'Income this month', d.monthSales, T.mint,
                              dark: true)),
                      const SizedBox(height: 14),
                      Expanded(
                          flex: 30,
                          child: _flowCard('Expenses this month',
                              -d.monthExpenses, T.pink,
                              dark: true)),
                    ]),
                  ),
                  const SizedBox(width: 16),
                  Expanded(flex: 49, child: _budgetCard(d)),
                ]),
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          flex: 42,
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(flex: 40, child: _lastSales(d)),
            const SizedBox(width: 16),
            Expanded(flex: 30, child: _decisionCard(d)),
            const SizedBox(width: 16),
            Expanded(
              flex: 30,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(T.rCard),
                    border: Border.all(color: T.line)),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Credit outside',
                          style: T.s(16, FontWeight.w800, T.ink)),
                      const SizedBox(height: 12),
                      Text(egp(d.creditOutstanding),
                          style: T.s(30, FontWeight.w800, T.ink)),
                      const SizedBox(height: 8),
                      Text(
                          '${c.customers.where((x) => x.balance > 0).length} customers owe you money.',
                          style: T.s(13, FontWeight.w600, T.greyText)),
                      const Spacer(),
                      FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: T.ink,
                            minimumSize: const Size.fromHeight(50),
                            shape: const StadiumBorder()),
                        onPressed: () => go(3),
                        child: const Text('Open credit'),
                      ),
                    ]),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  /// Mobile: one frame, one off-white background, thumb-first order.
  Widget _mobile(BuildContext context, Dashboard d) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Column(children: [
        if (d.lowStock.isNotEmpty) ...[
          _alertStrip(context, d),
          const SizedBox(height: 10),
        ],
        _salesCard(d, waveHeight: 28, compact: true),
        const SizedBox(height: 12),
        const SizedBox(height: 12),
        SizedBox(
          height: 124,
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(flex: 52, child: _goalCard(d)),
            const SizedBox(width: 10),
            Expanded(
              flex: 48,
              child: Column(children: [
                Expanded(
                    child: _flowCard('Income', d.monthSales, T.mint,
                        dark: false)),
                const SizedBox(height: 10),
                Expanded(
                    child: _flowCard('Expenses', -d.monthExpenses, T.pink,
                        dark: false)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Expanded(child: _budgetCard(d, compact: true)),
        const SizedBox(height: 12),
        Row(children: [
          Text('Latest invoices', style: T.s(15.5, FontWeight.w800, T.ink)),
          const Spacer(),
          TextButton(
              onPressed: () => go(4),
              child: Text('View all',
                  style: T.s(13, FontWeight.w700, T.ink))),
        ]),
        for (final s in d.lastSales.take(2))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                    color: s.method == 'cash'
                        ? const Color(0xFFDFF7EE)
                        : const Color(0xFFFCE7F1),
                    borderRadius: BorderRadius.circular(11)),
                child: Icon(
                    s.method == 'cash'
                        ? Icons.payments_outlined
                        : Icons.receipt_long_outlined,
                    size: 19,
                    color: T.ink),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          s.method == 'cash'
                              ? 'Cash sale #${s.id}'
                              : 'Credit — ${s.customerName ?? ''}',
                          style: T.s(13.5, FontWeight.w700, T.ink)),
                      Text('${s.items} items',
                          style: T.s(11.5, FontWeight.w500, T.greyText)),
                    ]),
              ),
              Text(egp(s.total), style: T.s(13.5, FontWeight.w800, T.ink)),
            ]),
          ),
      ]),
    );
  }
}
