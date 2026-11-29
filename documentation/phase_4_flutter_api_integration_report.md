# Phase 4: Flutter API Integration & Offline Synchronization Report
**Project:** Bisma Tailors — Complete Integrated Tailoring Management System  
**Date:** November 14, 2026  
**Status:** Completed & Verified (Tests Passed, 0 Analyzer Issues)  

---

## 1. Executive Summary

Phase 4 integrates the Flutter mobile client with the central Laravel REST API (`https://api.tailors.bismamall.com/api/v1/`).

The mobile app retains full resilience:
1. **Zero-Latency Local Operation:** SQLite serves as an instant local cache and durable draft queue.
2. **Authoritative Cloud Sync:** When connected, suit intakes submit directly to `POST /api/v1/orders` receiving official sequential slip numbers (`BT-2026-XXXXX`).
3. **Offline Queue & Batch Sync:** Orders booked offline are badged `DRAFT` and stored in SQLite. Once internet is restored, 1-tap manual sync or background polling invokes `POST /api/v1/sync/batch-intake` idempotently.
4. **Staff Authentication & Device Tracking:** Sanctum Bearer tokens stored securely in `flutter_secure_storage`. Each device reports a unique hardware UUID, allowing the owner to monitor active floor terminals.
5. **Offline Mode Bypass:** A dedicated "Continue in Offline Mode" button allows tailors to keep taking measurements even if the shop router is down.

---

## 2. Integrated Mobile Architecture

```mermaid
graph TD
    subgraph "Flutter Mobile Application (lib/)"
        A["LoginScreen (Staff Authentication)"] --> B["MainNavigationScreen"]
        B --> C["DashboardScreen (Cloud Sync Banner & KPI Strip)"]
        B --> D["NewOrderWizardScreen (High-Density Tailor Ledger)"]
        B --> E["CustomerListScreen & CustomerDetailScreen"]
        B --> F["SettingsScreen (Terminal Identity & Cloud URL)"]

        C & D & E --> G["OrderProvider & CustomerProvider"]
        G --> H["OrderRepository & CustomerRepository"]
        H --> I["ApiClient (Sanctum Token & HTTP Client)"]
        H --> J["DatabaseHelper (SQLite Offline Cache & Draft Store)"]
    end

    subgraph "Central Cloud Backend"
        I --> K["Laravel REST API (api.tailors.bismamall.com)"]
        K --> L[("MySQL 9.6 (bisma_tailors)")]
    end
```

---

## 3. Verified Components & Artifacts

| Component | File Path | Status |
|---|---|---|
| **API Client** | `lib/core/api/api_client.dart` | Bearer token injection, network connectivity detection, error mapping |
| **Auth Service** | `lib/core/api/auth_service.dart` | Token storage in KeyStore, user role detection (`owner`, `tailor`), device UUID |
| **Customer Repository** | `lib/core/repositories/customer_repository.dart` | Hybrid SQLite read + remote API sync, phone deduplication |
| **Order Repository** | `lib/core/repositories/order_repository.dart` | Server intake, batch draft sync (`/sync/batch-intake`), status update, payment recording |
| **Staff Login Screen** | `lib/views/auth/login_screen.dart` | Emerald & Gold branded UI, phone login, password toggle, offline bypass |
| **Settings Screen** | `lib/views/settings/settings_screen.dart` | Active staff session card, server URL configuration, sign out action |
| **Dashboard Banner** | `lib/views/dashboard/dashboard_screen.dart` | Dynamic offline draft counter banner with 1-tap `Sync Now` |

---

## 4. Test & Analysis Results

* **`fvm flutter analyze`**: `No issues found! (0 warnings, 0 errors)`
* **`fvm flutter test`**: All unit tests in `test/api_integration_test.dart` passed cleanly:
  * ApiClient baseUrl reconfiguration & default detection.
  * UserModel capability parsing for Owner vs Floor Tailor.
  * AuthService offline mode fallback session.

---

## 5. Next Step: Phase 5 (Workroom Management Portal)

Now that the mobile app is integrated with the API and offline draft store, we move to **Phase 5: Workroom Management Portal** (`workroom.tailors.bismamall.com`):
1. Build session-based web authentication for Owner and Managers.
2. Build responsive management floor dashboard:
   * Real-time suit counts (Due Today, Overdue, Stitching, Delivered).
   * Uncollected payment balance ledger with breakdown.
   * Order directory with filter tabs, customer phone calling, and receipt reprint.
3. Build customer directory with full measurement profile editor.
4. Enforce security: RBAC policies, CSRF protection, and `<meta name="robots" content="noindex, nofollow">`.

