import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../data/db.dart';
import '../l10n.dart';
import '../state/store_controller.dart';
import '../theme/tokens.dart';
import '../widgets/components.dart';

/// Input per the files: underline only, transparent fill, 1px cream
/// bottom border, radius 0 — no boxes, just a line.
InputDecoration fieldDeco(String label, {String? hint}) => InputDecoration(
      labelText: label,
      hintText: hint,
      filled: false,
      floatingLabelBehavior: FloatingLabelBehavior.never,
      labelStyle: T.s(14, FontWeight.w500, T.driftwood).copyWith(inherit: true),
      hintStyle: T.s(14, FontWeight.w400, T.driftwood).copyWith(inherit: true),
      contentPadding: const EdgeInsets.symmetric(horizontal: 2, vertical: 14),
      border: const UnderlineInputBorder(
          borderSide: BorderSide(color: T.cream)),
      enabledBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: T.cork)),
      focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: T.cream)),
    );

Future<void> guard(BuildContext context, Future<void> Function() fn,
    {String? ok}) async {
  try {
    await fn();
    if (ok != null && context.mounted) showStoreOk(context, ok);
  } catch (e) {
    if (context.mounted) showStoreError(context, e);
  }
}

Widget methodField(StoreController c, String value,
        ValueChanged<String> onChanged,
        {bool includeCredit = false}) =>
    PickerField<String>(
      label: c.t('Payment method', 'وسيلة الدفع'),
      valueLabel: Pay.label(value, c.ar),
      hint: c.t('Choose', 'اختر'),
      options: (includeCredit ? Pay.all : Pay.paid)
          .map((m) => (m, Pay.label(m, c.ar)))
          .toList(),
      onChanged: onChanged,
    );

// ---------------- Sell ----------------
class SellScreen extends StatefulWidget {
  final StoreController c;
  final bool desktop;
  const SellScreen({super.key, required this.c, required this.desktop});
  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> {
  final Map<int, int> cart = {};
  String query = '';
  List<Product>? results;
  final Set<String> methods = {Pay.cash};
  final Map<String, TextEditingController> partCtrls = {
    for (final m in Pay.all) m: TextEditingController()
  };
  int? customerId;

  int get partsSum => methods.length <= 1
      ? total
      : methods.fold(0, (a, m) => a + parseEgp(partCtrls[m]!.text));

  int get total {
    var t = 0;
    for (final e in cart.entries) {
      final pr = widget.c.products.where((x) => x.id == e.key);
      if (pr.isNotEmpty) t += pr.first.sellPrice * e.value;
    }
    return t;
  }

  Future<void> _search(String q) async {
    query = q;
    results = q.trim().isEmpty
        ? null
        : await widget.c.store.products(query: q);
    if (mounted) setState(() {});
  }

  Future<void> _checkout() async {
    await guard(context, () async {
      final parts = methods.length <= 1
          ? [PaymentPart(methods.first, total)]
          : methods
              .map((m) => PaymentPart(m, parseEgp(partCtrls[m]!.text)))
              .where((x) => x.amount > 0)
              .toList();
      await widget.c.store.sell(
        cart.entries.map((e) => SaleLine(e.key, e.value)).toList(),
        payments: parts,
        customerId: methods.contains(Pay.credit) ? customerId : null,
      );
      cart.clear();
      await widget.c.refresh();
      if (mounted) setState(() {});
    }, ok: widget.c.t('Sale saved — stock updated', 'اتحفظت الفاتورة — المخزون اتحدّث'));
  }

  @override
  Widget build(BuildContext context) {
    final shown = results ?? widget.c.products; // best sellers first
    final grid = GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: widget.desktop ? 4 : 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: widget.desktop ? 1.55 : 1.35,
      ),
      itemCount: shown.length,
      itemBuilder: (context, i) {
        final pr = shown[i];
        final inCart = cart[pr.id] ?? 0;
        return Material(
          color: T.bark,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: pr.stock == 0
                ? null
                : () => setState(() {
                      if (inCart < pr.stock) cart[pr.id] = inCart + 1;
                    }),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: T.line)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text(pr.name,
                              style: T.s(15, FontWeight.w800, T.ink),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis)),
                      if (inCart > 0)
                        CircleAvatar(
                            radius: 13,
                            backgroundColor: T.cream,
                            child: Text('$inCart',
                                style: T.s(12, FontWeight.w500, T.walnut))),
                    ]),
                    const SizedBox(height: 4),
                    Text(
                        widget.c.t(
                            'Shelf ${pr.shelf ?? '-'} · ${pr.stock} left${pr.discountPercent != null ? ' · -${pr.discountPercent}%' : ''}',
                            'رف ${pr.shelf ?? '-'} · فاضل ${pr.stock}${pr.discountPercent != null ? ' · -${pr.discountPercent}%' : ''}'),
                        style: T.s(12, FontWeight.w600,
                            pr.lowStock ? T.ember : T.driftwood)),
                    const Spacer(),
                    Row(children: [
                      if (pr.compareAtPrice != null) ...[
                        Text(egp(pr.compareAtPrice!),
                            style: T.s(12.5, FontWeight.w600, T.greyText)
                                .copyWith(
                                    decoration: TextDecoration.lineThrough)),
                        const SizedBox(width: 7),
                      ],
                      Text(egp(pr.sellPrice),
                          style: T.s(16, FontWeight.w800, T.ink)),
                      const Spacer(),
                      if (inCart > 0)
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () => setState(() {
                            if (inCart <= 1) {
                              cart.remove(pr.id);
                            } else {
                              cart[pr.id] = inCart - 1;
                            }
                          }),
                        ),
                    ]),
                  ]),
            ),
          ),
        );
      },
    );

    final checkout = Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
          color: T.walnut,
          border: Border(top: BorderSide(color: T.cork))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final m in [...widget.c.enabledMethods, Pay.credit])
            ChoiceChip(
              label: Text(Pay.label(m, widget.c.ar)),
              selected: methods.contains(m),
              selectedColor: T.bark,
              shape: const StadiumBorder(),
              onSelected: (sel) => setState(() {
                if (sel) {
                  methods.add(m);
                } else if (methods.length > 1) {
                  methods.remove(m);
                }
              }),
            ),
        ]),
        if (methods.length > 1) ...[
          const SizedBox(height: 10),
          Text(
              widget.c.t(
                  'Split payment — parts must add up to ${egp(total)} (entered ${egp(partsSum)})',
                  'دفع مقسم — الأجزاء لازم تكمل ${egp(total)} (المدخل ${egp(partsSum)})'),
              style: T.s(12.5, FontWeight.w700,
                  partsSum == total ? T.cream : T.ember)),
          const SizedBox(height: 8),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final m in methods)
              SizedBox(
                width: 150,
                child: TextField(
                  controller: partCtrls[m],
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: fieldDeco(Pay.label(m, widget.c.ar)),
                ),
              ),
          ]),
        ],
        if (methods.contains(Pay.credit)) ...[
          const SizedBox(height: 10),
          PickerField<int>(
            label: widget.c.t('Customer', 'العميل'),
            valueLabel: widget.c.customers
                .where((cu) => cu.id == customerId)
                .map((cu) => cu.name)
                .firstOrNull,
            hint: widget.c.t('Choose customer', 'اختر العميل'),
            options: widget.c.customers.map((cu) => (cu.id, cu.name)).toList(),
            onChanged: (v) => setState(() => customerId = v),
          ),
        ],
        const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: T.bark,
              minimumSize: const Size.fromHeight(60),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))),
          onPressed: cart.isEmpty ? null : _checkout,
          child: Text(
              cart.isEmpty
                  ? widget.c.t('Tap products to sell', 'دوس على المنتجات للبيع')
                  : widget.c.t(
                      'Charge ${egp(total)}  ·  ${cart.values.fold(0, (a, b) => a + b)} items',
                      'حصّل ${egp(total)}  ·  ${cart.values.fold(0, (a, b) => a + b)} منتج'),
              style: T.s(17, FontWeight.w500, T.cream)),
        ),
      ]),
    );

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: TextField(
          decoration: fieldDeco(widget.c.t('Search name, alternate name or barcode', 'ابحث بالاسم أو اسم بديل أو باركود'),
              hint: widget.c.t('Try "soft band"', 'جرّب «soft band»')),
          onChanged: _search,
        ),
      ),
      Expanded(child: grid),
      checkout,
    ]);
  }
}

