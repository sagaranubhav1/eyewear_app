# Lumen Optical

Cross-platform eyewear shop management for **web, Android and iOS**. Built with Flutter, Clean Architecture, SOLID boundaries and Riverpod.

Lumen covers the full optical workflow used by modern stores: prescription capture, bundled frame + lens sales, deposits, lab jobs, collections, repairs, inventory, purchasing, cash-up and reporting.

## Run

```bash
flutter pub get
flutter run -d chrome
flutter run -d android
flutter run -d ios
```

## Demo sign-in

| Role | PIN |
| --- | --- |
| Owner · Asha Mehta | 1111 |
| Manager · Rohan Kapoor | 2222 |
| Optometrist · Dr. Nisha Verma | 3333 |
| Dispenser · Kabir Shah | 4444 |
| Technician · Meera Iyer | 5555 |

## Architecture

```
lib/
  core/           theme, errors, optical math, formatters
  domain/         entities, repository contracts
  data/           Hive local store, seed data, repository implementation
  presentation/   Riverpod state, go_router, feature screens
```

- **Domain** holds shop rules and entities with no Flutter UI.
- **Data** persists a JSON snapshot locally so the counter keeps working offline.
- **Presentation** talks to repository contracts through Riverpod notifiers.

## Features

- Role-based staff PIN login
- Dashboard for sales, lab jobs, balances, recalls and low stock
- POS for counter sales and prescription orders with deposits
- Billing and sales register with GST invoices, payment history, refunds and outstanding dues
- Customer records with spectacle and contact-lens Rx history
- Lab kanban: draft → sent → in lab → QC → ready → collected, plus remake
- Collections with outstanding balances
- Repair tickets and warranty decisions
- Variant inventory, stock adjustments and low-stock alerts
- Suppliers and purchase-order receiving
- Appointments diary
- Cash drawer, expenses and expected cash
- Reports and audit trail
- Optical tools: transposition, spherical equivalent, vertex, Prentice, blank size
- Face size scan: camera or photo measure of PD and face width, then frame-size recommendations
- Command search (`Ctrl/Cmd + K`)

## Tests

```bash
flutter test
flutter analyze
```
