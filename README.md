# BillShield — Pakistani Electricity Bill Predictor & NEPRA Tariff Simulator

[![Flutter](https://img.shields.io/badge/Flutter-%2302569B.svg?style=for-the-badge&logo=Flutter&logoColor=white)](https://flutter.dev)
[![Python Flask](https://img.shields.io/badge/Python-Flask-%23000000.svg?style=for-the-badge&logo=flask&logoColor=white)](https://flask.palletsprojects.com)
[![MySQL 8.0](https://img.shields.io/badge/MySQL-8.0-%2300f?style=for-the-badge&logo=mysql&logoColor=white)](https://www.mysql.com)

[![Live Website](https://img.shields.io/badge/Live-Website-%23159B70?style=for-the-badge&logo=vercel&logoColor=white)](https://billshield-pk.vercel.app)

---

## 1. Project Overview & Problem Solved

### The Problem
Electricity consumers across Pakistan face significant challenges in managing and predicting monthly utility expenses due to opaque billing structures, progressive slab jumps over the **200 kWh threshold**, penalty rates for peak hours, and strict NEPRA regulations (such as the **6-month unprotected rule lock**).

### The Solution
**BillShield** is an advanced, offline-first cross-platform mobile and web application built with **Flutter** and backed by a **Python Flask + MySQL 8.0** synchronization engine. It empowers consumers to:
* Accurately forecast electricity bills across **all 10 major Pakistani DISCOs** (IESCO, LESCO, K-Electric, FESCO, GEPCO, HESCO, MEPCO, PESCO, QESCO, TESCO).
* Simulate household appliance loads in real time and identify high-consumption appliances.
* Track Protected vs. Unprotected status with threshold progress indicators and actionable reduction suggestions.
* Model solar PV net-metering offsets and UPS battery backup requirements.
* Maintain complete offline-first bill history with automatic synchronization to a relational MySQL database.

---

## 2. Core Features

1. **10 DISCO Tariff Engine:** Full NEPRA tariff compliance supporting both Single-Phase (1P) and Three-Phase (3P) connections for all distribution companies.
2. **Protected & Unprotected Slab Tracking (≤ 200 kWh):** Real-time threshold progress bar, warning alerts at 150–200 units, and simulation of the 6-month rule lock.
3. **Appliance Simulator & Preset Bundles:** Custom wattage/hours input, peak hours (6 PM – 10 PM TOU) tagging at Rs. 48.00/kWh, quick-add preset library, and household preset bundles.
4. **Solar Net-Metering Calculator:** PV system sizing (kW), peak sun hours, export buyback rates, and ROI / bill offset calculations.
5. **UPS & Battery Backup Sizing:** Battery Ah / voltage calculations and autonomy runtime estimation during load shedding.
6. **What-If Scenario Comparison:** Side-by-side comparison of current vs. optimized load profiles.
7. **Audit PDF Export & Cloud Sync:** Itemized breakdown, exportable summary, SQLite / Hive offline storage, and Flask + MySQL 8.0 backend synchronization (`billshield_db`).

---

## 3. Architecture & Storage Overview

* **Frontend:** Flutter (v3.22+, Material 3, responsive layouts for Mobile, Web, and Desktop).
* **Local Storage (Offline-First):** `sqflite` (relational local tables) & `hive_flutter` (key-value caching).
* **Backend API:** Python Flask (`backend/app.py`) with `flask-cors` and `mysql-connector-python`.
* **Database:** MySQL 8.0 relational database (`billshield_db`).

---

## 4. Setup & Installation Instructions

### Prerequisites
* Flutter SDK (>= 3.4.0)
* Python (>= 3.9)
* MySQL Server (8.0+)

### Step 1: Clone & Dependencies
```bash
git clone https://github.com/your-username/BillShield.git
cd BillShield
flutter pub get
```

### Step 2: Run Flutter App
* **Windows Desktop:** `flutter run -d windows`
* **Web Browser:** `flutter run -d chrome`
* **Tests:** `flutter test`

### Step 3: Setup MySQL Backend
1. Create database:
   ```sql
   CREATE DATABASE billshield_db;
   USE billshield_db;

   CREATE TABLE saved_bills (
       id INT AUTO_INCREMENT PRIMARY KEY,
       disco_code VARCHAR(20) NOT NULL,
       total_units DECIMAL(10,2) NOT NULL,
       peak_units DECIMAL(10,2) NOT NULL,
       total_bill_pkr DECIMAL(12,2) NOT NULL,
       is_protected TINYINT(1) NOT NULL,
       meter_type VARCHAR(20) NOT NULL,
       created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
   );
   ```
2. Configure environment variables (do **not** hardcode passwords):
   ```powershell
   # Windows PowerShell
   $env:MYSQL_HOST="localhost"
   $env:MYSQL_USER="root"
   $env:MYSQL_PASSWORD="your_secure_password"
   $env:MYSQL_DB="billshield_db"
   $env:MYSQL_PORT="3306"
   ```
3. Run Flask backend:
   ```bash
   cd backend
   pip install flask flask-cors mysql-connector-python
   python app.py
   ```

---

## 5. Acknowledgements
* Flutter & Material 3 by Google.
* NEPRA tariff regulations and progressive slab calculation formulas.
* Flask, Hive, and SQLite open-source communities.


---

## 6. Feature Acceptance Matrix

| Feature Domain | Capability | Implementation Status | Verification / Test Evidence |
| :--- | :--- | :--- | :--- |
| **Billing Intelligence** | 6-cycle protected evidence engine | **Implemented and integrated** | ProtectedEvaluatorService, ProtectedEvidenceCard |
| **Billing Intelligence** | Bill-reported category & data provenance | **Implemented and integrated** | ProvenanceService, SourceBadge |
| **Household Onboarding** | Multi-step setup wizard | **Implemented and integrated** | OnboardingScreen |
| **Solar Management** | Net-metering & Net-billing (Prosumer Regs 2026) | **Implemented and integrated** | SolarSettlementService, CY2026 NAEPP rate (Rs. 8.13) |
| **Energy Intelligence** | Interactive energy flow balance & grid dependency | **Implemented and integrated** | EnergyFlowWidget |
| **Appliance Intelligence** | Dedicated appliances tab, search, presets & bundles | **Implemented and integrated** | AppliancesScreen, ApplianceTile, QuickAddApplianceSection |
| **History & Analytics** | Historical consumption charts & PDF audit reports | **Implemented and integrated** | HistoryScreen, PdfReportService |
| **Persistence & Sync** | Offline-first SQLite & Hive caching + MySQL sync | **Implemented and integrated** | AppDatabase, HiveStorageService, MysqlSyncService |
| **Native Design System** | Figma-inspired UI, light/dark themes, responsive shell | **Implemented and integrated** | AppTheme, AppColors, MainNavigationScreen |