// ---------------- Inventory ----------------
class InventoryScreen extends StatefulWidget {
  final StoreController c;
  final bool desktop;
  const InventoryScreen({super.key, required this.c, required this.desktop});
  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  bool showVault = false;
  int? orderSupplierId;
  final Map<int, int> orderQty = {};

  Future<void> _addProduct() async {
    final c = widget.c;
    final name = TextEditingController();
    final sell = TextEditingController();
    final buy = TextEditingController();
    final stock = TextEditingController();
    final barcode = TextEditingController();
    final alt = TextEditingController();
    final shelf = TextEditingController();
    final expiryDays = TextEditingController();
    var vault = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          backgroundColor: T.offWhite,
          title: Text(widget.c.t('Add product', 'إضافة منتج'), style: T.s(19, FontWeight.w800, T.ink)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: name, decoration: fieldDeco(c.t('Name *', 'الاسم *'))),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: TextField(
                        controller: sell,
                        keyboardType: TextInputType.number,
                        decoration: fieldDeco(widget.c.t('Sell price EGP *', 'سعر البيع ج.م *')))),
                const SizedBox(width: 10),
                Expanded(
                    child: TextField(
                        controller: buy,
                        keyboardType: TextInputType.number,
                        decoration: fieldDeco(widget.c.t('Buy price EGP', 'سعر الشراء ج.م')))),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: TextField(
                        controller: stock,
                        keyboardType: TextInputType.number,
                        decoration: fieldDeco(widget.c.t('Stock *', 'المخزون *')))),
                const SizedBox(width: 10),
                Expanded(
                    child: TextField(
                        controller: shelf,
                        decoration: fieldDeco(widget.c.t('Shelf (e.g. A1)', 'الرف (مثال A1)')))),
              ]),
              const SizedBox(height: 10),
              TextField(
                  controller: barcode, decoration: fieldDeco(widget.c.t('Barcode', 'باركود'))),
              const SizedBox(height: 10),
              TextField(
                  controller: alt,
                  decoration:
                      fieldDeco(widget.c.t('Alternate names, comma separated', 'أسماء بديلة، افصل بفاصلة'))),
              const SizedBox(height: 10),
              TextField(
                  controller: expiryDays,
                  keyboardType: TextInputType.number,
                  decoration: fieldDeco(
                      c.t('Expiry in days (optional)', 'الصلاحية بعد كام يوم (اختياري)'))),
              SwitchListTile(
                title: Text(widget.c.t('Vault product (hidden)', 'منتج خزنة (مخفي)')),
                value: vault,
                onChanged: (v) => setLocal(() => vault = v),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(c.t('Cancel', 'إلغاء'))),
            FilledButton(
                style: FilledButton.styleFrom(backgroundColor: T.bark, foregroundColor: T.cream),
                onPressed: () => Navigator.pop(context, true),
                child: Text(c.t('Save', 'حفظ'))),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    await guard(context, () async {
      await widget.c.store.addProduct(
        name: name.text,
        sellPrice: parseEgp(sell.text),
        purchasePrice: parseEgp(buy.text),
        stock: int.tryParse(stock.text.trim()) ?? -1,
        barcode: barcode.text,
        altNames: alt.text.split(','),
        shelf: shelf.text.trim().isEmpty ? null : shelf.text.trim(),
        vault: vault,
        expiry: int.tryParse(expiryDays.text.trim()) == null
            ? null
            : DateTime.now()
                .add(Duration(days: int.parse(expiryDays.text.trim()))),
      );
      await widget.c.refresh();
    }, ok: widget.c.t('Product added', 'اتضاف المنتج'));
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final low = c.dashboard?.lowStock ?? [];
    final list = showVault ? c.vaultProducts : c.products;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 20), children: [
      Row(children: [
        Expanded(
            child: Text(c.t('INVENTORY', 'المخزون'), style: T.s(22, FontWeight.w800, T.ink))),
        FilterChip(
          avatar: const Icon(Icons.lock_outline, size: 16),
          label: Text(c.t('Vault', 'الخزنة')),
          selected: showVault,
          selectedColor: T.bark,
          onSelected: (v) => setState(() => showVault = v),
        ),
        const SizedBox(width: 10),
        FilledButton.icon(
          style: FilledButton.styleFrom(
              backgroundColor: T.bark, shape: const StadiumBorder()),
          onPressed: _addProduct,
          icon: const Icon(Icons.add, size: 18),
          label: Text(c.t('Product', 'منتج')),
        ),
      ]),
      if (low.isNotEmpty && !showVault) ...[
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: T.bark, borderRadius: BorderRadius.circular(T.rCard), border: Border.all(color: T.cork)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.t('Low-stock strip — order list', 'شريط قرب النفاد — قائمة الطلب'),
                style: T.s(15, FontWeight.w500, T.cream)),
            const SizedBox(height: 4),
            Text(
                c.t('Fast movers warn at a quarter, slow movers at a half. '
                'Pick quantities and a supplier (chosen at order time).', 'السريع ينبه عند الربع والبطيء عند النص. اختر الكميات والمورد (بيتختار وقت الطلب).'),
                style: T.s(12.5, FontWeight.w500, T.driftwood)),
            const SizedBox(height: 12),
            for (final pr in low)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  Expanded(
                    child: Text(
                        c.t('${pr.name} — ${pr.stock} left, shelf ${pr.shelf ?? '-'}', '${pr.name} — فاضل ${pr.stock}، رف ${pr.shelf ?? '-'}'),
                        style: T.s(13.5, FontWeight.w700, T.cream)),
                  ),
                  IconButton(
                      icon: const Icon(Icons.remove, color: T.cream),
                      onPressed: () => setState(() {
                            final q = (orderQty[pr.id] ?? 20) - 5;
                            orderQty[pr.id] = q < 0 ? 0 : q;
                          })),
                  Text('${orderQty[pr.id] ?? 20}',
                      style: T.s(14, FontWeight.w500, T.cream)),
                  IconButton(
                      icon: const Icon(Icons.add, color: T.cream),
                      onPressed: () => setState(() =>
                          orderQty[pr.id] = (orderQty[pr.id] ?? 20) + 5)),
                ]),
              ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: PickerField<int>(
                  label: c.t('Supplier', 'المورد'),
                  valueLabel: c.suppliers
                      .where((x) => x.id == orderSupplierId)
                      .map((x) => x.name)
                      .firstOrNull,
                  hint: c.t('Choose supplier', 'اختر المورد'),
                  options: c.suppliers.map((x) => (x.id, x.name)).toList(),
                  onChanged: (v) => setState(() => orderSupplierId = v),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: T.walnut,
                    foregroundColor: T.cream,
                    side: const BorderSide(color: T.cream),
                    minimumSize: const Size(150, 54),
                    shape: const StadiumBorder()),
                onPressed: () => guard(context, () async {
                  if (orderSupplierId == null) {
                    throw StoreException(c.t('Choose a supplier first', 'اختر مورد الأول'));
                  }
                  final lines = low
                      .map((pr) =>
                          SaleLine(pr.id, orderQty[pr.id] ?? 20))
                      .where((l) => l.qty > 0)
                      .toList();
                  await c.store.placeOrder(orderSupplierId!, lines);
                  await c.refresh();
                }, ok: c.t('Order placed — on its way', 'اتعمل الطلب — في الطريق')),
                child: Text(c.t('Place order', 'اعمل طلب')),
              ),
            ]),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  foregroundColor: T.cream,
                  side: const BorderSide(color: T.cream),
                  minimumSize: const Size.fromHeight(50),
                  shape: const StadiumBorder()),
              onPressed: () async {
                final supplier = c.suppliers
                    .where((x) => x.id == orderSupplierId)
                    .firstOrNull;
                final lines = low
                    .map((pr) =>
                        '${pr.name} x ${orderQty[pr.id] ?? 20}')
                    .join('\n');
                final text = c.t(
                    'Hello ${supplier?.name ?? ''}, please prepare:\n$lines',
                    'أهلًا ${supplier?.name ?? ''}، جهّز من فضلك:\n$lines');
                await Clipboard.setData(ClipboardData(text: text));
                if (context.mounted) {
                  showStoreOk(
                      context,
                      c.t('Order copied — paste it in WhatsApp',
                          'اتنسخ الطلب — الصقه في واتساب'));
                }
              },
              icon: const Icon(Icons.chat_outlined, size: 18),
              label: Text(c.t('WhatsApp order', 'طلب واتساب')),
            ),
          ]),
        ),
      ],
      if ((c.dashboard?.expiring ?? []).isNotEmpty && !showVault) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
              color: T.bark,
              borderRadius: BorderRadius.circular(36), border: Border.all(color: T.cork)),
          child: Row(children: [
            const Icon(Icons.schedule, color: T.ink, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                  c.t(
                      'Expiring soon: ${c.dashboard!.expiring.map((pr) => '${pr.name} (${pr.expiryDaysLeft}d)').join(', ')}',
                      'صلاحية قربت: ${c.dashboard!.expiring.map((pr) => '${pr.name} (${pr.expiryDaysLeft} يوم)').join('، ')}'),
                  style: T.s(13, FontWeight.w700, T.ink)),
            ),
          ]),
        ),
      ],
      if (c.openOrders.isNotEmpty) ...[
        const SizedBox(height: 14),
        for (final o in c.openOrders)
          Card(
            color: T.bark,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: T.line)),
            child: ListTile(
              leading: const Icon(Icons.local_shipping_outlined),
              title: Text(c.t('Order #${o['id']} — ${o['supplier']}', 'طلب #${o['id']} — ${o['supplier']}'),
                  style: T.s(14.5, FontWeight.w800, T.ink)),
              subtitle: Text(
                  c.t('${o['items']} items · ${egp(o['total'] as int)} · on its way', '${o['items']} منتج · ${egp(o['total'] as int)} · في الطريق')),
              trailing: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: T.walnut, foregroundColor: T.cream, side: const BorderSide(color: T.cream)),
                onPressed: () => guard(context, () async {
                  await c.store.receiveOrder(o['id'] as int);
                  await c.refresh();
                }, ok: c.t('Received — stock increased', 'استلمت — المخزون زاد')),
                child: Text(c.t('Receive', 'استلام')),
              ),
            ),
          ),
      ],
      const SizedBox(height: 14),
      if (list.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 30),
          child: Center(
              child: Text(
                  showVault ? c.t('Vault is empty.', 'الخزنة فاضية.') : c.t('No products yet.', 'لسه مفيش منتجات.'),
                  style: T.s(14, FontWeight.w600, T.greyText))),
        ),
      for (final pr in list)
        Card(
          color: T.bark,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: T.line)),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: pr.lowStock
                  ? T.bark
                  : T.bark,
              child: Icon(
                  pr.vault ? Icons.lock_outline : Icons.inventory_2_outlined,
                  color: T.ink,
                  size: 20),
            ),
            title: Text(pr.name, style: T.s(15, FontWeight.w800, T.ink)),
            subtitle: Text(
                c.t('Shelf ${pr.shelf ?? '-'} · stock ${pr.stock}'
                '${pr.altNames.isNotEmpty ? ' · aka ${pr.altNames.join(', ')}' : ''}'
                ' · sold ${pr.sold30}/30d${pr.expiryDaysLeft != null ? ' · expiry ${pr.expiryDaysLeft}d' : ''}', 'رف ${pr.shelf ?? '-'} · مخزون ${pr.stock}'
                '${pr.altNames.isNotEmpty ? ' · بديل: ${pr.altNames.join(', ')}' : ''}'
                ' · باع ${pr.sold30}/30 يوم${pr.expiryDaysLeft != null ? ' · صلاحية ${pr.expiryDaysLeft} يوم' : ''}')),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (pr.compareAtPrice != null)
                  Text(egp(pr.compareAtPrice!),
                      style: T.s(11.5, FontWeight.w600, T.greyText).copyWith(
                          decoration: TextDecoration.lineThrough)),
                Text(egp(pr.sellPrice),
                    style: T.s(14.5, FontWeight.w800, T.ink)),
              ]),
              IconButton(
                tooltip: pr.compareAtPrice == null
                    ? c.t('One-button -20% discount', 'خصم 20% بزرار واحد')
                    : c.t('Remove discount', 'شيل الخصم'),
                icon: Icon(
                    pr.compareAtPrice == null
                        ? Icons.percent
                        : Icons.percent_outlined,
                    color: pr.compareAtPrice == null ? T.driftwood : T.ember),
                onPressed: () => guard(context, () async {
                  await c.store.toggleFakeDiscount(pr.id);
                  await c.refresh();
                }),
              ),
            ]),
          ),
        ),
    ]);
  }
}

