# Nuqta — offline store app (Arabic default, English included)

Whole-app design follows the owner's reference files token-by-token
(warm cream #FFEDD7 on walnut #100904, bark #382416 surfaces, cork
#40372E hairlines, driftwood #6C5F51, ember #DC5000 rare accent;
see DESIGN-SPEC.md).

## What works

- **SQLite on the device, no server.** Money is integer piasters;
  sales are atomic transactions (stock check + decrement + invoice +
  credit balance in one transaction, overselling rolls back).
- **Today** — low-stock alert first, sales today, month goal,
  income/expenses, stacked week chart (cash/credit/expenses), latest
  invoices, credit outside, calculated "decision of the day"
  (profit x speed vs money tied in stock — calculation, not a chatbot).
- **Sell** — best sellers first, search by name / alternate name
  (try "soft band") / barcode, tap to add, total on the charge
  button, cash or credit. Vault products never appear here.
- **Inventory** — add product (name, sell price, stock mandatory;
  buy price, unique barcode, alternate names, shelf, vault optional),
  low-stock strip (fast movers warn at a quarter, slow at a half)
  with order list, supplier chosen at order time, place order ->
  receive -> stock increases. One-button -20% discount. Vault toggle.
- **Credit** — customers, balances, payments (overpayment rejected).
- **Reports** — month totals, money tied in stock, decision, add
  expense, set month goal, clear demo data.

First run seeds small realistic demo data (marked "Demo data");
clear it from Reports to start real. It never reseeds after a clear.

Mobile is one frame on one off-white background with a floating
bottom bar — mobile-first, not a shrunk desktop. Desktop uses the
same system, sections and order with pill navigation.

## Run / test / build

```bash
export PATH=$HOME/flutter/bin:$PATH
cd ~/workspace/store-app-100/store-app
flutter pub get
flutter run              # Android
flutter run -d windows   # Windows, same design
flutter test             # 10 cycle tests + 2 golden screenshots
flutter build apk --release   # needs JDK 17 + Android SDK
# Note: on this machine JDK 17 + Android SDK 36 are present, but the
# Gradle wrapper/artifact download failed on the network, so no APK
# was produced here. Code analyzes clean; all 12 tests pass.
```

Screenshots: `screenshots/desktop.png` (1440x1080),
`screenshots/mobile.png` (390x844), from the real code, seeded data.

## Not built yet

Barcode camera scanning, product photos (field exists), thermal
printing, WhatsApp order sending, email backup, worker PIN/QR,
returns, expiry tracking, Arabic version.
