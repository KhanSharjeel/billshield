# 09. CCPC Evidence Matrix — BillShield

## CCPC2 — Depth of Analysis Required
- **Problem & Complexity:** Accurately calculating progressive NEPRA electricity tariffs across 10 DISCOs, evaluating 6 consecutive billing cycles for Protected status eligibility, and computing net-billing export credits under Prosumer Regulations 2026.
- **Analysis & Alternatives:** Evaluated flat-rate versus progressive multi-tier slab models. Analyzed the mathematical implications of crossing the 200 kWh threshold. Considered pro-rata apportionment vs. single-rate rules for mid-cycle rate changes.
- **Design Decision:** Implemented a pure calculation service (NepraTariffService) with deterministic rounding, supported by ProtectedEvaluatorService and SolarSettlementService.
- **Source Code References:** lib/services/nepra_tariff_service.dart, lib/services/protected_evaluator_service.dart, lib/services/solar_settlement_service.dart.
- **Test Evidence:** Verified via 16 automated test suites with a 100% pass rate (lutter test).

## CCPC3 — Depth of Knowledge Required
- **Problem & Complexity:** Designing an offline-first cross-platform mobile and web application with hybrid local storage (SQLite + Hive), REST API cloud synchronization, and dynamic Material 3 / Figma design system implementation.
- **Analysis:** Evaluated database storage strategies (SharedPreferences vs. Hive vs. SQLite) and state persistence lifecycles. Integrated the 21st.dev Limelight navigation component with custom painter/animated indicator logic.
- **Design Decision:** Adopted an offline-first hybrid repository pattern using sqflite for relational bill history and hive_flutter for fast key-value workspace caching.
- **Source Code References:** lib/database/app_database.dart, lib/services/hive_storage_service.dart, lib/widgets/limelight_navigation_bar.dart.
- **Test Evidence:** Clean static analysis (lutter analyze with 0 issues) and successful APK builds.

## CCPC8 — Interdependence
- **Problem & Complexity:** Managing tight coupling and reactive state propagation between household profile configuration, appliance load simulations, billing calculators, solar generation, energy flows, and offline-first storage synchronization.
- **Analysis:** Analyzed how modifying appliance operating hours or wattage impacts total monthly units, triggers protected-to-unprotected threshold boundary changes, and updates estimated monthly bills across dashboard and breakdown screens.
- **Design Decision:** Implemented centralized workspace state management with automatic persistence (_persistState) to both local storage and sync queues.
- **Source Code References:** lib/screens/dashboard_screen.dart, lib/screens/appliances_screen.dart, lib/widgets/energy_flow_widget.dart.
- **Test Evidence:** Integrated regression test coverage verifying state round-trips and calculation integrity.