// ---------------- Credit ----------------
class CreditScreen extends StatelessWidget {
  final StoreController c;
  const CreditScreen({super.key, required this.c});

  Future<void> _addCustomer(BuildContext context) async {
    final name = TextEditingController();
    final phone = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: T.offWhite,
        title: Text(c.t('Add customer', 'إضافة عميل'), style: T.s(19, FontWeight.w800, T.ink)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: fieldDeco(c.t('Name *', 'الاسم *'))),
          const SizedBox(height: 10),
          TextField(controller: phone, decoration: fieldDeco(c.t('Phone', 'الموبايل'))),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(c.t('Cancel', 'إلغاء'))),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: T.bark, foregroundColor: T.cream),
              onPressed: () => Navigator.pop(context, true),
              child: Text(c.t('Save', 'حفظ'))),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await guard(context, () async {
      await c.store.addCustomer(name.text,
          phone: phone.text.trim().isEmpty ? null : phone.text.trim());
      await c.refresh();
    }, ok: c.t('Customer added', 'اتضاف العميل'));
  }

  Future<void> _pay(BuildContext context, Customer cu) async {
    final amount = TextEditingController();
    var method = Pay.cash;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
        backgroundColor: T.offWhite,
        title: Text(c.t('Payment — ${cu.name}', 'سداد — ${cu.name}'),
            style: T.s(19, FontWeight.w800, T.ink)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(c.t('Owes ${egp(cu.balance)}', 'عليه ${egp(cu.balance)}'),
              style: T.s(14, FontWeight.w500, T.ember)),
          const SizedBox(height: 12),
          TextField(
              controller: amount,
              keyboardType: TextInputType.number,
              decoration: fieldDeco(c.t('Amount EGP', 'المبلغ ج.م'))),
          const SizedBox(height: 10),
          methodField(c, method, (v) => setLocal(() => method = v)),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(c.t('Cancel', 'إلغاء'))),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: T.bark, foregroundColor: T.cream),
              onPressed: () => Navigator.pop(context, true),
              child: Text(c.t('Record payment', 'سجّل السداد'))),
        ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    await guard(context, () async {
      await c.store.payCredit(cu.id, parseEgp(amount.text), method: method);
      await c.refresh();
    }, ok: c.t('Payment recorded', 'اتسجل السداد'));
  }

  @override
  Widget build(BuildContext context) {
    final total = c.customers.fold(0, (a, x) => a + x.balance);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 20), children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: T.bark, borderRadius: BorderRadius.circular(T.rCard), border: Border.all(color: T.cork)),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(c.t('CREDIT OUTSIDE', 'آجل بره'),
                  style: T.s(13, FontWeight.w700, T.greyText)),
              const SizedBox(height: 4),
              Text(egp(total), style: T.s(30, FontWeight.w500, T.cream)),
            ]),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
                backgroundColor: T.walnut,
                foregroundColor: T.cream,
                side: const BorderSide(color: T.cream),
                shape: const StadiumBorder()),
            onPressed: () => _addCustomer(context),
            icon: const Icon(Icons.person_add_outlined, size: 18),
            label: Text(c.t('Customer', 'عميل')),
          ),
        ]),
      ),
      const SizedBox(height: 14),
      for (final cu in c.customers)
        Card(
          color: T.bark,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: T.line)),
          child: ListTile(
            leading: CircleAvatar(
                backgroundColor: T.bark,
                child: Text(cu.name.characters.first,
                    style: T.s(16, FontWeight.w800, T.ink))),
            title: Text(cu.name, style: T.s(15, FontWeight.w800, T.ink)),
            subtitle: Text(cu.phone ?? c.t('No phone', 'مفيش موبايل')),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(egp(cu.balance),
                  style: T.s(15, FontWeight.w800,
                      cu.balance > 0 ? T.ember : T.cream)),
              if (cu.balance > 0)
                IconButton(
                  tooltip: c.t('Record payment', 'سجّل سداد'),
                  icon: const Icon(Icons.payments_outlined),
                  onPressed: () => _pay(context, cu),
                ),
            ]),
          ),
        ),
    ]);
  }
}

