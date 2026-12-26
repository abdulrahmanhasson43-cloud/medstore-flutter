/// Payment methods, simplified per owner: e-wallets, InstaPay, cash,
/// plus credit. Split payment can mix any of them in one invoice.
abstract final class Pay {
  static const cash = 'cash';
  static const ewallet = 'ewallet';
  static const instapay = 'instapay';
  static const credit = 'credit';

  static const all = [cash, ewallet, instapay, credit];
  static const paid = [cash, ewallet, instapay];

  static String label(String method, bool ar) => switch (method) {
        ewallet => ar ? 'محافظ إلكترونية' : 'E-wallets',
        instapay => 'InstaPay',
        credit => ar ? 'آجل' : 'Credit',
        _ => ar ? 'كاش' : 'Cash',
      };
}

class PaymentPart {
  final String method;
  final int amount; // piasters
  const PaymentPart(this.method, this.amount);
}
