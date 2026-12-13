# Project SOP & CCPC Compliance Notes — BillShield

---

## Section 6A: CCPC Matrix (Core Competency & Project Criteria)

| CCPC Identifier | Problem / Challenge | Analysis & Design Decision | Application Implementation | Verification & Test Evidence |
| :--- | :--- | :--- | :--- | :--- |
| **CCPC1: Problem Analysis & Requirements Specification** | Pakistani electricity consumers struggle with complex, opaque utility bills involving progressive NEPRA slabs, FPA, QTA, taxes, and peak TOU rates. | Conducted a thorough requirements analysis of NEPRA tariff notifications (Protected vs Unprotected ≤ 200 kWh, 6-month rule lock, TOU peak hours at Rs. 48/u). Designed modular service layers (`NepraTariffService`, `SolarCalculator`, `ApplianceCalculator`). | Implemented precise tariff calculation logic in Dart (`lib/services/nepra_tariff_service.dart`) supporting 10 DISCOs with robust unit test coverage. | Verified via automated test suite (`flutter test`) verifying protected status, multi-slab progression, and peak calculation accuracy with 100% pass rate. |
| **CCPC3: User Interface Design & Responsiveness (Material 3)** | Users require an intuitive, responsive cross-platform interface that scales gracefully across Mobile, Web, and Desktop without text clipping or vertical character wrapping. | Adopted Flutter Material 3 guidelines with dynamic color schemes, `FittedBox` scale-down wrappers for large numbers, and responsive `ConstrainedBox` bounds. | Developed modular widgets (`BillSummaryCard`, `ProtectedStatusCard`, `EnergyDonutChart`, `ApplianceTile`) and responsive bottom navigation (`MainNavigationScreen` with `SizedBox.expand`). | Tested interactively on Windows desktop and Chrome web; verified zero layout overflow or character wrapping issues (`flutter analyze` clean). |
| **CCPC8: Offline-First Architecture & Relational Cloud Sync** | Mobile and web users need uninterrupted offline functionality with automatic synchronization to a central MySQL database when network connectivity is established. | Implemented an offline-first hybrid storage pattern: local SQLite (`sqflite`) and Hive caching for instant CRUD operations, paired with a Python Flask REST API (`backend/app.py`) and MySQL 8.0 (`billshield_db`). | Developed `AppDatabase`, `HiveStorageService`, and `MysqlSyncService` with secure environment variable-driven credential management. | Tested `/health`, `/bills` (GET/POST/DELETE) endpoints successfully; verified offline fallback operation via unit tests (`test/billshield_test.dart`). |

---

## Viva & Submission Checklist

- [x] **Code Hygiene & Security Audit:** No hardcoded passwords, API keys, or secrets in tracked source files. `backend/app.py` reads database credentials from environment variables (`MYSQL_HOST`, `MYSQL_USER`, `MYSQL_PASSWORD`, `MYSQL_DB`, `MYSQL_PORT`).
- [x] **Git Hygiene & Ignore Rules:** `.gitignore` properly excludes build outputs (`/build/`, `.dart_tool/`, `.pub/`), local logs, and temporary artifacts.
- [x] **Automated Test Suite:** `flutter test` executes successfully with all test cases passing.
- [x] **Static Analysis Compliance:** `flutter analyze` runs with **0 issues found**.
- [x] **Documentation Completeness:** `README.md` and `PROJECT_SOP_NOTES.md` thoroughly document architecture, setup, run instructions, and CCPC deliverables.