// ---------------- Reports ----------------
class ReportsScreen extends StatelessWidget {
  final StoreController c;
  const ReportsScreen({super.key, required this.c});

  Future<void> _expense(BuildContext context) async {
    final label = TextEditingController();
    final amount = TextEditingController();
    var method = Pay.cash;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
        backgroundColor: T.offWhite,
        title: Text(c.t('Add expense', 'إضافة مصروف'), style: T.s(19, FontWeight.w800, T.ink)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: label, decoration: fieldDeco(c.t('Label *', 'البند *'))),
          const SizedBox(height: 10),
          TextField(
              controller: amount,
              keyboardType: TextInputType.number,
              decoration: fieldDeco(c.t('Amount EGP *', 'المبلغ ج.م *'))),
          const SizedBox(height: 10),
          methodField(c, method, (v) => setLocal(() => method = v)),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(c.t('Cancel', 'إلغاء'))),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: T.bark, foregroundColor: T.cream),
              onPressed: () => Navigator.pop(context, true),
              child: Text(c.t('Save', 'حفظ'))),
        ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    await guard(context, () async {
      await c.store.addExpense(label.text, parseEgp(amount.text),
          method: method);
      await c.refresh();
    }, ok: c.t('Expense saved', 'اتحفظ المصروف'));
  }

  Future<void> _goal(BuildContext context) async {
    final amount = TextEditingController(
        text: '${(c.dashboard!.monthGoal / 100).round()}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: T.offWhite,
        title: Text(c.t('MONTH GOAL', 'هدف الشهر'), style: T.s(19, FontWeight.w800, T.ink)),
        content: TextField(
            controller: amount,
            keyboardType: TextInputType.number,
            decoration: fieldDeco(c.t('Goal EGP', 'الهدف ج.م'))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(c.t('Cancel', 'إلغاء'))),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: T.bark, foregroundColor: T.cream),
              onPressed: () => Navigator.pop(context, true),
              child: Text(c.t('Save', 'حفظ'))),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await guard(context, () async {
      await c.store.setMonthGoal(parseEgp(amount.text));
      await c.refresh();
    }, ok: c.t('Goal saved', 'اتحفظ الهدف'));
  }

  Future<void> _return(BuildContext context, SaleRow sale) async {
    var intact = true;
    var method = Pay.cash;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          backgroundColor: T.offWhite,
          title: Text(
              c.t('Return sale #${sale.id}', 'مرتجع فاتورة #${sale.id}'),
              style: T.s(19, FontWeight.w800, T.ink)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(
                c.t(
                    '${egp(sale.total)} — invoice present, intact product, within 14 days.',
                    '${egp(sale.total)} — الفاتورة موجودة والمنتج سليم وخلال 14 يوم.'),
                style: T.s(13.5, FontWeight.w600, T.greyText)),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(c.t('Product is intact', 'المنتج سليم')),
              value: intact,
              onChanged: (v) => setLocal(() => intact = v),
            ),
            methodField(c, method, (v) => setLocal(() => method = v)),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(c.t('Cancel', 'إلغاء'))),
            FilledButton(
                style: FilledButton.styleFrom(backgroundColor: T.bark, foregroundColor: T.cream),
                onPressed: () => Navigator.pop(context, true),
                child: Text(c.t('Confirm return', 'أكد المرتجع'))),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    await guard(context, () async {
      await c.store.returnSale(sale.id, intact: intact, method: method);
      await c.refresh();
    },
        ok: c.t('Returned — stock restored',
            'اتعمل المرتجع — المخزون رجع'));
  }

  @override
  Widget build(BuildContext context) {
    final d = c.dashboard!;
    final tied = c.products.fold(0, (a, pr) => a + pr.tiedCapital);
    Widget stat(String label, String value, Color color) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: T.bark,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: T.line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: T.s(12, FontWeight.w700, T.greyText)),
              const SizedBox(height: 5),
              Text(value,
                  style: T.s(19, FontWeight.w800, color),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ]),
          ),
        );
    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 20), children: [
      Text(c.t('REPORTS', 'التقارير'), style: T.s(22, FontWeight.w800, T.ink)),
      const SizedBox(height: 14),
      Row(children: [
        stat(c.t('Sales this month', 'مبيعات الشهر'), egp(d.monthSales), T.ink),
        const SizedBox(width: 12),
        stat(c.t('EXPENSES', 'المصروفات'), egp(d.monthExpenses), T.ember),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        stat(c.t('CREDIT OUTSIDE', 'آجل بره'), egp(d.creditOutstanding), T.ink),
        const SizedBox(width: 12),
        stat(c.t('Money in stock', 'فلوس في المخزون'), egp(tied), T.cream),
      ]),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: T.bark, borderRadius: BorderRadius.circular(T.rCard), border: Border.all(color: T.cork)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(c.t('DECISION OF THE DAY', 'قرار النهاردة'),
              style: T.s(13, FontWeight.w500, T.ember)),
          const SizedBox(height: 8),
          Text(c.ar ? d.decisionTitleAr : d.decisionTitle,
              style: T.s(19, FontWeight.w800, T.cream)),
          const SizedBox(height: 6),
          Text(c.ar ? d.decisionBodyAr : d.decisionBody,
              style: T.s(13, FontWeight.w500, T.driftwood, h: 1.45)),
        ]),
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: T.bark,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: T.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(c.t('This month by payment method', 'الشهر ده حسب وسيلة الدفع'),
              style: T.s(15, FontWeight.w800, T.ink)),
          const SizedBox(height: 10),
          for (final m in Pay.all)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Expanded(
                    child: Text(Pay.label(m, c.ar),
                        style: T.s(13.5, FontWeight.w700, T.ink))),
                Text(egp(d.monthByMethod[m] ?? 0),
                    style: T.s(13.5, FontWeight.w500, T.cream)),
              ]),
            ),
          const Padding(padding: EdgeInsets.symmetric(vertical: 11), child: DashedDivider()),
          for (final m in Pay.paid)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Expanded(
                    child: Text(
                        c.t('Expenses — ${Pay.label(m, false)}',
                            'مصروفات — ${Pay.label(m, true)}'),
                        style: T.s(13.5, FontWeight.w600, T.greyText))),
                Text(egp(d.monthByMethod['exp:$m'] ?? 0),
                    style: T.s(13.5, FontWeight.w500, T.ember)),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: T.bark,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: T.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(c.t('Returns — invoice, intact, within 14 days',
                  'المرتجعات — بفاتورة وسليم وخلال 14 يوم'),
              style: T.s(15, FontWeight.w800, T.ink)),
          const SizedBox(height: 8),
          for (final sale in d.lastSales.take(4))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Expanded(
                    child: Text(
                        c.t('Sale #${sale.id} · ${egp(sale.total)}',
                            'فاتورة #${sale.id} · ${egp(sale.total)}'),
                        style: T.s(13.5, FontWeight.w700, T.ink))),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      shape: const StadiumBorder()),
                  onPressed: () => _return(context, sale),
                  child: Text(c.t('Return', 'مرتجع')),
                ),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 14),
      Wrap(spacing: 12, runSpacing: 12, children: [
        FilledButton.icon(
          style: FilledButton.styleFrom(
              backgroundColor: T.bark, minimumSize: const Size(180, 54),
              shape: const StadiumBorder()),
          onPressed: () => _expense(context),
          icon: const Icon(Icons.remove_circle_outline),
          label: Text(c.t('Add expense', 'إضافة مصروف')),
        ),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(180, 54)),
          onPressed: () => _goal(context),
          icon: const Icon(Icons.flag_outlined),
          label: Text(c.t('MONTH GOAL', 'هدف الشهر')),
        ),
        if (c.demoData)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                foregroundColor: T.ember, minimumSize: const Size(220, 54)),
            onPressed: () async {
              final sure = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: T.offWhite,
                  title: Text(c.t('Clear demo data?', 'مسح البيانات التجريبية؟')),
                  content: Text(c.t(
                      'This deletes the sample products, sales and customers so you can start with your real store.',
                      'ده هيمسح المنتجات والمبيعات والعملاء التجريبيين عشان تبدأ بمتجرك الحقيقي.')),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(c.t('Keep', 'خلّيها'))),
                    FilledButton(
                        style:
                            FilledButton.styleFrom(backgroundColor: T.bark, foregroundColor: T.ember),
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(c.t('Clear all', 'امسح الكل'))),
                  ],
                ),
              );
              if (sure == true && context.mounted) {
                await guard(context, () async {
                  await c.store.clearAllData();
                  await c.refresh();
                }, ok: c.t('Demo data cleared — your store is empty and ready', 'اتمسحت التجريبية — متجرك فاضي وجاهز'));
              }
            },
            icon: const Icon(Icons.delete_outline),
            label: Text(c.t('Clear demo data', 'مسح البيانات التجريبية')),
          ),
      ]),
      if (c.demoData) ...[
        const SizedBox(height: 14),
        Text(
            c.t('You are trying the app with sample data. Clear it above when you are ready for real products.', 'إنت بتجرب التطبيق ببيانات تجريبية. امسحها من فوق لما تجهز لمنتجاتك الحقيقية.'),
            style: T.s(12.5, FontWeight.w600, T.greyText)),
      ],
    ]);
  }
}

