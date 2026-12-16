#!/bin/sh
# Run from any directory. Share the machine with the editor and emulator.
set -eu
cd "$(dirname "$0")/.."

if [ "${1:-}" = quick ]; then
  shift
  set -- test/finance/money_test.dart test/finance/pricing_test.dart \
    test/billing/bill_totals_test.dart test/checkout/checkout_code_test.dart \
    test/checkout/checkout_settlement_test.dart "$@"
fi

exec nice -n 12 flutter test --no-pub --concurrency=1 "$@"
