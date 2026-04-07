# Inventory Management - Mobile App

A Flutter-based Android mobile application for inventory management. This is the mobile companion to the [desktop application](../inventory-management).

## Features

- **Dashboard** — Overview metrics, revenue charts, low stock alerts
- **Products** — Full product catalog with image support, unit conversions, categories
- **Purchases** — Record purchases with multi-item entry and additional cost distribution
- **Sales** — Record sales with stock validation and inventory deduction
- **Inventory** — Real-time stock levels with search, filter, and CSV export
- **Reports** — Daily summary, profit per product, low stock, purchase history
- **Backups** — Manual/auto backup with ZIP, restore, Google Drive sync
- **Settings** — Dark/light theme, backup management

## Tech Stack

- **Flutter** (Dart)
- **sqflite** — SQLite database (compatible with desktop app)
- **Riverpod** — State management
- **GoRouter** — Navigation
- **fl_chart** — Charts and visualizations
- **Material Design 3** — Dark and light themes

## Getting Started

```bash
# Install dependencies
flutter pub get

# Run on connected device/emulator
flutter run

# Build APK
flutter build apk
```

## Backup Compatibility

Backups (ZIP containing `inventory.db`) are cross-compatible between the desktop and mobile versions. You can create a backup on desktop and restore it on mobile, and vice versa.

## Database

Uses the identical SQLite schema as the desktop application with 10 tables and 3 migration versions.
