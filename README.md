# BillShield

BillShield is a Flutter app for estimating Pakistani household electricity bills and planning appliance, solar and backup usage.

The residential estimator uses the bill issue date, tariff category, units and sanctioned load. It implements the A-1 schedule in S.R.O. 279(I)/2026 for supported 2026 bills. Users can copy fuel adjustments, taxes and other amounts from a recent bill to refine their estimate.

Estimates save on the device. Users can sign in to keep itemized estimates in Supabase. The Flutter app builds from the repository root for Vercel, and `website/` contains a separate landing site. See [Web deployment](docs/WEB_DEPLOYMENT.md) for configuration and tariff sources.

## Run locally

```sh
flutter pub get
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8080
flutter test
```

## Feature acceptance matrix

| Feature Domain | Capability | Implementation Status | Verification / Test Evidence |
| :--- | :--- | :--- | :--- |
| **Billing Intelligence** | 6-cycle protected evidence engine | **Implemented and integrated** | ProtectedEvaluatorService, ProtectedEvidenceCard |
| **Billing Intelligence** | Bill-reported category & data provenance | **Implemented and integrated** | ProvenanceService, SourceBadge |
| **Household Onboarding** | Multi-step setup wizard | **Implemented and integrated** | OnboardingScreen |
| **Solar Management** | Net-metering & Net-billing (Prosumer Regs 2026) | **Implemented and integrated** | SolarSettlementService, CY2026 NAEPP rate (Rs. 8.13) |
| **Energy Intelligence** | Interactive energy flow balance & grid dependency | **Implemented and integrated** | EnergyFlowWidget |
| **Appliance Intelligence** | Dedicated appliances tab, search, presets & bundles | **Implemented and integrated** | AppliancesScreen, ApplianceTile, QuickAddApplianceSection |
| **History & Analytics** | Historical consumption charts & PDF audit reports | **Implemented and integrated** | HistoryScreen, PdfReportService |
| **Persistence & Sync** | Device storage and optional Supabase sync | **Implemented and integrated** | BillHistoryService, HiveStorageService, SupabaseSyncService |
| **Native Design System** | Figma-inspired UI, light/dark themes, responsive shell | **Implemented and integrated** | AppTheme, AppColors, MainNavigationScreen |
