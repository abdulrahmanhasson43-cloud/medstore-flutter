import 'package:flutter/material.dart';

import '../data/db.dart';
import '../l10n.dart';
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

  String _payLabel(SaleRow s) => s.payments.isEmpty
      ? Pay.label(s.method, c.ar)
      : s.payments.map((x) => Pay.label(x.method, c.ar)).join(' + ');

  String _saleTitle(SaleRow s) {
    final credit = s.payments.any((x) => x.method == Pay.credit);
    if (credit && (s.customerName ?? '').isNotEmpty) {
      return c.t('Credit — ${s.customerName}', 'آجل — ${s.customerName}');
    }
    return c.t('Sale #${s.id}', 'فاتورة #${s.id}');
  }

  Widget _alertStrip(BuildContext context, Dashboard d) {
    if (d.lowStock.isEmpty) return const SizedBox.shrink();
    final first = d.lowStock.first;
    return Material(
      color: T.pink,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => go(2),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                desktop
                    ? c.t('Needs action: ${d.lowStock.length} low on stock — ${first.name} only ${first.stock} left (shelf ${first.shelf ?? '-'})',
                        'محتاج إجراء: ${d.lowStock.length} قرب يخلص — ${first.name} فاضل ${first.stock} (رف ${first.shelf ?? '-'})')
                    : c.t('${d.lowStock.length} low on stock — ${first.name} ${first.stock} left', '${d.lowStock.length} قرب يخلص — ${first.name} فاضل ${first.stock}'),
                style: T.s(13.5, FontWeight.w700, Colors.white),
              ),
            ),
            Text(c.t('Order', 'اطلب'), style: T.s(13.5, FontWeight.w800, Colors.white)),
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
            Text(c.t('Sales today', 'مبيعات النهاردة'), style: T.s(15, FontWeight.w600, T.ink)),
            const Spacer(),
            ChipOutline(egp(d.monthSales)),
          ]),
          const SizedBox(height: 6),
          AnimatedEgp(d.todaySales, style: T.s(compact ? 29 : 34, FontWeight.w800, T.ink)),
          const SizedBox(height: 8),
          LineWave(height: waveHeight),
          const SizedBox(height: 10),
          Row(children: [
            ChipOutline(c.t('Month so far', 'الشهر لحد دلوقتي')),
            const SizedBox(width: 10),
            Text(c.t('goal ${egp(d.monthGoal)}', 'الهدف ${egp(d.monthGoal)}'),
                style: T.s(12, FontWeight.w600, T.ink)),
          ]),
        ]),
      );

  Widget _goalCard(Dashboard d) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: T.yellow, borderRadius: BorderRadius.circular(T.rCard)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(c.t('Month goal', 'هدف الشهر'), style: T.s(14, FontWeight.w600, T.ink)),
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
            alignment: AlignmentDirectional.centerStart,
            child: Text(c.t('${egp(d.monthSales)} of ${egp(d.monthGoal)}', '${egp(d.monthSales)} من ${egp(d.monthGoal)}'),
                style: T.s(12, FontWeight.w600, T.ink), maxLines: 1),
          ),
        ]),
      );

  Widget _flowCard(String label, int amount, Color amountColor,
          {required bool dark}) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
            color: dark ? T.cardDark : T.ink,
            borderRadius: BorderRadius.circular(999)),
        child: Row(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
                color: amountColor.withValues(alpha: .16),
                shape: BoxShape.circle),
            child: Icon(
                amount >= 0
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                size: 18,
                color: amountColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: T.s(12, FontWeight.w600, T.greyText),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: AnimatedEgp(amount,
                        style: T.s(19, FontWeight.w800, amountColor)),
                  ),
                ]),
          ),
        ]),
      );

  /// Week, divided differently (measured spec in WEEK-SPEC.md): the old
  /// full-width 276-tall stacked-bar box dominated the screen with dead
  /// tracks. Now: header + week total, three oval summary pills with the
  /// amounts, then a compact 7-day strip of mini bars. Height 196 mobile.
  Widget _budgetCard(Dashboard d, {bool compact = false}) {
    final paid = d.week.fold(0, (a, x) => a + x.cash);
    final credit = d.week.fold(0, (a, x) => a + x.credit);
    final exp = d.week.fold(0, (a, x) => a + x.expenses);
    final maxTotal = d.week.map((x) => x.total).fold(1, (a, b) => a > b ? a : b);
    final today = DateTime.now();
    const en = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const ar = ['اثن', 'ثلا', 'أرب', 'خمي', 'جمع', 'سبت', 'أحد'];
    Widget pill(String label, int amount, Color color) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
                gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF232939), T.cardDark]),
                border: Border.all(color: Colors.white.withValues(alpha: .07)),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: .45),
                      blurRadius: 10,
                      offset: const Offset(0, 5)),
                ],
                borderRadius: BorderRadius.circular(999)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                    width: 8,
                    height: 8,
                    decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: T.s(11, FontWeight.w600, T.greyText)),
                ),
              ]),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(egp(amount),
                    maxLines: 1, style: T.s(14.5, FontWeight.w800, color)),
              ),
            ]),
          ),
        );
    return Container(
      padding: EdgeInsets.all(compact ? 14 : 18),
      decoration: BoxDecoration(
          color: T.panel, borderRadius: BorderRadius.circular(34)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 10),
            child: Text(c.t('Week', 'الأسبوع'),
                style: T.s(16, FontWeight.w800, Colors.white)),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
                border: Border.all(color: Colors.white24),
                borderRadius: BorderRadius.circular(999)),
            child: Text(egp(paid + credit),
                style: T.s(12, FontWeight.w700, Colors.white)),
          ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          pill(c.t('Paid', 'مدفوع'), paid, T.mint),
          const SizedBox(width: 8),
          pill(c.t('Credit', 'آجل'), credit, T.yellow),
          const SizedBox(width: 8),
          pill(c.t('Expenses', 'مصروفات'), exp, T.pink),
        ]),
        const SizedBox(height: 14),
        Expanded(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (context, grow, _) => Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final day in d.week)
                  Expanded(
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          SizedBox(
                            height: 44,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: _miniBar(day, maxTotal, grow),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            (c.ar ? ar : en)[day.day.weekday - 1],
                            maxLines: 1,
                            style: T.s(
                                10.5,
                                _isToday(day.day, today)
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                _isToday(day.day, today)
                                    ? T.yellow
                                    : T.greyText),
                          ),
                        ]),
                  ),
              ],
            ),
          ),
        ),
      ]),
    );
  }

  bool _isToday(DateTime d, DateTime t) =>
      d.year == t.year && d.month == t.month && d.day == t.day;

  Widget _miniBar(DayBar day, int maxTotal, double grow) {
    if (day.total == 0) {
      return Container(
        width: 16,
        height: 6,
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(999)),
      );
    }
    final h = (44 * day.total / maxTotal * grow).clamp(8.0, 44.0);
    final parts = <(int, Color)>[
      if (day.expenses > 0) (day.expenses, T.pink),
      if (day.credit > 0) (day.credit, T.yellow),
      if (day.cash > 0) (day.cash, T.mint),
    ];
    // 3D depth: a darker side face peeking behind the bar + soft shadow,
    // so each mini bar reads as a rounded solid, not a flat stripe.
    return Stack(clipBehavior: Clip.none, children: [
      Positioned(
        left: 4,
        top: 3,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            width: 16,
            height: h,
            child: Column(children: [
              for (final (v, color) in parts)
                Expanded(
                    flex: v,
                    child: Container(
                        color: Color.lerp(color, Colors.black, .45))),
            ]),
          ),
        ),
      ),
      Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: .4),
                blurRadius: 6,
                offset: const Offset(0, 4)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            width: 16,
            height: h,
            child: Column(children: [
              for (final (v, color) in parts)
                Expanded(
                    flex: v,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            Color.lerp(color, Colors.white, .28)!,
                            color,
                            Color.lerp(color, Colors.black, .18)!,
                          ],
                        ),
                      ),
                    )),
            ]),
          ),
        ),
      ),
    ]);
  }

  Widget _lastSales(Dashboard d) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(T.rCard),
            border: Border.all(color: T.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 10),
              child: Text(c.t('Latest invoices', 'آخر فواتير'),
                  style: T.s(16, FontWeight.w800, T.ink)),
            ),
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
                  child: Text(c.t('View all', 'عرض الكل'),
                      style: T.s(12, FontWeight.w700, Colors.white)),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          if (d.lastSales.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Text(c.t('No sales yet — sell your first item.', 'لسه مفيش مبيعات — بِع أول منتج.'),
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
                      color: !s.payments.any((x) => x.method == Pay.credit)
                          ? const Color(0xFFDFF7EE)
                          : const Color(0xFFFCE7F1),
                      borderRadius: BorderRadius.circular(12)),
                  child: Icon(
                      !s.payments.any((x) => x.method == Pay.credit)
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
                            _saleTitle(s),
                            style: T.s(14, FontWeight.w700, T.ink)),
                        Text('${s.items} ${c.t('items', 'منتج')} · ${_payLabel(s)}',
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
            Text(c.t('Decision of the day', 'قرار النهاردة'),
                style: T.s(13, FontWeight.w700, T.mint)),
          ]),
          const SizedBox(height: 10),
          Text(c.ar ? d.decisionTitleAr : d.decisionTitle,
              style: T.s(19, FontWeight.w800, Colors.white)),
          const SizedBox(height: 6),
          Text(c.ar ? d.decisionBodyAr : d.decisionBody,
              style: T.s(13, FontWeight.w500, const Color(0xFFC9CDD6), h: 1.45)),
          const Spacer(),
          Text(c.t('Calculated from profit, speed and tied money — not a chatbot.', 'محسوب من الربح والسرعة والفلوس المربوطة — مش شات بوت.'),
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
                              c.t('Income this month', 'دخل الشهر'), d.monthSales, T.mint,
                              dark: true)),
                      const SizedBox(height: 14),
                      Expanded(
                          flex: 30,
                          child: _flowCard(c.t('Expenses this month', 'مصروفات الشهر'),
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
                      Text(c.t('Credit outside', 'آجل بره'),
                          style: T.s(16, FontWeight.w800, T.ink)),
                      const SizedBox(height: 12),
                      AnimatedEgp(d.creditOutstanding,
                          style: T.s(30, FontWeight.w800, T.ink)),
                      const SizedBox(height: 8),
                      Text(
                          c.t('${c.customers.where((x) => x.balance > 0).length} customers owe you money.', '${c.customers.where((x) => x.balance > 0).length} عميل عليهم فلوس.'),
                          style: T.s(13, FontWeight.w600, T.greyText)),
                      const Spacer(),
                      FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: T.ink,
                            minimumSize: const Size.fromHeight(50),
                            shape: const StadiumBorder()),
                        onPressed: () => go(3),
                        child: Text(c.t('Open credit', 'افتح الآجل')),
                      ),
                    ]),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  /// Mobile: one off-white background, natural scroll, thumb-first order,
  /// gentle staggered entrance. Week gets a real fixed height so its bars
  /// and legend always live inside the frame.
  Widget _mobile(BuildContext context, Dashboard d) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
      child: Column(children: [
        if (d.lowStock.isNotEmpty) ...[
          RiseIn(index: 0, child: _alertStrip(context, d)),
          const SizedBox(height: 12),
        ],
        RiseIn(
            index: 1,
            child: _salesCard(d, waveHeight: 34, compact: true)),
        const SizedBox(height: 12),
        RiseIn(
          index: 2,
          child: SizedBox(
            height: 132,
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(flex: 52, child: _goalCard(d)),
              const SizedBox(width: 10),
              Expanded(
                flex: 48,
                child: Column(children: [
                  Expanded(
                      child: _flowCard(c.t('Income', 'الدخل'), d.monthSales,
                          T.mint,
                          dark: false)),
                  const SizedBox(height: 10),
                  Expanded(
                      child: _flowCard(c.t('Expenses', 'المصروفات'),
                          -d.monthExpenses, T.pink,
                          dark: false)),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        RiseIn(
            index: 3,
            child: SizedBox(height: 202, child: _budgetCard(d, compact: true))),
        const SizedBox(height: 14),
        RiseIn(
          index: 4,
          child: Column(children: [
            Row(children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 10),
                child: Text(c.t('Latest invoices', 'آخر فواتير'),
                    style: T.s(15.5, FontWeight.w800, T.ink)),
              ),
              const Spacer(),
              TextButton(
                  onPressed: () => go(4),
                  child: Text(c.t('View all', 'عرض الكل'),
                      style: T.s(13, FontWeight.w700, T.ink))),
            ]),
            for (final s in d.lastSales.take(4))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                        color: !s.payments
                                .any((x) => x.method == Pay.credit)
                            ? const Color(0xFFDFF7EE)
                            : const Color(0xFFFCE7F1),
                        borderRadius: BorderRadius.circular(999)),
                    child: Icon(
                        !s.payments.any((x) => x.method == Pay.credit)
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
                          Text(_saleTitle(s),
                              style: T.s(13.5, FontWeight.w700, T.ink)),
                          Text(
                              '${s.items} ${c.t('items', 'منتج')} · ${_payLabel(s)}',
                              style: T.s(11.5, FontWeight.w500, T.greyText)),
                        ]),
                  ),
                  Text(egp(s.total),
                      style: T.s(13.5, FontWeight.w800, T.ink)),
                ]),
              ),
          ]),
        ),
        const SizedBox(height: 14),
        RiseIn(
            index: 5,
            child: SizedBox(height: 178, child: _decisionCard(d))),
      ]),
    );
  }
}
