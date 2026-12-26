import 'dart:convert';
import 'dart:io' show Platform;

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../l10n.dart';

/// Money is always integer piasters (1 EGP = 100). Stock is integer units.
/// Set by the controller from the chosen language.
bool moneyArabic = true;

String egp(int piasters) {
  final neg = piasters < 0;
  final v = piasters.abs();
  final pounds = v ~/ 100;
  final rest = (v % 100).toString().padLeft(2, '0');
  final grouped = pounds.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
  return moneyArabic
      ? '${neg ? '-' : ''}$grouped.$rest ج.م'
      : '${neg ? '-' : ''}EGP $grouped.$rest';
}

int parseEgp(String s) {
  final v = double.tryParse(s.trim().replaceAll(',', '')) ?? 0;
  return (v * 100).round();
}

class Product {
  final int id;
  final String name;
  final List<String> altNames;
  final String? barcode;
  final int purchasePrice;
  final int sellPrice;
  final int? compareAtPrice;
  final int stock;
  final int baselineStock;
  final String? shelf;
  final String? photoPath;
  final bool vault;
  final int sold30;
  final DateTime? expiry;
  const Product({
    required this.id,
    required this.name,
    this.altNames = const [],
    this.barcode,
    required this.purchasePrice,
    required this.sellPrice,
    this.compareAtPrice,
    required this.stock,
    required this.baselineStock,
    this.shelf,
    this.photoPath,
    this.vault = false,
    this.sold30 = 0,
    this.expiry,
  });
  bool get fastMoving => sold30 >= 15;
  double get stockRatio =>
      baselineStock <= 0 ? 1 : stock / baselineStock;
  /// Low-stock strip rule: fast movers warn at a quarter, slow at a half.
  bool get lowStock => stockRatio <= (fastMoving ? 0.25 : 0.5);
  int? get expiryDaysLeft => expiry?.difference(DateTime.now()).inDays;
  bool get expiringSoon =>
      expiryDaysLeft != null && expiryDaysLeft! <= 30;
  int get margin => sellPrice - purchasePrice;
  int get tiedCapital => stock * purchasePrice;
  int? get discountPercent => (compareAtPrice == null ||
          compareAtPrice! <= sellPrice)
      ? null
      : ((1 - sellPrice / compareAtPrice!) * 100).round();
}

class Customer {
  final int id;
  final String name;
  final String? phone;
  final int balance; // piasters owed
  const Customer(
      {required this.id, required this.name, this.phone, required this.balance});
}

class Supplier {
  final int id;
  final String name;
  final String? phone;
  const Supplier({required this.id, required this.name, this.phone});
}

class SaleLine {
  final int productId;
  final int qty;
  const SaleLine(this.productId, this.qty);
}

class SaleRow {
  final int id;
  final int total;
  final String method; // first payment method
  final List<PaymentPart> payments;
  final String? customerName;
  final int items;
  final DateTime at;
  const SaleRow(
      {required this.id,
      required this.total,
      required this.method,
      this.payments = const [],
      this.customerName,
      required this.items,
      required this.at});
}

class DayBar {
  final DateTime day;
  final int cash;
  final int credit;
  final int expenses;
  const DayBar(this.day, this.cash, this.credit, this.expenses);
  int get total => cash + credit + expenses;
}

class Dashboard {
  final int todaySales;
  final int monthSales;
  final int monthGoal;
  final int monthExpenses;
  final int creditOutstanding;
  final List<Product> lowStock;
  final List<Product> expiring;
  final List<SaleRow> lastSales;
  final List<DayBar> week;
  final String decisionTitle;
  final String decisionBody;
  final String decisionTitleAr;
  final String decisionBodyAr;
  final Map<String, int> monthByMethod;
  const Dashboard({
    required this.todaySales,
    required this.monthSales,
    required this.monthGoal,
    required this.monthExpenses,
    required this.creditOutstanding,
    required this.lowStock,
    this.expiring = const [],
    required this.lastSales,
    required this.week,
    required this.decisionTitle,
    required this.decisionBody,
    this.decisionTitleAr = '',
    this.decisionBodyAr = '',
    this.monthByMethod = const {},
  });
  double get goalProgress =>
      monthGoal <= 0 ? 0 : (monthSales / monthGoal).clamp(0, 1);
}

class StoreException implements Exception {
  final String message;
  StoreException(this.message);
  @override
  String toString() => message;
}

class StoreDb {
  final Database db;
  StoreDb(this.db);

