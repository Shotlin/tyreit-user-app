# Tyre It

One Flutter codebase for the Android app and the website.

## Run and build

    export PATH="/c/Tools/flutter/bin:$PATH"
    flutter run -d chrome                                                             # develop
    flutter build web --release --no-web-resources-cdn                                # website, in build/web
    flutter build apk --release --target-platform android-arm64,android-arm           # phone app

For a website that is not at the root of its domain add `--base-href /folder/`.

## Connected to the backend

Add `--dart-define=API_URL=<server address>` to either build and the app takes its catalogue, sign-in, prices, times and orders from `Tyre It Backend`. Without it the sample app is built. Payments are the server's test payments, and the screens say so.

The order journey against a local backend (its address is `http://localhost:4400`; it must return sign-in codes):

    flutter test test/live_test.dart --dart-define=API_URL=http://localhost:4400

## Check

    flutter test                          # rules, and every page at three sizes, in Hindi and with less motion
    cd webtest && sh build.sh             # website build the scripts below use
    node flows.mjs showroom               # also: pickup delivery ask cancel car help trouble client
    node smooth.mjs 390 844 4             # frame times over the whole home page
    python webtest/untranslated.py        # English text without Hindi

The browser scripts use the installed Chrome and Playwright from `../app/node_modules`.

## Where things are

- `lib/data`: tyres, cars, PIN codes, fees, Hindi. All of it is sample data.
  Service partners and areas are in `partners.dart`; their phone numbers are demo numbers.
- `lib/core`: store, business rules, order actions, invoices, photo reading.
- `lib/ui`: colours, motion, shared widgets, logo.
- `lib/screens`: home, shop, find, buy, orders, extra (new features), account.

## Test switches

The "Demo controls" in Account (fail a payment, move an order on) show only in debug builds, or with
`--dart-define=DEMO=true`. Never pass that to a build for customers.

## Before launch

- `lib/core/actions.dart` `server()` stands in for the real backend; replace it with API calls, and `place`/`settle` with the payment gateway.
- Car sizes in `lib/data/vehicles.dart` need maker-approved data.
- Release signing: `android/app/build.gradle.kts` still uses the debug key. The Play Store needs your own.
- Real service partner numbers and addresses, grievance officer, privacy text and the referral reward are marked as open in `lib/data/config.dart` and on screen.
