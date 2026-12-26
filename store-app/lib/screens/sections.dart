import 'package:flutter/material.dart';

import '../data/db.dart';
import '../state/store_controller.dart';
import '../theme/tokens.dart';
import '../widgets/components.dart';

InputDecoration fieldDeco(String label, {String? hint}) => InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: T.line)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: T.line)),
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
  String method = 'cash';
  int? customerId;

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
      await widget.c.store.sell(
        cart.entries.map((e) => SaleLine(e.key, e.value)).toList(),
        method: method,
        customerId: method == 'credit' ? customerId : null,
      );
      cart.clear();
      await widget.c.refresh();
      if (mounted) setState(() {});
    }, ok: 'Sale saved — stock updated');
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
          color: inCart > 0 ? T.yellow : Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: pr.stock == 0
                ? null
                : () => setState(() {
                      if (inCart < pr.stock) cart[pr.id] = inCart + 1;
                    }),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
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
                            backgroundColor: T.ink,
                            child: Text('$inCart',
                                style: T.s(12, FontWeight.w800, T.yellow))),
                    ]),
                    const SizedBox(height: 4),
                    Text(
                        'Shelf ${pr.shelf ?? '-'} · ${pr.stock} left'
                        '${pr.discountPercent != null ? ' · -${pr.discountPercent}%' : ''}',
                        style: T.s(12, FontWeight.w600,
                            pr.lowStock ? T.pink : T.greyText)),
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
          color: T.offWhite,
          border: Border(top: BorderSide(color: T.line))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          ChoiceChip(
            label: const Text('Cash'),
            selected: method == 'cash',
            selectedColor: T.yellow,
            onSelected: (_) => setState(() => method = 'cash'),
          ),
          const SizedBox(width: 10),
          ChoiceChip(
            label: const Text('Credit'),
            selected: method == 'credit',
            selectedColor: T.yellow,
            onSelected: (_) => setState(() => method = 'credit'),
          ),
          if (method == 'credit') ...[
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: customerId,
                decoration: fieldDeco('Customer'),
                items: widget.c.customers
                    .map((cu) =>
                        DropdownMenuItem(value: cu.id, child: Text(cu.name)))
                    .toList(),
                onChanged: (v) => setState(() => customerId = v),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: T.ink,
              minimumSize: const Size.fromHeight(60),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18))),
          onPressed: cart.isEmpty ? null : _checkout,
          child: Text(
              cart.isEmpty
                  ? 'Tap products to sell'
                  : 'Charge ${egp(total)}  ·  ${cart.values.fold(0, (a, b) => a + b)} items',
              style: T.s(17, FontWeight.w800, T.yellow)),
        ),
      ]),
    );

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: TextField(
          decoration: fieldDeco('Search name, alternate name or barcode',
              hint: 'Try "soft band"'),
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
    final name = TextEditingController();
    final sell = TextEditingController();
    final buy = TextEditingController();
    final stock = TextEditingController();
    final barcode = TextEditingController();
    final alt = TextEditingController();
    final shelf = TextEditingController();
    var vault = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          backgroundColor: T.offWhite,
          title: Text('Add product', style: T.s(19, FontWeight.w800, T.ink)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: name, decoration: fieldDeco('Name *')),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: TextField(
                        controller: sell,
                        keyboardType: TextInputType.number,
                        decoration: fieldDeco('Sell price EGP *'))),
                const SizedBox(width: 10),
                Expanded(
                    child: TextField(
                        controller: buy,
                        keyboardType: TextInputType.number,
                        decoration: fieldDeco('Buy price EGP'))),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: TextField(
                        controller: stock,
                        keyboardType: TextInputType.number,
                        decoration: fieldDeco('Stock *'))),
                const SizedBox(width: 10),
                Expanded(
                    child: TextField(
                        controller: shelf,
                        decoration: fieldDeco('Shelf (e.g. A1)'))),
              ]),
              const SizedBox(height: 10),
              TextField(
                  controller: barcode, decoration: fieldDeco('Barcode')),
              const SizedBox(height: 10),
              TextField(
                  controller: alt,
                  decoration:
                      fieldDeco('Alternate names, comma separated')),
              SwitchListTile(
                title: const Text('Vault product (hidden)'),
                value: vault,
                onChanged: (v) => setLocal(() => vault = v),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel')),
            FilledButton(
                style: FilledButton.styleFrom(backgroundColor: T.ink),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Save')),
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
      );
      await widget.c.refresh();
    }, ok: 'Product added');
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final low = c.dashboard?.lowStock ?? [];
    final list = showVault ? c.vaultProducts : c.products;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 20), children: [
      Row(children: [
        Expanded(
            child: Text('Inventory', style: T.s(22, FontWeight.w800, T.ink))),
        FilterChip(
          avatar: const Icon(Icons.lock_outline, size: 16),
          label: const Text('Vault'),
          selected: showVault,
          selectedColor: T.yellow,
          onSelected: (v) => setState(() => showVault = v),
        ),
        const SizedBox(width: 10),
        FilledButton.icon(
          style: FilledButton.styleFrom(
              backgroundColor: T.ink, shape: const StadiumBorder()),
          onPressed: _addProduct,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Product'),
        ),
      ]),
      if (low.isNotEmpty && !showVault) ...[
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: T.ink, borderRadius: BorderRadius.circular(T.rCard)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Low-stock strip — order list',
                style: T.s(15, FontWeight.w800, T.yellow)),
            const SizedBox(height: 4),
            Text(
                'Fast movers warn at a quarter, slow movers at a half. '
                'Pick quantities and a supplier (chosen at order time).',
                style: T.s(12.5, FontWeight.w500, const Color(0xFFC9CDD6))),
            const SizedBox(height: 12),
            for (final pr in low)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  Expanded(
                    child: Text(
                        '${pr.name} — ${pr.stock} left, shelf ${pr.shelf ?? '-'}',
                        style: T.s(13.5, FontWeight.w700, Colors.white)),
                  ),
                  IconButton(
                      icon: const Icon(Icons.remove, color: Colors.white),
                      onPressed: () => setState(() {
                            final q = (orderQty[pr.id] ?? 20) - 5;
                            orderQty[pr.id] = q < 0 ? 0 : q;
                          })),
                  Text('${orderQty[pr.id] ?? 20}',
                      style: T.s(14, FontWeight.w800, T.mint)),
                  IconButton(
                      icon: const Icon(Icons.add, color: Colors.white),
                      onPressed: () => setState(() =>
                          orderQty[pr.id] = (orderQty[pr.id] ?? 20) + 5)),
                ]),
              ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: orderSupplierId,
                  decoration: fieldDeco('Supplier'),
                  items: c.suppliers
                      .map((s) =>
                          DropdownMenuItem(value: s.id, child: Text(s.name)))
                      .toList(),
                  onChanged: (v) => setState(() => orderSupplierId = v),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: T.yellow,
                    foregroundColor: T.ink,
                    minimumSize: const Size(150, 54),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16))),
                onPressed: () => guard(context, () async {
                  if (orderSupplierId == null) {
                    throw StoreException('Choose a supplier first');
                  }
                  final lines = low
                      .map((pr) =>
                          SaleLine(pr.id, orderQty[pr.id] ?? 20))
                      .where((l) => l.qty > 0)
                      .toList();
                  await c.store.placeOrder(orderSupplierId!, lines);
                  await c.refresh();
                }, ok: 'Order placed — on its way'),
                child: const Text('Place order'),
              ),
            ]),
          ]),
        ),
      ],
      if (c.openOrders.isNotEmpty) ...[
        const SizedBox(height: 14),
        for (final o in c.openOrders)
          Card(
            color: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: T.line)),
            child: ListTile(
              leading: const Icon(Icons.local_shipping_outlined),
              title: Text('Order #${o['id']} — ${o['supplier']}',
                  style: T.s(14.5, FontWeight.w800, T.ink)),
              subtitle: Text(
                  '${o['items']} items · ${egp(o['total'] as int)} · on its way'),
              trailing: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: T.ink),
                onPressed: () => guard(context, () async {
                  await c.store.receiveOrder(o['id'] as int);
                  await c.refresh();
                }, ok: 'Received — stock increased'),
                child: const Text('Receive'),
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
                  showVault ? 'Vault is empty.' : 'No products yet.',
                  style: T.s(14, FontWeight.w600, T.greyText))),
        ),
      for (final pr in list)
        Card(
          color: Colors.white,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: T.line)),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: pr.lowStock
                  ? const Color(0xFFFCE7F1)
                  : const Color(0xFFDFF7EE),
              child: Icon(
                  pr.vault ? Icons.lock_outline : Icons.inventory_2_outlined,
                  color: T.ink,
                  size: 20),
            ),
            title: Text(pr.name, style: T.s(15, FontWeight.w800, T.ink)),
            subtitle: Text(
                'Shelf ${pr.shelf ?? '-'} · stock ${pr.stock}'
                '${pr.altNames.isNotEmpty ? ' · aka ${pr.altNames.join(', ')}' : ''}'
                ' · sold ${pr.sold30}/30d'),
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
                    ? 'One-button -20% discount'
                    : 'Remove discount',
                icon: Icon(
                    pr.compareAtPrice == null
                        ? Icons.percent
                        : Icons.percent_outlined,
                    color: pr.compareAtPrice == null ? T.greyText : T.pink),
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
        title: Text('Add customer', style: T.s(19, FontWeight.w800, T.ink)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: fieldDeco('Name *')),
          const SizedBox(height: 10),
          TextField(controller: phone, decoration: fieldDeco('Phone')),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: T.ink),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await guard(context, () async {
      await c.store.addCustomer(name.text,
          phone: phone.text.trim().isEmpty ? null : phone.text.trim());
      await c.refresh();
    }, ok: 'Customer added');
  }

  Future<void> _pay(BuildContext context, Customer cu) async {
    final amount = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: T.offWhite,
        title: Text('Payment — ${cu.name}',
            style: T.s(19, FontWeight.w800, T.ink)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Owes ${egp(cu.balance)}',
              style: T.s(14, FontWeight.w700, T.pink)),
          const SizedBox(height: 12),
          TextField(
              controller: amount,
              keyboardType: TextInputType.number,
              decoration: fieldDeco('Amount EGP')),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: T.ink),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Record payment')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await guard(context, () async {
      await c.store.payCredit(cu.id, parseEgp(amount.text));
      await c.refresh();
    }, ok: 'Payment recorded');
  }

  @override
  Widget build(BuildContext context) {
    final total = c.customers.fold(0, (a, x) => a + x.balance);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 20), children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: T.ink, borderRadius: BorderRadius.circular(T.rCard)),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Credit outside',
                  style: T.s(13, FontWeight.w700, T.greyText)),
              const SizedBox(height: 4),
              Text(egp(total), style: T.s(30, FontWeight.w800, T.yellow)),
            ]),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
                backgroundColor: T.yellow,
                foregroundColor: T.ink,
                shape: const StadiumBorder()),
            onPressed: () => _addCustomer(context),
            icon: const Icon(Icons.person_add_outlined, size: 18),
            label: const Text('Customer'),
          ),
        ]),
      ),
      const SizedBox(height: 14),
      for (final cu in c.customers)
        Card(
          color: Colors.white,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: T.line)),
          child: ListTile(
            leading: CircleAvatar(
                backgroundColor: const Color(0xFFFCE7F1),
                child: Text(cu.name.characters.first,
                    style: T.s(16, FontWeight.w800, T.ink))),
            title: Text(cu.name, style: T.s(15, FontWeight.w800, T.ink)),
            subtitle: Text(cu.phone ?? 'No phone'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(egp(cu.balance),
                  style: T.s(15, FontWeight.w800,
                      cu.balance > 0 ? T.pink : T.mintDeep)),
              if (cu.balance > 0)
                IconButton(
                  tooltip: 'Record payment',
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
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: T.offWhite,
        title: Text('Add expense', style: T.s(19, FontWeight.w800, T.ink)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: label, decoration: fieldDeco('Label *')),
          const SizedBox(height: 10),
          TextField(
              controller: amount,
              keyboardType: TextInputType.number,
              decoration: fieldDeco('Amount EGP *')),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: T.ink),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await guard(context, () async {
      await c.store.addExpense(label.text, parseEgp(amount.text));
      await c.refresh();
    }, ok: 'Expense saved');
  }

  Future<void> _goal(BuildContext context) async {
    final amount = TextEditingController(
        text: '${(c.dashboard!.monthGoal / 100).round()}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: T.offWhite,
        title: Text('Month goal', style: T.s(19, FontWeight.w800, T.ink)),
        content: TextField(
            controller: amount,
            keyboardType: TextInputType.number,
            decoration: fieldDeco('Goal EGP')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: T.ink),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await guard(context, () async {
      await c.store.setMonthGoal(parseEgp(amount.text));
      await c.refresh();
    }, ok: 'Goal saved');
  }

  @override
  Widget build(BuildContext context) {
    final d = c.dashboard!;
    final tied = c.products.fold(0, (a, pr) => a + pr.tiedCapital);
    Widget stat(String label, String value, Color color) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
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
      Text('Reports', style: T.s(22, FontWeight.w800, T.ink)),
      const SizedBox(height: 14),
      Row(children: [
        stat('Sales this month', egp(d.monthSales), T.ink),
        const SizedBox(width: 12),
        stat('Expenses', egp(d.monthExpenses), T.pink),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        stat('Credit outside', egp(d.creditOutstanding), T.ink),
        const SizedBox(width: 12),
        stat('Money in stock', egp(tied), T.mintDeep),
      ]),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: T.ink, borderRadius: BorderRadius.circular(T.rCard)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Decision of the day',
              style: T.s(13, FontWeight.w700, T.mint)),
          const SizedBox(height: 8),
          Text(d.decisionTitle,
              style: T.s(19, FontWeight.w800, Colors.white)),
          const SizedBox(height: 6),
          Text(d.decisionBody,
              style: T.s(13, FontWeight.w500, const Color(0xFFC9CDD6), h: 1.45)),
        ]),
      ),
      const SizedBox(height: 14),
      Wrap(spacing: 12, runSpacing: 12, children: [
        FilledButton.icon(
          style: FilledButton.styleFrom(
              backgroundColor: T.ink, minimumSize: const Size(180, 54)),
          onPressed: () => _expense(context),
          icon: const Icon(Icons.remove_circle_outline),
          label: const Text('Add expense'),
        ),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(180, 54)),
          onPressed: () => _goal(context),
          icon: const Icon(Icons.flag_outlined),
          label: const Text('Month goal'),
        ),
        if (c.demoData)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                foregroundColor: T.pink, minimumSize: const Size(220, 54)),
            onPressed: () async {
              final sure = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: T.offWhite,
                  title: const Text('Clear demo data?'),
                  content: const Text(
                      'This deletes the sample products, sales and customers so you can start with your real store.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Keep')),
                    FilledButton(
                        style:
                            FilledButton.styleFrom(backgroundColor: T.pink),
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Clear all')),
                  ],
                ),
              );
              if (sure == true && context.mounted) {
                await guard(context, () async {
                  await c.store.clearAllData();
                  await c.refresh();
                }, ok: 'Demo data cleared — your store is empty and ready');
              }
            },
            icon: const Icon(Icons.delete_outline),
            label: const Text('Clear demo data'),
          ),
      ]),
      if (c.demoData) ...[
        const SizedBox(height: 14),
        Text(
            'You are trying the app with sample data. Clear it above when you are ready for real products.',
            style: T.s(12.5, FontWeight.w600, T.greyText)),
      ],
    ]);
  }
}
