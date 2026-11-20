#!/usr/bin/env bash
# Builds the website, wallet and POS app and publishes them to the gh-pages branch.
# Live at https://<user>.github.io/<repo>/  (web), /wallet/ and /pos/.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
REPO_NAME="$(basename "$(git -C "$ROOT" rev-parse --show-toplevel)")"
BASE="/$REPO_NAME"
SITE="$(mktemp -d)"

echo "Building website…"
(cd "$ROOT/bpay/web" && npm ci --silent && BASE_PATH="$BASE" npx next build)
cp -R "$ROOT/bpay/web/out/." "$SITE/"

echo "Building wallet…"
(cd "$ROOT/bpay/wallet_app" && flutter pub get >/dev/null && flutter build web --release --base-href "$BASE/wallet/")
mkdir -p "$SITE/wallet" && cp -R "$ROOT/bpay/wallet_app/build/web/." "$SITE/wallet/"

echo "Building POS…"
(cd "$ROOT/bpay/pos_app" && flutter pub get >/dev/null && flutter build web --release --base-href "$BASE/pos/")
mkdir -p "$SITE/pos" && cp -R "$ROOT/bpay/pos_app/build/web/." "$SITE/pos/"

touch "$SITE/.nojekyll"

echo "Publishing to gh-pages…"
REMOTE="$(git -C "$ROOT" remote get-url origin)"
cd "$SITE"
git init -q -b gh-pages
git add -A
git commit -q -m "Deploy $(date -u +%Y-%m-%dT%H:%MZ)"
git push -q -f "$REMOTE" gh-pages
rm -rf "$SITE"
echo "Done."
