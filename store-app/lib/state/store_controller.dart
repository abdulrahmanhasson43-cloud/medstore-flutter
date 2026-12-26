import 'package:flutter/foundation.dart';

import '../data/db.dart';
import '../theme/tokens.dart';

class StoreController extends ChangeNotifier {
  final StoreDb store;
  StoreController(this.store);

  Dashboard? dashboard;
  List<Product> products = [];
  List<Product> vaultProducts = [];
  List<Customer> customers = [];
  List<Supplier> suppliers = [];
  List<Map<String, Object?>> openOrders = [];
  bool demoData = false;
  String storeName = '';
  List<String> enabledMethods = const ['cash', 'ewallet', 'instapay'];
  String logoChoice = 'auto';
  String get logoVariant =>
      logoChoice == 'auto' ? seasonalLogo(DateTime.now()) : logoChoice;
  bool loading = true;

  /// Arabic is the default (owner asked Arabic first, then both).
  bool ar = true;
  String t(String en, String arText) => ar ? arText : en;

  Future<void> setArabic(bool value) async {
    ar = value;
    T.arabic = value;
    moneyArabic = value;
    await store.setLocale(value ? 'ar' : 'en');
    notifyListeners();
  }

  Future<void> refresh() async {
    ar = await store.locale != 'en';
    T.arabic = ar;
    moneyArabic = ar;
    dashboard = await store.dashboard();
    products = await store.products();
    vaultProducts = await store.products(onlyVault: true);
    customers = await store.customers();
    suppliers = await store.suppliers();
    openOrders = await store.openOrders();
    demoData = await store.isDemoData;
    storeName = await store.storeName;
    enabledMethods = await store.enabledMethods;
    logoChoice = await store.logoChoice;
    T.logoVariant = logoVariant;
    loading = false;
    notifyListeners();
  }
}


/// Approximate arithmetic Hijri date (month, day) for seasonal switching.
(int, int) hijriApprox(DateTime date) {
  final jd = date.toUtc().difference(DateTime.utc(622, 7, 16)).inDays;
  final year = (30 * jd) ~/ 10631;
  var remaining = jd - ((year * 10631) ~/ 30);
  var month = 1;
  while (month <= 12) {
    final len = month.isOdd ? 30 : 29;
    if (remaining < len) break;
    remaining -= len;
    month++;
  }
  return (month.clamp(1, 12), remaining + 1);
}

String seasonalLogo(DateTime now) {
  final (hm, hd) = hijriApprox(now);
  if (hm == 9) return 'ramadan';
  if (hm == 10 && hd <= 3) return 'eid_fitr';
  if (hm == 12 && hd >= 10 && hd <= 13) return 'eid_adha';
  if ((now.month == 12 && now.day >= 25) ||
      (now.month == 1 && now.day <= 7)) {
    return 'new_year';
  }
  if (now.month >= 6 && now.month <= 8) return 'summer';
  if (now.month == 12 || now.month <= 2) return 'winter';
  return 'base';
}
