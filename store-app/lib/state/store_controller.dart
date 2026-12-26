import 'package:flutter/foundation.dart';

import '../data/db.dart';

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
  bool loading = true;

  Future<void> refresh() async {
    dashboard = await store.dashboard();
    products = await store.products();
    vaultProducts = await store.products(onlyVault: true);
    customers = await store.customers();
    suppliers = await store.suppliers();
    openOrders = await store.openOrders();
    demoData = await store.isDemoData;
    loading = false;
    notifyListeners();
  }
}
