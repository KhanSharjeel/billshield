# BillShield — Complete Technical Documentation, Source Code Explanation & Viva Preparation
**Students:** Sharjeel Khan (53099) & Hassan Malik (65963)  
**Section:** BSSE5-2  
**University:** Riphah International University  
**Course:** Mobile Application Development  
**Production Website:** https://billshield-pk.vercel.app  
**GitHub Repository:** https://github.com/KhanSharjeel/billshield  

---

## PART 1 — Project Overview
BillShield is an advanced offline-first cross-platform mobile and web application designed to forecast and simulate electricity bills for households across 10 major distribution companies (DISCOs) in Pakistan under NEPRA tariff regulations.

### Real-World Problems Solved
- Progressive slab jumps over the 200 kWh threshold.
- Opaque utility billing structures with FPA, QTA, PTV fee, and 18% GST.
- High peak hours TOU surcharges (Rs. 48.00/kWh between 6 PM and 10 PM).
- Complex protected vs. unprotected consumer status rules (including the 6-month historical rule lock).

### Implemented Features
1. **10 DISCO Tariff Engine:** Full NEPRA tariff compliance supporting single-phase (1P) and three-phase (3P) connections for IESCO, LESCO, MEPCO, FESCO, GEPCO, PESCO, HESCO, SEPCO, K-Electric, and QESCO.
2. **Protected & Unprotected Slab Tracking:** Real-time threshold progress bar, warning alerts, and 6-month historical rule lock evaluation via ProtectedEvaluatorService.
3. **Appliance Simulator & Preset Bundles:** Custom wattage/hours input, peak hours tagging, quick-add preset library, and household preset bundles.
4. **Solar Net-Metering Calculator:** PV system sizing (kW), peak sun hours, export buyback rates under CY2026 NAEPP regulations (Rs. 8.13/kWh), and ROI / bill offset calculations.
5. **UPS & Battery Backup Sizing:** Battery Ah / voltage calculations and autonomy runtime estimation during load shedding.
6. **What-If Scenario Comparison:** Side-by-side comparison of current vs. optimized load profiles.
7. **Audit PDF Export & Cloud Sync:** Itemized breakdown, exportable audit reports, SQLite/Hive local storage, and secure Supabase PostgreSQL cloud synchronization with Row Level Security (RLS).

---

## PART 2 — Technology Stack
- **Flutter & Dart (v3.22+):** Cross-platform framework providing native compilation for Android, iOS, Web, and Desktop.
- **Material 3:** Google's latest design system ensuring consistent typography, dynamic color schemes, and touch targets.
- **SQLite (sqflite) & Hive (hive_flutter):** Hybrid offline-first local storage for relational billing records and key-value workspace caching.
- **Supabase & PostgreSQL:** Cloud backend providing secure authentication, relational tables, and Row Level Security (RLS).
- **Vercel:** High-performance static HTML hosting for the official product website (https://billshield-pk.vercel.app).
- **GitHub Actions & Releases:** Automated version tagging and direct Android APK distribution (1.0.0+1, 64.75 MiB).

---

## PART 3 — Complete Project Folder Structure
`	ext
BillShield/
├── android/              # Android platform bindings & build config
├── ios/                  # iOS platform bindings
├── lib/
│   ├── database/         # SQLite app_database.dart
│   ├── models/           # Data models (appliance_item, bill_calculation, etc.)
│   ├── screens/          # Application screens (dashboard, appliances, history, etc.)
│   ├── services/         # Calculation & sync services (nepra_tariff_service, workspace_state, etc.)
│   ├── theme/            # Material 3 app_theme.dart
│   └── widgets/          # Modular UI components (appliance_tile, protected_status_card, etc.)
├── supabase/             # PostgreSQL production migrations
├── test/                 # Automated unit and widget tests (billshield_test, regression_hci_test, etc.)
├── website/              # Production product website (HTML, Tailwind CSS, Alpine.js)
├── docs/                 # Academic documentation & evidence matrices
└── pubspec.yaml          # Project dependencies & asset declarations
`

---

## PART 4 — Complete Class-by-Class Explanation (Excerpt)
- **BillCalculation (lib/models/bill_calculation.dart):** Immutable data model representing a calculated electricity bill, storing total units, peak units, protected status, base energy charge, FPA, QTA, fixed charges, meter rent, GST, and total payable in PKR.
- **ApplianceItem (lib/models/appliance_item.dart):** Model representing household electrical appliances with wattage, quantity, daily operating hours, and peak hours flags, providing getters for monthly kWh consumption (monthlyUnits).
- **NepraTariffService (lib/services/nepra_tariff_service.dart):** Core tariff calculation engine implementing NEPRA consumer-end slab formulas for all 10 DISCOs, including protected/unprotected thresholds, FPA, QTA, and taxes.
- **WorkspaceState (lib/services/workspace_state.dart):** Singleton ChangeNotifier managing authoritative reactive workspace state across Home dashboard and Appliances screens with persistence coordination.

---

## PART 5 — Application Execution Flow
1. **Startup (main.dart):** Initializes Flutter widgets binding, opens Hive boxes, initializes SQLite database, and checks Supabase session.
2. **Session & Theme Setup:** Restores user authentication session from Supabase and applies light/dark Material 3 theme.
3. **Workspace Loading:** Loads active workspace settings and appliance collection from local storage (WorkspaceState.instance.load()).
4. **Main Navigation (MainNavigationScreen):** Displays IndexedStack containing Dashboard, Tariff Calculator, Appliances, Energy Hub, and History screens with Limelight bottom navigation.

---

## PART 6 — Electricity Billing Engine
Calculates base energy charges using progressive slab thresholds:
.uildpp\outputslutter-apk	ext{Protected}(\le 200	ext{ kWh}): 	ext{First 100u @ Rs. } 7.74	ext{–}11.69,	ext{ Remaining @ Rs. } 10.06	ext{–}14.16.uildpp\outputslutter-apk
.uildpp\outputslutter-apk	ext{Unprotected}(> 200	ext{ kWh}): 	ext{Progressive slabs up to Rs. } 42.00/	ext{kWh; Peak TOU @ Rs. } 48.00/	ext{kWh}.uildpp\outputslutter-apk
.uildpp\outputslutter-apk	ext{Taxes:} 	ext{Taxable Subtotal} + 18\%	ext{ GST} + 	ext{Meter Rent} + 	ext{PTV Fee}.uildpp\outputslutter-apk

---

## PART 7 — Database Architecture
- **Local Storage:** SQLite (sqflite) for saved bills and Hive for active workspace settings and appliance caching.
- **Cloud Backend:** Supabase PostgreSQL tables (saved_bills, ctive_workspace, consumption_history, solar_configurations, attery_configurations) secured with strict Row Level Security (RLS).

---

## PART 8 — Testing & Verification
- **Test Suite:** 18 automated test suites (lutter test) verifying billing calculations, protected history evaluation, solar offsets, and HCI workspace synchronization with 100% pass rate.
- **Static Analysis:** lutter analyze verified clean compilation with zero errors or warnings.
- **APK Build:** lutter build apk --debug successfully generated uild/app/outputs/flutter-apk/app-debug.apk.

---

## PART 9 — Website & Deployment
- **Production URL:** https://billshield-pk.vercel.app
- **GitHub Repository:** https://github.com/KhanSharjeel/billshield
- **Release APK URL:** https://github.com/KhanSharjeel/billshield/releases/download/v1.0.0/app-release.apk (v1.0.0+1, 64.75 MiB, SHA-256: 358E129564CADA8D2AE561B6C5C40BAD24E2B7CED126F8F9AB040E1236245F6C).
