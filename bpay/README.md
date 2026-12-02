# BPay apps

No backend. Every app starts with sample data and saves changes on the device.
None of the apps show test codes or "demo" labels; the codes and hidden shortcuts are listed here.

| Folder | What | Tech | Storage |
| --- | --- | --- | --- |
| `wallet_app/` | BPay Wallet (customer app) | Flutter 3.41 | `shared_preferences` (localStorage on web, app storage on phones) |
| `pos_app/` | BPay POS (shop terminal app for vendors) | Flutter 3.41 | `shared_preferences` |
| `web/` | BPay Admin (`/admin`) and BPay for Business (`/business`) | Next.js 15, React 19, TypeScript | Browser `localStorage`, shared by both sites |

## Run the wallet

```bash
cd wallet_app
flutter run            # pick a phone/simulator, or: flutter run -d chrome
flutter test           # store rules: Thumb Pay limits, PIN, freeze, persistence
```

Codes: passcode `123456`, BPay PIN `1234`, OTP `000000`.

Every money action creates a stored transaction and updates balances: Top Up (Raast, card, cash),
Send (BPay or bank), Withdraw, Request, Mobile Load, Bills, Savings Pot.

**Developer options (hidden):** Profile → tap the version line 7 times. From there you can trigger an
incoming Raast transfer, a cash deposit, a shop terminal payment (type the shop, amount, PIN and finger),
a suspicious payment alert, money from a friend, thumb registration, and reset all app data.
An IBAN ending in `0000` returns a title mismatch when adding a bank.

## Run the shop POS app

```bash
cd pos_app
flutter run            # or: flutter run -d chrome
flutter test
```

Activation codes: `7K4-29Q` (Hassan Medical Store, new and empty) or `AMG-042` (Al-Madina General Store, with some history).
Shop PIN `0000` (refunds, settings, unlock, clearing data). Customer BPay PIN `1234`.

Customers are found by mobile number: Ahmed `0300 1234567`, Fatima `0321 4567890`, Usman `0333 9876543`,
Ayesha `0345 1122334` (not registered), Bilal `0301 5566778` (frozen).

- **Sale:** type the amount, then tap the fingerprint sensor (on a phone or browser the tap stands in for the thumb). The thumb identifies the customer, so no mobile number is needed: a tap matches Ahmed. **Long-press** the sensor to use the duress finger (Fatima's): it looks approved but the money is held. **Double-tap** simulates a thumb that isn't recognised. Up to Rs 5,000 is thumb only, Rs 5,001 to 25,000 asks the customer's PIN, anything above is refused. Frozen, not registered, over-limit and low-balance customers are declined.
- **Cash:** agent withdrawals and deposits, with a cash-drawer count and commission.
- **History:** search, receipt, reprint, refund (needs the shop PIN).
- **Today:** sales by hour and tonight's settlement (sales − 1% fee + commission ± cash).
- **Settings:** terminal health, sensor test, register a customer's fingers (by mobile number), change shop PIN, lock, clear terminal data, deactivate.

## Run the websites

```bash
cd web
npm install
npm run dev            # http://localhost:3000
```

Codes: admin 2FA `000000` (any password of 4+ characters), merchant OTP `000000`, customer PIN `1234`.

Hidden shortcut: on `/business/apply`, tap the "Step X of 6" label 5 times to fill in Hassan Medical Store's details.
An IBAN ending in `0000` returns a title mismatch.

End-to-end flow (open two tabs, they stay in sync):

1. `/business/apply` → tap the step label 5 times → submit. Hassan Medical Store gets `BPM-2026-11-0873`.
2. `/admin/onboarding` → open it → pass the photo review, tick the checklist → **Approve**.
3. Terminals → Inventory & dispatch → **Assign and pack** → **Generate code** (`7K4-29Q`) → Shipped → Delivered.
4. Back on `/business/status`, type the code to activate the terminal.
5. Record payments in Admin → Transactions → **Record payment**; they appear in the live feed, merchant and customer pages.

Admin → Transactions → **Record payment** records a payment for any customer and merchant
and runs the platform rules (frozen or blocked customers, suspended merchants, locked terminals,
PIN above Rs 5,000, Rs 25,000 cap, daily limits, balance, device blocklist). Freezes, locks,
suspensions, refunds, plans, limits and templates all save and show up everywhere.
Admin settings → **System** has the live payment feed switch and "Reset all data". Limit changes need a second Super Admin email (any other `@bpay.pk` address).