// ---------------- Settings ----------------
class SettingsScreen extends StatelessWidget {
  final StoreController c;
  const SettingsScreen({super.key, required this.c});

  Widget _card(List<Widget> children) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: T.bark,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: T.line)),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );

  @override
  Widget build(BuildContext context) {
    final nameCtrl = TextEditingController(text: c.storeName);
    final goalCtrl =
        TextEditingController(text: '${(c.dashboard!.monthGoal / 100).round()}');
    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 20), children: [
      Row(children: [
        const LogoMark(size: 40),
        const SizedBox(width: 12),
        Text(c.t('SETTINGS', 'الإعدادات'),
            style: T.s(22, FontWeight.w800, T.ink)),
      ]),
      const SizedBox(height: 14),
      _card([
        Text(c.t('LANGUAGE', 'اللغة'),
            style: T.s(15, FontWeight.w800, T.ink)),
        const SizedBox(height: 10),
        Row(children: [
          for (final (ar, label) in [(true, 'عربي'), (false, 'English')])
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 10),
              child: ChoiceChip(
                label: Text(label),
                selected: c.ar == ar,
                selectedColor: T.bark,
                shape: const StadiumBorder(),
                onSelected: (_) => c.setArabic(ar),
              ),
            ),
        ]),
      ]),
      const SizedBox(height: 12),
      _card([
        Text(c.t('STORE DETAILS', 'بيانات المحل'),
            style: T.s(15, FontWeight.w800, T.ink)),
        const SizedBox(height: 12),
        TextField(
            controller: nameCtrl,
            decoration: fieldDeco(c.t('Store name', 'اسم المحل'))),
        const SizedBox(height: 10),
        TextField(
            controller: goalCtrl,
            keyboardType: TextInputType.number,
            decoration: fieldDeco(c.t('Month goal EGP', 'هدف الشهر ج.م'))),
        const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: T.bark,
              minimumSize: const Size.fromHeight(52),
              shape: const StadiumBorder()),
          onPressed: () => guard(context, () async {
            await c.store.setStoreName(nameCtrl.text);
            await c.store.setMonthGoal(parseEgp(goalCtrl.text));
            await c.refresh();
          }, ok: c.t('Saved', 'اتحفظ')),
          child: Text(c.t('Save', 'حفظ')),
        ),
      ]),
      const SizedBox(height: 12),
      _card([
        Text(c.t('PAYMENT METHODS', 'وسائل الدفع'),
            style: T.s(15, FontWeight.w800, T.ink)),
        const SizedBox(height: 6),
        Text(
            c.t('Cash, e-wallets and InstaPay. Credit is always available.',
                'كاش ومحافظ إلكترونية وInstaPay. الآجل متاح دايمًا.'),
            style: T.s(12.5, FontWeight.w600, T.greyText)),
        for (final m in Pay.paid)
          Material(
            color: Colors.transparent,
            child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(Pay.label(m, c.ar),
                style: T.s(14.5, FontWeight.w700, T.ink)),
            value: c.enabledMethods.contains(m),
            onChanged: (v) async {
              final next = [...c.enabledMethods];
              if (v) {
                next.add(m);
              } else if (next.length > 1) {
                next.remove(m);
              }
              await c.store.setEnabledMethods(next);
              await c.refresh();
            },
            ),
          ),
      ]),
      const SizedBox(height: 12),
      _card([
        Text(c.t('NUQTA LOGO', 'لوجو نُقطة'),
            style: T.s(15, FontWeight.w800, T.ink)),
        const SizedBox(height: 6),
        Text(
            c.t(
                'Changes with the season automatically (Ramadan, Eids, summer, winter, New Year). Pick one manually if you like. The Android launcher icon stays the base logo.',
                'بيتغير مع الموسم تلقائيًا (رمضان، العيدين، صيف، شتاء، رأس السنة). اختر يدويًا لو حابب. أيقونة تشغيل Android ثابتة على الأساسي.'),
            style: T.s(12.5, FontWeight.w600, T.greyText)),
        const SizedBox(height: 12),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final (id, en, ar) in [
            ('auto', 'Auto', 'تلقائي'),
            ('base', 'Base', 'الأساسي'),
            ('ramadan', 'Ramadan', 'رمضان'),
            ('eid_fitr', 'Eid al-Fitr', 'عيد الفطر'),
            ('eid_adha', 'Eid al-Adha', 'عيد الأضحى'),
            ('summer', 'Summer', 'صيف'),
            ('winter', 'Winter', 'شتاء'),
            ('new_year', 'New Year', 'رأس السنة'),
          ])
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () async {
                await c.store.setLogoChoice(id);
                await c.refresh();
              },
              child: Container(
                width: 76,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                    color: c.logoChoice == id ? T.bark : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: c.logoChoice == id ? T.cream : T.cork)),
                child: Column(children: [
                  LogoMark(
                      size: 40,
                      variant: id == 'auto' ? c.logoVariant : id),
                  const SizedBox(height: 6),
                  Text(c.t(en, ar),
                      style: T.s(11, FontWeight.w700, T.ink),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ]),
              ),
            ),
        ]),
      ]),
      const SizedBox(height: 12),
      _card([
        Text(c.t('BACKUP', 'النسخ الاحتياطي'),
            style: T.s(15, FontWeight.w800, T.ink)),
        const SizedBox(height: 6),
        Text(
            c.t('Export every table as one JSON file you can keep or email.',
                'صدّر كل الجداول ملف JSON واحد تحتفظ به أو تبعته إيميل.'),
            style: T.s(12.5, FontWeight.w600, T.greyText)),
        const SizedBox(height: 12),
        Wrap(spacing: 10, runSpacing: 10, children: [
          FilledButton.icon(
            style: FilledButton.styleFrom(
                backgroundColor: T.bark,
                minimumSize: const Size(190, 52),
                shape: const StadiumBorder()),
            onPressed: () => guard(context, () async {
              final json = await c.store.exportBackup();
              final dir = await getApplicationDocumentsDirectory();
              final file = File('${dir.path}/nuqta-backup.json');
              await file.writeAsString(json);
              if (context.mounted) {
                showStoreOk(context,
                    c.t('Backup saved: ${file.path}', 'اتحفظ النسخ: ${file.path}'));
              }
            }),
            icon: const Icon(Icons.save_outlined, size: 18),
            label: Text(c.t('Save backup file', 'احفظ ملف النسخ')),
          ),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                minimumSize: const Size(190, 52),
                shape: const StadiumBorder()),
            onPressed: () => guard(context, () async {
              final json = await c.store.exportBackup();
              await Clipboard.setData(ClipboardData(text: json));
              if (context.mounted) {
                showStoreOk(
                    context,
                    c.t('Backup copied — paste it in email',
                        'اتنسخ النسخ — الصقه في إيميل'));
              }
            }),
            icon: const Icon(Icons.copy_outlined, size: 18),
            label: Text(c.t('Copy for email', 'انسخ للإيميل')),
          ),
        ]),
      ]),
      if (c.demoData) ...[
        const SizedBox(height: 12),
        _card([
          Text(c.t('Demo data', 'البيانات التجريبية'),
              style: T.s(15, FontWeight.w800, T.ink)),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                foregroundColor: T.ember,
                minimumSize: const Size.fromHeight(52),
                shape: const StadiumBorder()),
            onPressed: () => guard(context, () async {
              await c.store.clearAllData();
              await c.refresh();
            }, ok: c.t('Demo data cleared', 'اتمسحت البيانات التجريبية')),
            icon: const Icon(Icons.delete_outline, size: 18),
            label: Text(c.t('Clear demo data', 'مسح البيانات التجريبية')),
          ),
        ]),
      ],
      const SizedBox(height: 14),
      Center(
          child: Text('Nuqta · نُقطة',
              style: T.s(12.5, FontWeight.w700, T.greyText))),
    ]);
  }
}
