# Prawin Cell Zone — Flutter starter

This is the first runnable starter milestone for the Prawin Cell Zone shop-management app.

## Included now
- Flutter app shell for Android, Windows 10/11 (subject to Flutter's supported Windows build environment)
- Responsive navigation and dashboard
- Local SQLite database
- Inventory items with model/colour variants, purchase/selling price, quantity and reorder level
- Search inventory and manually adjust stock
- Repair job cards with unique job codes, customer/device/issue/condition, estimate, advance and status updates
- Ten repair categories

## Not included yet
This is **not yet a complete production system**. Billing/GST, supplier/customer ledgers, employee login and permissions, expense/profit reports, repair parts auto-deduction, printing, WhatsApp sending, cloud backup, multi-device sync, encrypted backup and production deployment still need implementation and testing.

## Run on Android
1. Install Flutter SDK and Android Studio.
2. Extract this project.
3. In the project folder run:
   ```bash
   flutter pub get
   flutter run
   ```
4. To build an APK:
   ```bash
   flutter build apk --release
   ```
   APK output: `build/app/outputs/flutter-apk/app-release.apk`

## Run on Windows 10/11
1. Install Flutter SDK and Visual Studio 2022 with **Desktop development with C++**.
2. Enable Windows desktop:
   ```bash
   flutter config --enable-windows-desktop
   flutter create --platforms=windows .
   flutter pub get
   flutter run -d windows
   ```
3. Build:
   ```bash
   flutter build windows --release
   ```

## Data note
The app stores records locally in SQLite on the device. This starter does not yet sync between devices. Back up the database before testing with important records. Do not use it for live shop accounting until the remaining modules, security, backups and GST calculations are implemented and verified.
