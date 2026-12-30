# Tyre It User Application

The customer app only. Vendor app, backend and dashboard are sibling folders (see `../CLAUDE.md`).

## Layout

- `flutter_app/` is the current build: one codebase for the client website and the Android APK. Commands are in `flutter_app/README.md`. Toolchain: `C:\Tools\flutter`, `C:\Tools\jdk-17.0.21.1+2`. No Android emulator: build and test on Flutter web, then hand over the APK.
- `app/` is the older React + Vite version, kept as a behaviour reference only.
- `design/` holds mockups, style concepts and generated assets.
- `deliver/` holds `TyreIt.apk` and `TyreIt-website.zip` (version 0.2.0).

The project moved here on 2026-12-30 from `Desktop\tyre-it user_aplication`. Flutter and Gradle caches (`flutter_app/build`, `.dart_tool`) may still hold the old path, so run `flutter clean` before the next build. The new path is longer, so watch for Windows long-path errors in Android builds.

Payment, OTP, scan, stock and pickup record are simulated. Prices, fitment, fees and policy text are sample data awaiting the client.

## Decisions from the user

- Style: Colour Blocks base, the spinning tyre from Tyre Dial, doodle art and doodle text as an accent only. Reddish with tyre black, a few more colours, clean.
- Rejected: Red Road, Chalk Pit, Horn OK, and a whole app in sketch style.
- Heavy, precise motion; very easy to use; branding everywhere.
- Phones keep the side menu with picture icons AND four always-visible bottom icons (Home, Shop, Orders, Account). Never remove them.
- The tyre dot in the logo always spins, everywhere (van and shop sign too). Every section's background moves.
- Cards tell animated stories with whole cars and people. Helper pages must be informative, not only pretty.
- Show product tyres without alloy wheels.

## Where the last chat finished (handover, pasted by the user)

The four icons are back at the bottom with names under them; the side menu and footer are unchanged.

- The bar looks like the side of a car. One tyre sits in a wheel arch on the current place. Tapping another icon rolls the tyre there, the arch moves with it, and the icon lands in the middle of the tyre.
- Orders shows a number for orders still on the way.
- Tapping the current icon in Home or Shop returns to the top.
- The bar stays on inner pages (cart, help, warranty). It hides on checkout, payment, login, camera, and pages with their own main button such as "Add to cart". On computers there is no bottom bar because the side menu is always open.
- Fixed three Hindi text overlaps on small phones: shop title, "I know my size" card, warranty banner.
- Reported checks: all page tests (168) and rules tests (37) passed, all 8 customer journeys passed on the finished website, the bar was checked on small phone, normal phone and tablet.
- **Not checked:** the Android app has not been run on a real phone. The user should check the bar sits well above the phone's own navigation buttons. Install the new APK over the old one.