  static Future<StoreDb> open({String? path, bool seedDemo = true}) async {
    DatabaseFactory factory;
    String dbPath;
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      factory = databaseFactoryFfi;
    } else {
      factory = databaseFactory;
    }
    if (path != null) {
      dbPath = path;
    } else {
      final dir = await getApplicationDocumentsDirectory();
      dbPath = p.join(dir.path, 'store.db');
    }
    final database = await factory.openDatabase(dbPath,
        options: OpenDatabaseOptions(
            version: 3, onCreate: (d, v) => _create(d), onUpgrade: _upgrade));
    final store = StoreDb(database);
    if (seedDemo) await store.seedIfEmpty();
    return store;
  }

  /// In-memory database for tests / golden screenshots.
  static Future<StoreDb> inMemory({bool seedDemo = false}) async {
    sqfliteFfiInit();
    final database = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath,
        options: OpenDatabaseOptions(
            version: 3, onCreate: (d, v) => _create(d), onUpgrade: _upgrade));
    final store = StoreDb(database);
    if (seedDemo) await store.seedIfEmpty();
    return store;
  }

  static Future<void> _upgrade(Database d, int from, int to) async {
    if (from < 3) {
      final cols = await d.rawQuery('PRAGMA table_info(products)');
      if (!cols.any((c) => c['name'] == 'expiry_date')) {
        await d.execute('ALTER TABLE products ADD COLUMN expiry_date INTEGER');
      }
      await d.execute('''
        CREATE TABLE IF NOT EXISTS returns(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          sale_id INTEGER NOT NULL UNIQUE REFERENCES sales(id),
          amount INTEGER NOT NULL, method TEXT NOT NULL,
          created_at INTEGER NOT NULL)''');
    }
    if (from < 2) {
      await d.execute('''
        CREATE TABLE IF NOT EXISTS sale_payments(
          sale_id INTEGER NOT NULL REFERENCES sales(id),
          method TEXT NOT NULL, amount INTEGER NOT NULL)''');
      await d.execute(
          'INSERT INTO sale_payments(sale_id, method, amount) '
          'SELECT id, method, total FROM sales');
      for (final t in ['expenses', 'credit_payments']) {
        final cols = await d.rawQuery('PRAGMA table_info($t)');
        if (!cols.any((c) => c['name'] == 'method')) {
          await d.execute(
              "ALTER TABLE $t ADD COLUMN method TEXT NOT NULL DEFAULT 'cash'");
        }
      }
    }
  }

  static Future<void> _create(Database d) async {
    await d.execute('PRAGMA foreign_keys = ON');
    await d.execute('''
      CREATE TABLE products(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        barcode TEXT UNIQUE,
        purchase_price INTEGER NOT NULL DEFAULT 0,
        sell_price INTEGER NOT NULL,
        compare_at_price INTEGER,
        stock INTEGER NOT NULL DEFAULT 0,
        baseline_stock INTEGER NOT NULL DEFAULT 0,
        shelf TEXT,
        photo_path TEXT,
        vault INTEGER NOT NULL DEFAULT 0,
        expiry_date INTEGER,
        created_at INTEGER NOT NULL)''');
    await d.execute('''
      CREATE TABLE product_alt_names(
        product_id INTEGER NOT NULL REFERENCES products(id) ON DELETE CASCADE,
        alt_name TEXT NOT NULL)''');
    await d.execute('''
      CREATE TABLE customers(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL, phone TEXT,
        balance INTEGER NOT NULL DEFAULT 0)''');
    await d.execute('''
      CREATE TABLE suppliers(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL, phone TEXT)''');
    await d.execute('''
      CREATE TABLE sales(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        total INTEGER NOT NULL, method TEXT NOT NULL,
        customer_id INTEGER REFERENCES customers(id),
        created_at INTEGER NOT NULL)''');
    await d.execute('''
      CREATE TABLE sale_items(
        sale_id INTEGER NOT NULL REFERENCES sales(id),
        product_id INTEGER NOT NULL REFERENCES products(id),
        qty INTEGER NOT NULL, unit_price INTEGER NOT NULL,
        unit_cost INTEGER NOT NULL)''');
    await d.execute('''
      CREATE TABLE sale_payments(
        sale_id INTEGER NOT NULL REFERENCES sales(id),
        method TEXT NOT NULL, amount INTEGER NOT NULL)''');
    await d.execute('''
      CREATE TABLE purchases(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        supplier_id INTEGER NOT NULL REFERENCES suppliers(id),
        total INTEGER NOT NULL, status TEXT NOT NULL DEFAULT 'ordered',
        created_at INTEGER NOT NULL, received_at INTEGER)''');
    await d.execute('''
      CREATE TABLE purchase_items(
        purchase_id INTEGER NOT NULL REFERENCES purchases(id),
        product_id INTEGER NOT NULL REFERENCES products(id),
        qty INTEGER NOT NULL, unit_cost INTEGER NOT NULL)''');
    await d.execute('''
      CREATE TABLE expenses(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        label TEXT NOT NULL, amount INTEGER NOT NULL,
        method TEXT NOT NULL DEFAULT 'cash',
        created_at INTEGER NOT NULL)''');
    await d.execute('''
      CREATE TABLE credit_payments(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_id INTEGER NOT NULL REFERENCES customers(id),
        amount INTEGER NOT NULL,
        method TEXT NOT NULL DEFAULT 'cash',
        created_at INTEGER NOT NULL)''');
    await d.execute('''
      CREATE TABLE returns(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id INTEGER NOT NULL UNIQUE REFERENCES sales(id),
        amount INTEGER NOT NULL, method TEXT NOT NULL,
        created_at INTEGER NOT NULL)''');
    await d.execute('CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT)');
  }

  Future<String?> _meta(String k) async {
    final r = await db.query('meta', where: 'key=?', whereArgs: [k]);
    return r.isEmpty ? null : r.first['value'] as String?;
  }

  Future<void> _setMeta(String k, String v) => db.insert(
      'meta', {'key': k, 'value': v},
      conflictAlgorithm: ConflictAlgorithm.replace);

  // ---------- products ----------
  Future<int> addProduct({
    required String name,
    required int sellPrice,
    required int stock,
    int purchasePrice = 0,
    String? barcode,
    List<String> altNames = const [],
    String? shelf,
    String? photoPath,
    bool vault = false,
    DateTime? expiry,
  }) async {
    if (name.trim().isEmpty) throw StoreException('Product name is required');
    if (sellPrice <= 0) throw StoreException('Selling price is required');
    if (stock < 0) throw StoreException('Stock cannot be negative');
    try {
      return await db.transaction((txn) async {
        final id = await txn.insert('products', {
          'name': name.trim(),
          'barcode': (barcode == null || barcode.trim().isEmpty)
              ? null
              : barcode.trim(),
          'purchase_price': purchasePrice,
          'sell_price': sellPrice,
          'stock': stock,
          'baseline_stock': stock,
          'shelf': shelf,
          'photo_path': photoPath,
          'vault': vault ? 1 : 0,
          'expiry_date': expiry?.millisecondsSinceEpoch,
          'created_at': DateTime.now().millisecondsSinceEpoch,
        });
        for (final alt in altNames.where((a) => a.trim().isNotEmpty)) {
          await txn.insert('product_alt_names',
              {'product_id': id, 'alt_name': alt.trim()});
        }
        return id;
      });
    } on DatabaseException catch (e) {
      if (e.toString().contains('UNIQUE')) {
        throw StoreException('Barcode already registered');
      }
      rethrow;
    }
  }

  Product _rowToProduct(Map<String, Object?> r, List<String> alts) => Product(
        id: r['id'] as int,
        name: r['name'] as String,
        altNames: alts,
        barcode: r['barcode'] as String?,
        purchasePrice: r['purchase_price'] as int,
        sellPrice: r['sell_price'] as int,
        compareAtPrice: r['compare_at_price'] as int?,
        stock: r['stock'] as int,
        baselineStock: r['baseline_stock'] as int,
        shelf: r['shelf'] as String?,
        photoPath: r['photo_path'] as String?,
        vault: (r['vault'] as int) == 1,
        sold30: (r['sold30'] as int?) ?? 0,
        expiry: r['expiry_date'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(r['expiry_date'] as int),
      );

  Future<List<Product>> products(
      {String query = '', bool includeVault = false, bool onlyVault = false}) async {
    final since =
        DateTime.now().subtract(const Duration(days: 30)).millisecondsSinceEpoch;
    final q = '%${query.trim()}%';
    final rows = await db.rawQuery('''
      SELECT pr.*,
        COALESCE((SELECT SUM(si.qty) FROM sale_items si
                  JOIN sales s ON s.id = si.sale_id
                  WHERE si.product_id = pr.id AND s.created_at >= ?), 0) AS sold30
      FROM products pr
      WHERE ${onlyVault ? 'pr.vault = 1' : (includeVault ? '1=1' : 'pr.vault = 0')}
        AND (? = '%%' OR pr.name LIKE ? OR pr.barcode LIKE ?
             OR EXISTS (SELECT 1 FROM product_alt_names a
                        WHERE a.product_id = pr.id AND a.alt_name LIKE ?))
      ORDER BY sold30 DESC, pr.name''', [since, q, q, q, q]);
    final altRows = await db.query('product_alt_names');
    final alts = <int, List<String>>{};
    for (final a in altRows) {
      alts.putIfAbsent(a['product_id'] as int, () => []).add(a['alt_name'] as String);
    }
    return rows.map((r) => _rowToProduct(r, alts[r['id']] ?? [])).toList();
  }

  /// One-button fake/promotional discount: sets a "before" price so the
  /// current price shows as -20% (rounded to the nearest 50 piasters),
  /// or clears it when already on.
  Future<void> toggleFakeDiscount(int productId, {double percent = 0.20}) async {
    final rows = await db.query('products', where: 'id=?', whereArgs: [productId]);
    if (rows.isEmpty) throw StoreException('Product not found');
    final sell = rows.first['sell_price'] as int;
    final current = rows.first['compare_at_price'] as int?;
    final int? next = current != null
        ? null
        : ((sell / (1 - percent)) / 50).round() * 50;
    await db.update('products', {'compare_at_price': next},
        where: 'id=?', whereArgs: [productId]);
  }

  // ---------- sales ----------
  /// Atomic sale with split payment: stock check + decrement + sale rows
  /// + payment parts + credit balance in one transaction. The parts must
  /// add up to the invoice total exactly, or the whole sale rolls back.
  Future<int> sell(List<SaleLine> lines,
      {String? method,
      List<PaymentPart>? payments,
      int? customerId,
      DateTime? at}) async {
    if (lines.isEmpty) throw StoreException('Cart is empty');
    return db.transaction((txn) async {
      var total = 0;
      final priced = <(SaleLine, int, int, String, int)>[];
      for (final line in lines) {
        final rows =
            await txn.query('products', where: 'id=?', whereArgs: [line.productId]);
        if (rows.isEmpty) throw StoreException('Product not found');
        final r = rows.first;
        total += line.qty * (r['sell_price'] as int);
        priced.add((line, r['sell_price'] as int,
            r['purchase_price'] as int, r['name'] as String, r['stock'] as int));
      }
      final parts = payments ??
          [PaymentPart(method ?? Pay.cash, total)];
      if (parts.isEmpty || parts.any((x) => x.amount <= 0)) {
        throw StoreException('Payment parts must be positive');
      }
      if (parts.any((x) => !Pay.all.contains(x.method))) {
        throw StoreException('Unknown payment method');
      }
      final paidSum = parts.fold(0, (a, x) => a + x.amount);
      if (paidSum != total) {
        throw StoreException(
            'Payment parts ${egp(paidSum)} do not add up to ${egp(total)}');
      }
      final creditPart = parts
          .where((x) => x.method == Pay.credit)
          .fold(0, (a, x) => a + x.amount);
      if (creditPart > 0 && customerId == null) {
        throw StoreException('Choose a customer for credit');
      }
      for (final (line, _, _, name, stock) in priced) {
        if (line.qty > stock) {
          throw StoreException(
              'Only $stock left of $name — cannot sell ${line.qty}');
        }
        final updated = await txn.rawUpdate(
            'UPDATE products SET stock = stock - ? WHERE id = ? AND stock >= ?',
            [line.qty, line.productId, line.qty]);
        if (updated != 1) {
          throw StoreException('Stock changed for $name — try again');
        }
      }
      final saleId = await txn.insert('sales', {
        'total': total,
        'method': parts.first.method,
        'customer_id': customerId,
        'created_at': (at ?? DateTime.now()).millisecondsSinceEpoch,
      });
      for (final (line, price, cost, _, _) in priced) {
        await txn.insert('sale_items', {
          'sale_id': saleId,
          'product_id': line.productId,
          'qty': line.qty,
          'unit_price': price,
          'unit_cost': cost,
        });
      }
      for (final part in parts) {
        await txn.insert('sale_payments', {
          'sale_id': saleId,
          'method': part.method,
          'amount': part.amount,
        });
      }
      if (creditPart > 0) {
        await txn.rawUpdate(
            'UPDATE customers SET balance = balance + ? WHERE id = ?',
            [creditPart, customerId]);
      }
      return saleId;
    });
  }

  Future<List<SaleRow>> lastSales({int limit = 6}) async {
    final rows = await db.rawQuery('''
      SELECT s.id, s.total, s.method, s.created_at, c.name AS customer,
        (SELECT COALESCE(SUM(qty),0) FROM sale_items WHERE sale_id = s.id) AS items,
        (SELECT GROUP_CONCAT(method || ':' || amount, ',')
         FROM sale_payments WHERE sale_id = s.id) AS pays
      FROM sales s LEFT JOIN customers c ON c.id = s.customer_id
      ORDER BY s.created_at DESC, s.id DESC LIMIT ?''', [limit]);
    return rows
        .map((r) => SaleRow(
              id: r['id'] as int,
              total: r['total'] as int,
              method: r['method'] as String,
              payments: ((r['pays'] as String?) ?? '')
                  .split(',')
                  .where((x) => x.contains(':'))
                  .map((x) => PaymentPart(
                      x.split(':').first, int.parse(x.split(':').last)))
                  .toList(),
              customerName: r['customer'] as String?,
              items: r['items'] as int,
              at: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int),
            ))
        .toList();
  }

  // ---------- customers / credit ----------
  Future<int> addCustomer(String name, {String? phone}) async {
    if (name.trim().isEmpty) throw StoreException('Customer name is required');
    return db.insert('customers', {'name': name.trim(), 'phone': phone});
  }

  Future<List<Customer>> customers() async {
    final rows = await db.query('customers', orderBy: 'balance DESC, name');
    return rows
        .map((r) => Customer(
            id: r['id'] as int,
            name: r['name'] as String,
            phone: r['phone'] as String?,
            balance: r['balance'] as int))
        .toList();
  }

  Future<void> payCredit(int customerId, int amount,
      {String method = Pay.cash}) async {
    if (amount <= 0) throw StoreException('Amount must be positive');
    await db.transaction((txn) async {
      final rows =
          await txn.query('customers', where: 'id=?', whereArgs: [customerId]);
      if (rows.isEmpty) throw StoreException('Customer not found');
      final balance = rows.first['balance'] as int;
      if (amount > balance) {
        throw StoreException('Payment is more than the ${egp(balance)} owed');
      }
      await txn.rawUpdate(
          'UPDATE customers SET balance = balance - ? WHERE id = ?',
          [amount, customerId]);
      await txn.insert('credit_payments', {
        'customer_id': customerId,
        'amount': amount,
        'method': method,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
    });
  }

  // ---------- suppliers / purchases ----------
  Future<int> addSupplier(String name, {String? phone}) async {
    if (name.trim().isEmpty) throw StoreException('Supplier name is required');
    return db.insert('suppliers', {'name': name.trim(), 'phone': phone});
  }

  Future<List<Supplier>> suppliers() async {
    final rows = await db.query('suppliers', orderBy: 'name');
    return rows
        .map((r) => Supplier(
            id: r['id'] as int,
            name: r['name'] as String,
            phone: r['phone'] as String?))
        .toList();
  }

  /// Supplier is chosen at order time, not stored on the product.
  Future<int> placeOrder(int supplierId, List<SaleLine> lines) async {
    if (lines.isEmpty) throw StoreException('Order is empty');
    return db.transaction((txn) async {
      var total = 0;
      final priced = <(SaleLine, int)>[];
      for (final line in lines) {
        final rows =
            await txn.query('products', where: 'id=?', whereArgs: [line.productId]);
        if (rows.isEmpty) throw StoreException('Product not found');
        final cost = rows.first['purchase_price'] as int;
        total += line.qty * cost;
        priced.add((line, cost));
      }
      final id = await txn.insert('purchases', {
        'supplier_id': supplierId,
        'total': total,
        'status': 'ordered',
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      for (final (line, cost) in priced) {
        await txn.insert('purchase_items', {
          'purchase_id': id,
          'product_id': line.productId,
          'qty': line.qty,
          'unit_cost': cost,
        });
      }
      return id;
    });
  }

  Future<List<Map<String, Object?>>> openOrders() => db.rawQuery('''
      SELECT pu.id, pu.total, pu.created_at, su.name AS supplier,
        (SELECT COALESCE(SUM(qty),0) FROM purchase_items WHERE purchase_id = pu.id) AS items
      FROM purchases pu JOIN suppliers su ON su.id = pu.supplier_id
      WHERE pu.status = 'ordered' ORDER BY pu.created_at DESC''');

  Future<void> receiveOrder(int purchaseId) async {
    await db.transaction((txn) async {
      final rows =
          await txn.query('purchases', where: 'id=?', whereArgs: [purchaseId]);
      if (rows.isEmpty || rows.first['status'] != 'ordered') {
        throw StoreException('Order is not open');
      }
      final items = await txn.query('purchase_items',
          where: 'purchase_id=?', whereArgs: [purchaseId]);
      for (final it in items) {
        await txn.rawUpdate(
            'UPDATE products SET stock = stock + ?, '
            'baseline_stock = stock + ? WHERE id = ?',
            [it['qty'], it['qty'], it['product_id']]);
      }
      await txn.update(
          'purchases',
          {
            'status': 'received',
            'received_at': DateTime.now().millisecondsSinceEpoch
          },
          where: 'id=?',
          whereArgs: [purchaseId]);
    });
  }

  // ---------- expenses ----------
  Future<void> addExpense(String label, int amount,
      {String method = Pay.cash, DateTime? at}) async {
    if (label.trim().isEmpty || amount <= 0) {
      throw StoreException('Expense needs a label and a positive amount');
    }
    await db.insert('expenses', {
      'label': label.trim(),
      'amount': amount,
      'method': method,
      'created_at': (at ?? DateTime.now()).millisecondsSinceEpoch,
    });
  }

  // ---------- dashboard / decision engine ----------
  Future<Dashboard> dashboard() async {
    final now = DateTime.now();
    final dayStart = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    final monthStart = DateTime(now.year, now.month).millisecondsSinceEpoch;
    Future<int> sum(String sql, List<Object?> args) async {
      final r = await db.rawQuery(sql, args);
      return (r.first.values.first as int?) ?? 0;
    }

    final todaySales = await sum(
        'SELECT COALESCE(SUM(total),0) FROM sales WHERE created_at >= ?',
        [dayStart]);
    final monthSales = await sum(
        'SELECT COALESCE(SUM(total),0) FROM sales WHERE created_at >= ?',
        [monthStart]);
    final monthExpenses = await sum(
        'SELECT COALESCE(SUM(amount),0) FROM expenses WHERE created_at >= ?',
        [monthStart]);
    final credit = await sum(
        'SELECT COALESCE(SUM(balance),0) FROM customers', []);
    final goal = int.tryParse(await _meta('month_goal') ?? '') ?? 5000000;

    final all = await products(includeVault: true);
    final low = all.where((pr) => !pr.vault && pr.lowStock).toList()
      ..sort((a, b) => a.stockRatio.compareTo(b.stockRatio));

    final week = <DayBar>[];
    for (var i = 6; i >= 0; i--) {
      final d = DateTime(now.year, now.month, now.day - i);
      final from = d.millisecondsSinceEpoch;
      final to = d.add(const Duration(days: 1)).millisecondsSinceEpoch;
      final cash = await sum(
          "SELECT COALESCE(SUM(sp.amount),0) FROM sale_payments sp JOIN sales s ON s.id=sp.sale_id WHERE sp.method!='credit' AND s.created_at>=? AND s.created_at<?",
          [from, to]);
      final cred = await sum(
          "SELECT COALESCE(SUM(sp.amount),0) FROM sale_payments sp JOIN sales s ON s.id=sp.sale_id WHERE sp.method='credit' AND s.created_at>=? AND s.created_at<?",
          [from, to]);
      final exp = await sum(
          'SELECT COALESCE(SUM(amount),0) FROM expenses WHERE created_at>=? AND created_at<?',
          [from, to]);
      week.add(DayBar(d, cash, cred, exp));
    }

    // Calculation engine (not a talking AI): profit x velocity vs tied money.
    final visible = all.where((pr) => !pr.vault).toList();
    String title = 'Nothing urgent today';
    String body = 'Stock and credit look calm. Keep selling.';
    String titleAr = 'مفيش حاجة مستعجلة النهاردة';
    String bodyAr = 'المخزون والآجل هاديين. كمّل بيع.';
    if (low.isNotEmpty) {
      final pr = low.first;
      title = 'Order ${pr.name} now';
      body =
          '${pr.stock} left on shelf ${pr.shelf ?? '-'} (${pr.fastMoving ? 'fast mover, quarter rule' : 'slow mover, half rule'}). '
          'It sold ${pr.sold30} in 30 days at ${egp(pr.margin)} margin each.';
      titleAr = 'اطلب ${pr.name} دلوقتي';
      bodyAr =
          'فاضل ${pr.stock} على رف ${pr.shelf ?? '-'} (${pr.fastMoving ? 'سريع الحركة، قاعدة الربع' : 'بطيء الحركة، قاعدة النص'}). '
          'باع ${pr.sold30} في 30 يوم بهامش ${egp(pr.margin)} للواحدة.';
    } else if (visible.isNotEmpty) {
      final byScore = [...visible]..sort((a, b) =>
          (b.margin * b.sold30).compareTo(a.margin * a.sold30));
      final best = byScore.first;
      final dead = [...visible]
        ..sort((a, b) => b.tiedCapital.compareTo(a.tiedCapital));
      final stuck = dead.firstWhere((pr) => pr.sold30 <= 2 && pr.stock > 0,
          orElse: () => best);
      if (stuck.id != best.id && stuck.tiedCapital > 0) {
        title = 'Money is stuck in ${stuck.name}';
        body =
            '${egp(stuck.tiedCapital)} tied in ${stuck.stock} units, only ${stuck.sold30} sold in 30 days. '
            'Discount it or stop reordering. Best earner: ${best.name}.';
        titleAr = 'الفلوس محبوسة في ${stuck.name}';
        bodyAr =
            '${egp(stuck.tiedCapital)} مربوطة في ${stuck.stock} وحدة، وباع ${stuck.sold30} بس في 30 يوم. '
            'اعمل خصم أو وقّف الطلب. الأعلى ربحًا: ${best.name}.';
      } else {
        title = 'Push ${best.name}';
        body =
            'Highest profit x speed: ${best.sold30} sold in 30 days at ${egp(best.margin)} margin. '
            'Keep it stocked and visible.';
        titleAr = 'ركّز على ${best.name}';
        bodyAr =
            'الأعلى ربح × سرعة: باع ${best.sold30} في 30 يوم بهامش ${egp(best.margin)}. '
            'خليه متوفر وباين.';
      }
    }

    final byMethod = <String, int>{};
    final pmRows = await db.rawQuery(
        'SELECT sp.method AS m, SUM(sp.amount) AS v FROM sale_payments sp '
        'JOIN sales s ON s.id = sp.sale_id WHERE s.created_at >= ? '
        'GROUP BY sp.method',
        [monthStart]);
    for (final r in pmRows) {
      byMethod[r['m'] as String] = (r['v'] as int?) ?? 0;
    }
    final expRows = await db.rawQuery(
        'SELECT method AS m, SUM(amount) AS v FROM expenses '
        'WHERE created_at >= ? GROUP BY method',
        [monthStart]);
    for (final r in expRows) {
      byMethod['exp:${r['m']}'] = (r['v'] as int?) ?? 0;
    }

    return Dashboard(
      todaySales: todaySales,
      monthSales: monthSales,
      monthGoal: goal,
      monthExpenses: monthExpenses,
      creditOutstanding: credit,
      lowStock: low,
      expiring: all.where((pr) => pr.expiringSoon).toList(),
      lastSales: await lastSales(),
      week: week,
      decisionTitle: title,
      decisionBody: body,
      decisionTitleAr: titleAr,
      decisionBodyAr: bodyAr,
      monthByMethod: byMethod,
    );
  }

  Future<String> get storeName async =>
      await _meta('store_name') ?? '';
  Future<void> setStoreName(String v) => _setMeta('store_name', v.trim());
  Future<List<String>> get enabledMethods async {
    final v = await _meta('enabled_methods');
    if (v == null || v.isEmpty) return Pay.paid;
    return v.split(',').where(Pay.paid.contains).toList();
  }

  Future<void> setEnabledMethods(List<String> v) =>
      _setMeta('enabled_methods', v.join(','));

  /// Return with invoice, intact product, within 14 days: restocks items,
  /// refunds by the chosen method, and reverses any credit part.
  Future<void> returnSale(int saleId,
      {required bool intact, String method = Pay.cash}) async {
    if (!intact) {
      throw StoreException('Damaged products cannot be returned');
    }
    await db.transaction((txn) async {
      final rows =
          await txn.query('sales', where: 'id=?', whereArgs: [saleId]);
      if (rows.isEmpty) throw StoreException('Invoice not found');
      final sale = rows.first;
      final at = DateTime.fromMillisecondsSinceEpoch(sale['created_at'] as int);
      if (DateTime.now().difference(at).inDays > 14) {
        throw StoreException('Return window is 14 days from the invoice');
      }
      final done =
          await txn.query('returns', where: 'sale_id=?', whereArgs: [saleId]);
      if (done.isNotEmpty) throw StoreException('Already returned');
      final items = await txn
          .query('sale_items', where: 'sale_id=?', whereArgs: [saleId]);
      for (final it in items) {
        await txn.rawUpdate('UPDATE products SET stock = stock + ? WHERE id = ?',
            [it['qty'], it['product_id']]);
      }
      final creditPart = Sqflite.firstIntValue(await txn.rawQuery(
              "SELECT COALESCE(SUM(amount),0) FROM sale_payments WHERE sale_id=? AND method='credit'",
              [saleId])) ??
          0;
      if (creditPart > 0 && sale['customer_id'] != null) {
        await txn.rawUpdate(
            'UPDATE customers SET balance = MAX(balance - ?, 0) WHERE id = ?',
            [creditPart, sale['customer_id']]);
      }
      await txn.insert('returns', {
        'sale_id': saleId,
        'amount': sale['total'],
        'method': method,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
    });
  }

  /// Full JSON backup of every table, for file/email keeping.
  Future<String> exportBackup() async {
    final tables = [
      'products', 'product_alt_names', 'customers', 'suppliers', 'sales',
      'sale_items', 'sale_payments', 'purchases', 'purchase_items',
      'expenses', 'credit_payments', 'returns', 'meta'
    ];
    final out = <String, Object?>{'app': 'store', 'version': 3};
    for (final t in tables) {
      out[t] = await db.query(t);
    }
    return const JsonEncoder.withIndent('  ').convert(out);
  }

  Future<String> get logoChoice async =>
      await _meta('logo_variant') ?? 'auto';
  Future<void> setLogoChoice(String v) => _setMeta('logo_variant', v);
  Future<String> get locale async => await _meta('locale') ?? 'ar';
  Future<void> setLocale(String v) => _setMeta('locale', v);

  Future<void> setMonthGoal(int piasters) =>
      _setMeta('month_goal', '$piasters');

  Future<bool> get isDemoData async => (await _meta('demo')) == '1';

  Future<void> clearAllData() async {
    await db.transaction((txn) async {
      for (final t in [
        'returns', 'sale_payments', 'sale_items', 'sales', 'purchase_items', 'purchases',
        'credit_payments', 'expenses', 'product_alt_names',
        'products', 'customers', 'suppliers'
      ]) {
        await txn.delete(t);
      }
    });
    await _setMeta('demo', '0');
    await _setMeta('seeded', '1'); // never reseed after a clear
  }

  /// Small realistic seed so the app can be tried immediately.
  /// Marked as demo in meta and clearable from Reports.
  Future<void> seedIfEmpty() async {
    if (await _meta('seeded') != null) return;
    final count = Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM products')) ??
        0;
    if (count > 0) return;
    await _setMeta('seeded', '1');
    await _setMeta('demo', '1');

    final supplierA = await addSupplier('Delta Wholesale', phone: '01000000001');
    await addSupplier('Nile Distribution', phone: '01000000002');
    final ahmed = await addCustomer('Ahmed Samy', phone: '01100000001');
    final mona = await addCustomer('Mona Adel', phone: '01100000002');
    await addCustomer('Karim Nasser');

    // name, alt, barcode, buy, sell, stock, shelf, vault
    final seed = <(String, String?, String, int, int, int, String, bool)>[
      ('Sugar 1kg', 'sokkar', '6221001001', 3200, 3800, 14, 'A1', false),
      ('Rice 1kg', 'roz', '6221001002', 2800, 3400, 60, 'A1', false),
      ('Cooking Oil 1L', 'zeit', '6221001003', 7200, 8500, 9, 'A2', false),
      ('Tea 250g', 'shai', '6221001004', 5500, 6500, 40, 'A2', false),
      ('Cotton Roll', 'soft band', '6221001005', 4500, 6000, 25, 'B1', false),
      ('Milk 1L', 'laban', '6221001006', 3800, 4500, 30, 'C1', false),
      ('Eggs 30', 'beid', '6221001007', 14000, 16000, 12, 'C1', false),
      ('Pasta 400g', 'makarona', '6221001008', 1800, 2400, 80, 'A3', false),
      ('Soap Bar', 'saboun', '6221001009', 1200, 1800, 50, 'B2', false),
      ('Imported Chocolate', null, '6221001010', 9000, 13000, 20, 'V1', true),
    ];
    final ids = <String, int>{};
    for (final (name, alt, barcode, buy, sellPrice, stock, shelf, vault)
        in seed) {
      ids[name] = await addProduct(
        name: name,
        sellPrice: sellPrice,
        purchasePrice: buy,
        stock: stock + 40, // headroom so seeded sales do not empty shelves
        barcode: barcode,
        altNames: alt == null ? [] : [alt],
        shelf: shelf,
        vault: vault,
      );
    }
    // Baseline reflects the shelf level the owner aims for, so the
    // quarter/half strip has something real to compare against.
    for (final (name, _, _, _, _, stock, _, _) in seed) {
      await db.update('products', {'baseline_stock': stock + 40},
          where: 'id=?', whereArgs: [ids[name]]);
    }

    final now = DateTime.now();
    // Past sales for velocity + chart (real rows through the same sell path).
    final plan = <(int, String, int, String, int?)>[
      // daysAgo, product, qty, method, customer
      (4, 'Sugar 1kg', 8, 'cash', null),
      (4, 'Rice 1kg', 5, 'cash', null),
      (3, 'Cooking Oil 1L', 6, 'cash', null),
      (3, 'Milk 1L', 10, 'credit', ahmed),
      (2, 'Sugar 1kg', 12, 'cash', null),
      (2, 'Pasta 400g', 9, 'cash', null),
      (1, 'Eggs 30', 4, 'credit', mona),
      (1, 'Tea 250g', 6, 'cash', null),
      (0, 'Sugar 1kg', 6, 'cash', null),
      (0, 'Cotton Roll', 3, 'cash', null),
      (0, 'Milk 1L', 8, 'cash', null),
    ];
    for (final (daysAgo, name, qty, method, customer) in plan) {
      await sell([SaleLine(ids[name]!, qty)],
          method: method,
          customerId: customer,
          at: now.subtract(Duration(days: daysAgo, hours: 2)));
    }
    // Bring two fast movers near their quarter line so the strip is visible.
    await db.update('products', {'stock': 12},
        where: 'id=?', whereArgs: [ids['Sugar 1kg']]);
    await db.update('products', {'stock': 11},
        where: 'id=?', whereArgs: [ids['Cooking Oil 1L']]);

    await db.update(
        'products',
        {
          'expiry_date': now
              .add(const Duration(days: 9))
              .millisecondsSinceEpoch
        },
        where: 'id=?',
        whereArgs: [ids['Milk 1L']]);
    await db.update(
        'products',
        {
          'expiry_date': now
              .add(const Duration(days: 21))
              .millisecondsSinceEpoch
        },
        where: 'id=?',
        whereArgs: [ids['Eggs 30']]);
    await addExpense('Electricity', 45000,
        at: now.subtract(const Duration(days: 2)));
    await addExpense('Transport', 12000,
        at: now.subtract(const Duration(days: 1)));
    await placeOrder(supplierA, [SaleLine(ids['Sugar 1kg']!, 40)]);
  }
}
