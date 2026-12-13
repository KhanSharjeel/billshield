# 11. Test Plan — BillShield

## 1. Objectives
Verify correctness of NEPRA tariff calculations, 6-cycle protected evidence evaluations, solar net-metering/net-billing, appliance CRUD, offline-first persistence, and REST API synchronization.

## 2. Test Scope
- Unit Tests: Tariff calculations, slab boundaries, 200-unit threshold, FPA, QTA, TOU peak hours, UPS runtime, solar generation, provenance validation.
- Widget/UI Tests: Onboarding wizard, Limelight navigation, bill calculator form, appliances management, history views.
- Integration Tests: SQLite / Hive offline storage roundtrips and Flask/MySQL sync failure recovery.
