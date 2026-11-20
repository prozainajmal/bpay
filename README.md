# BPay

Pay at shops with your thumb. This repo has the BPay customer wallet, the shop POS app,
the BPay Admin portal and BPay for Business.

## Live

- Home: https://prozainajmal.github.io/bpay/
- BPay for Business: https://prozainajmal.github.io/bpay/business/
- BPay Admin: https://prozainajmal.github.io/bpay/admin/
- BPay Wallet (mobile app): https://prozainajmal.github.io/bpay/wallet/
- BPay POS (shop app): https://prozainajmal.github.io/bpay/pos/

Everything runs in the browser and saves to that browser's local storage. There is no server.

## Projects

| Folder | What | Tech |
| --- | --- | --- |
| `bpay/wallet_app` | BPay Wallet, customer app | Flutter |
| `bpay/pos_app` | BPay POS, shop terminal app | Flutter |
| `bpay/web` | BPay Admin and BPay for Business | Next.js |

Codes, hidden shortcuts and how to run each project locally: [bpay/README.md](bpay/README.md).

## Publish changes

```bash
./deploy.sh
```

Builds all three and pushes them to the `gh-pages` branch, which GitHub Pages serves.
