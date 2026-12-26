import 'package:flutter_test/flutter_test.dart';
import 'package:store_app/data/db.dart';
import 'package:store_app/l10n.dart';

void main() {
  late StoreDb store;
  setUp(() async => store = await StoreDb.inMemory());
  tearDown(() async => store.db.close());

  test('sale decrements stock atomically', () async {
    final id = await store.addProduct(
        name: 'Sugar 1kg', sellPrice: 3800, purchasePrice: 3200, stock: 10);
    await store.sell([SaleLine(id, 3)], method: 'cash');
    final products = await store.products();
    expect(products.single.stock, 7);
    final sales = await store.lastSales();
    expect(sales.single.total, 11400);
  });

  test('overselling is rejected and stock is untouched', () async {
    final id =
        await store.addProduct(name: 'Oil', sellPrice: 8500, stock: 2);
    expect(
      () => store.sell([SaleLine(id, 3)], method: 'cash'),
      throwsA(isA<StoreException>()),
    );
    expect((await store.products()).single.stock, 2);
    expect(await store.lastSales(), isEmpty);
  });

  test('credit sale raises balance, payment lowers it', () async {
    final id =
        await store.addProduct(name: 'Milk', sellPrice: 4500, stock: 10);
    final customer = await store.addCustomer('Ahmed');
    await store.sell([SaleLine(id, 2)],
        method: 'credit', customerId: customer);
    expect((await store.customers()).single.balance, 9000);
    await store.payCredit(customer, 4000);
    expect((await store.customers()).single.balance, 5000);
    expect(() => store.payCredit(customer, 6000),
        throwsA(isA<StoreException>()));
  });

  test('split payment across cash, e-wallets, InstaPay and credit is atomic',
      () async {
    final id =
        await store.addProduct(name: 'Rice', sellPrice: 10000, stock: 5);
    final customer = await store.addCustomer('Mona');
    // 2 x 100 = 200 EGP split four ways.
    await store.sell([SaleLine(id, 2)],
        payments: const [
          PaymentPart(Pay.cash, 5000),
          PaymentPart(Pay.ewallet, 5000),
          PaymentPart(Pay.instapay, 6000),
          PaymentPart(Pay.credit, 4000),
        ],
        customerId: customer);
    expect((await store.products()).single.stock, 3);
    expect((await store.customers()).single.balance, 4000);
    final sale = (await store.lastSales()).single;
    expect(sale.payments.length, 4);
    expect(sale.payments.fold(0, (a, x) => a + x.amount), 20000);
    // Parts that do not add up roll the whole sale back.
    expect(
      () => store.sell([SaleLine(id, 1)],
          payments: const [PaymentPart(Pay.cash, 100)]),
      throwsA(isA<StoreException>()),
    );
    expect((await store.products()).single.stock, 3);
    // Credit part without a customer is rejected too.
    expect(
      () => store.sell([SaleLine(id, 1)],
          payments: const [PaymentPart(Pay.credit, 10000)]),
      throwsA(isA<StoreException>()),
    );
    // Repayment and expense keep their method.
    await store.payCredit(customer, 4000, method: Pay.instapay);
    expect((await store.customers()).single.balance, 0);
    await store.addExpense('Transport', 12000, method: Pay.ewallet);
    final d = await store.dashboard();
    expect(d.monthByMethod[Pay.instapay], 6000);
    expect(d.monthByMethod['exp:${Pay.ewallet}'], 12000);
  });

  test('return restocks within 14 days, damaged is refused', () async {
    final id = await store.addProduct(
        name: 'Milk',
        sellPrice: 4500,
        stock: 10,
        expiry: DateTime.now().add(const Duration(days: 5)));
    final sale = await store.sell([SaleLine(id, 2)], method: Pay.cash);
    expect((await store.products()).single.stock, 8);
    expect((await store.dashboard()).expiring.single.name, 'Milk');
    expect(() => store.returnSale(sale, intact: false),
        throwsA(isA<StoreException>()));
    await store.returnSale(sale, intact: true, method: Pay.ewallet);
    expect((await store.products()).single.stock, 10);
    expect(() => store.returnSale(sale, intact: true),
        throwsA(isA<StoreException>()));
    expect(await store.exportBackup(), contains('sale_payments'));
  });

  test('duplicate barcode is rejected', () async {
    await store.addProduct(
        name: 'A', sellPrice: 100, stock: 1, barcode: '123');
    expect(
      () => store.addProduct(
          name: 'B', sellPrice: 100, stock: 1, barcode: '123'),
      throwsA(isA<StoreException>()),
    );
  });

  test('alternate name search finds the product', () async {
    await store.addProduct(
        name: 'Cotton Roll',
        sellPrice: 6000,
        stock: 5,
        altNames: ['soft band']);
    final found = await store.products(query: 'soft band');
    expect(found.single.name, 'Cotton Roll');
  });

  test('vault products are hidden from normal lists', () async {
    await store.addProduct(name: 'Normal', sellPrice: 100, stock: 1);
    await store.addProduct(
        name: 'Hidden', sellPrice: 100, stock: 1, vault: true);
    expect((await store.products()).map((p) => p.name), ['Normal']);
    expect((await store.products(onlyVault: true)).single.name, 'Hidden');
  });

  test('one-button fake discount sets and clears compare-at price', () async {
    final id =
        await store.addProduct(name: 'Tea', sellPrice: 6500, stock: 5);
    await store.toggleFakeDiscount(id);
    var product = (await store.products()).single;
    expect(product.compareAtPrice, 8150); // 65 / 0.8 = 81.25 -> 81.50
    expect(product.discountPercent, 20);
    await store.toggleFakeDiscount(id);
    product = (await store.products()).single;
    expect(product.compareAtPrice, isNull);
  });

  test('order then receive increases stock and baseline', () async {
    final id = await store.addProduct(
        name: 'Rice', sellPrice: 3400, purchasePrice: 2800, stock: 4);
    final supplier = await store.addSupplier('Delta Wholesale');
    final order = await store.placeOrder(supplier, [SaleLine(id, 40)]);
    expect((await store.products()).single.stock, 4);
    await store.receiveOrder(order);
    final product = (await store.products()).single;
    expect(product.stock, 44);
    expect(product.baselineStock, 44);
  });

  test('mandatory fields are enforced', () async {
    expect(() => store.addProduct(name: '', sellPrice: 100, stock: 1),
        throwsA(isA<StoreException>()));
    expect(() => store.addProduct(name: 'X', sellPrice: 0, stock: 1),
        throwsA(isA<StoreException>()));
  });

  test('seeded dashboard has a decision and low-stock strip', () async {
    final seeded = await StoreDb.inMemory(seedDemo: true);
    final d = await seeded.dashboard();
    expect(d.todaySales, greaterThan(0));
    expect(d.lowStock, isNotEmpty);
    expect(d.decisionTitle, isNotEmpty);
    expect(await seeded.isDemoData, isTrue);
    await seeded.clearAllData();
    expect(await seeded.products(includeVault: true), isEmpty);
    await seeded.db.close();
  });
}
