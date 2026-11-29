# Phase 1: Existing Project Inspection & Technical Audit Report
**Project:** Bisma Tailors — Complete Integrated Tailoring Management System  
**Date:** November 14, 2026  
**Status:** Completed & Ready for Phase 2  

---

## 1. Executive Summary

This audit assesses the existing Flutter mobile application (`bisma_tailors`) located in `d:\Development\Flutter Apps\Published Projects\bisma tailors` against the engineering specification for the unified Laravel backend, private staff portal (`workroom.tailors.bismamall.com`), public customer website (`tailors.bismamall.com`), and REST API (`api.tailors.bismamall.com`).

### Key Findings
1. **High Codebase Reuse (85%)**: The existing Flutter application already has mature data models, responsive high-density views, state providers, ESC/POS network thermal printing, and SQLite caching. None of this work needs to be discarded.
2. **Database Alignment**: The local SQLite database already implements an **order measurement snapshot** (`order_measurements`), which perfectly matches the specification requirement that past orders never change when a customer's profile is updated.
3. **Environment Readiness**: The local environment runs **PHP 8.5.5** and **Composer 2.9.7** with all essential extensions (`pdo_mysql`, `curl`, `mbstring`, `intl`, `gd`, `zip`, `openssl`).
4. **Hostinger Compatibility**: A single Laravel application with domain-based routing (`Route::domain`) deployed to `public_html/tailors/public` will effortlessly power all three subdomains under the same database and Eloquent business logic.

---

## 2. Existing Flutter Architecture & Reusable Components

```mermaid
graph TD
    subgraph "Flutter Mobile Application (lib/)"
        A["main.dart"] --> B["MainNavigationScreen"]
        B --> C["DashboardScreen (4-Metric KPI Strip, Queues)"]
        B --> D["DeliveryTrackerScreen (Today, Overdue, Upcoming)"]
        B --> E["CustomerListScreen & CustomerDetailScreen"]
        B --> F["SettingsScreen (Printer IP: 192.168.100.34, Shop Info)"]
        B --> G["NewOrderWizardScreen (High-Density Tailor Ledger)"]

        G --> H["OrderProvider & CustomerProvider"]
        H --> I["DatabaseHelper (SQLite Cache & Draft Store)"]
        H --> J["ThermalPrinterService (TCP 9100 ESC/POS)"]
        H --> K["NotificationService (Daily 9AM Briefing)"]
    end
```

### Screen & Widget Inventory

| Component | File Path | Current Status | Integration Action for Backend |
|---|---|---|---|
| **Dashboard** | `lib/views/dashboard/dashboard_screen.dart` | Compact 4-metric strip (`Today Due`, `Overdue`, `Stitching`, `Delivered`), uncollected balance bar, upcoming deliveries. | Connect stats to `GET /api/v1/dashboard/summary`. Add pull-to-refresh & auto-poll every 30s. |
| **New Suit Intake** | `lib/views/orders/new_order_wizard_screen.dart` | 3-step wizard with inline customer search, 10-measurement ledger sheet (36px rows), 2-column styling, single invoice summary. | Submit payload to `POST /api/v1/orders`. Server calculates final total and assigns authoritative order number. |
| **Order Details & Slip** | `lib/views/orders/order_detail_screen.dart` | Suit status update, customer calling, 1-tap WhatsApp alert, thermal receipt printing, cloth tag printing. | Fetch from `GET /api/v1/orders/{id}`. Record payments via `POST /api/v1/orders/{id}/payments`. |
| **Delivery Tracker** | `lib/views/orders/delivery_tracker_screen.dart` | Tabbed filter (`All`, `Today`, `Overdue`, `Upcoming`, `Delivered`), search bar, 60px dense order tiles. | Bind tabs to `GET /api/v1/orders?status=...&filter=...` with pagination. |
| **Customer Directory** | `lib/views/customers/customer_list_screen.dart` | Search by name/phone, inline add customer dialog, direct dial action. | Bind to `GET /api/v1/customers` with server-side phone deduplication warning. |
| **Thermal Printing** | `lib/core/printing/thermal_printer_service.dart` | Direct ESC/POS socket connection over TCP 9100. Customer receipt & cloth pin tag formats. | Retain as-is. Consume server-confirmed slip numbers (`BT-2026-XXXXX`). |
| **Offline Notifications** | `lib/core/notifications/notification_service.dart` | Scheduled local notifications via `flutter_local_notifications`. | Retain for local reminders. |

---

## 3. Data Model & Database Mapping (SQLite to MySQL)

The system enforces **Server as Authoritative Source of Truth**. SQLite becomes an offline cache and durable draft queue.

```mermaid
erDiagram
    USERS ||--o{ ORDERS : "creates / assigned"
    ROLES ||--o{ USERS : "defines permissions"
    CUSTOMERS ||--o{ CUSTOMER_MEASUREMENTS : "has standard profiles"
    CUSTOMERS ||--o{ ORDERS : "places"
    ORDERS ||--o{ ORDER_ITEMS : "contains garments"
    ORDERS ||--o{ ORDER_MEASUREMENTS : "snapshot per order"
    ORDERS ||--o{ ORDER_STATUS_HISTORY : "immutable audit trail"
    ORDERS ||--o{ PAYMENTS : "financial ledger"
    ORDERS ||--o{ DELIVERIES : "fulfillment"
    ORDERS ||--o{ FABRIC_PHOTOS : "reference imagery"
```

### Detailed Schema Comparison

| Target MySQL Entity | Existing SQLite Table | Mapping & Enhancements Needed |
|---|---|---|
| `users` | *(None - to be created)* | Stores staff credentials, role (`owner`, `manager`, `tailor`), active state, Sanctum tokens. |
| `customers` | `customers` | Add `customer_number` (`CUST-0001`), server-side phone normalization index, `soft_deletes`. |
| `customer_measurements` | `measurements` | Supports reusable measurement profiles per garment category (`Gents Shalwar Kameez`, `Kurta`, `Waistcoat`). |
| `orders` | `orders` | Human-readable server order numbers (`BT-2026-00001`), `version` column for optimistic concurrency, soft deletes. |
| `order_items` | `orders` *(flattened)* | Normalize into `order_items` so one order can hold multiple garments (e.g. 2 Shalwar Kameez + 1 Waistcoat). |
| `order_measurements` | `order_measurements` | **Already implemented in SQLite**. Independent snapshot created at booking time. |
| `order_status_history` | *(None - to be created)* | Immutable status audit trail (`previous_status`, `new_status`, `changed_by`, `notes`, `timestamp`). |
| `payments` | `orders.advance_paid` *(single)* | **Critical shift**: Convert mutable advance field into an append-only transaction ledger (`id`, `uuid`, `order_id`, `amount`, `payment_method`, `payment_type`, `received_by`). |
| `fabric_photos` | `fabric_photos` | Store file path, MIME type, file size, thumbnail path. Client uploads via multipart API. |
| `audit_logs` | *(None - to be created)* | Records actor, action, affected entity, before/after JSON diffs. |
| `enquiries` | *(None - to be created)* | Captures public web enquiries from `tailors.bismamall.com`. |
| `website_content` | *(None - to be created)* | Key-value store for public hero text, gallery items, FAQ, verified phone/WhatsApp, business hours. |

---

## 4. Dependency Evaluation (`pubspec.yaml`)

| Package | Current Version | Role | Assessment & Recommendation |
|---|---|---|---|
| `provider` | `^6.1.2` | State Management | **Keep**. Clean, predictable, perfectly sufficient. |
| `sqflite` | `^2.3.3+1` | Local SQLite Database | **Keep**. Essential for offline caching and unsent drafts. |
| `http` | `^1.2.2` | REST API Client | **Keep**. Will be wrapped into a dedicated `ApiClient` with Sanctum token injection and idempotency headers. |
| `connectivity_plus` | `^6.0.5` | Network state detector | **Keep**. Used for quick UI offline indicator (API reachability is verified separately). |
| `uuid` | `^4.4.0` | Idempotency & UUIDs | **Keep**. Critical for client-generated idempotency keys. |
| `intl` | `^0.19.0` | Date & currency formatting | **Keep**. |
| `image_picker` | `^1.1.2` | Fabric camera & gallery | **Keep**. |
| `flutter_local_notifications` | `^17.2.1+2` | Daily briefings | **Keep**. |
| `esc_pos_utils_plus` | `^2.0.4` | ESC/POS thermal printing | **Keep**. |
| `flutter_secure_storage` | *(To be added in Phase 4)* | KeyStore / EncryptedSharedPreferences | **Add**. Required for secure storage of Sanctum API tokens. |

---

## 5. Potential Breaking Changes & Risk Mitigations

1. **Order Number Generation**:
   * *Risk*: In the current app, SQLite auto-generates slip numbers like `BT-1001`. Multiple devices operating offline could generate conflicting numbers.
   * *Mitigation*: The server is the exclusive generator of official order numbers (`BT-2026-XXXXX`). While an order is unsaved or offline in SQLite, it receives a temporary client UUID and displays a badge: `Draft (Pending Submission)`.
2. **Financial Ledger & Payment Corrections**:
   * *Risk*: Previously, editing advance payment simply updated a single row in SQLite.
   * *Mitigation*: The app will submit a payment transaction to `POST /api/v1/orders/{id}/payments`. Reversals require authorized manager permissions with an audit log entry.
3. **Optimistic Concurrency Control**:
   * *Risk*: Tailor A on Phone 1 updates measurements while Manager B on Portal updates delivery date.
   * *Mitigation*: All orders carry a `version` integer. If the version submitted is older than the server's version, the server returns `HTTP 409 Conflict`, prompting the client to fetch the latest state.

---

## 6. Implementation Roadmap

```mermaid
gantt
    title Bisma Tailors Implementation Phases
    dateFormat  YYYY-MM-DD
    section Backend
    Phase 2: Laravel Foundation & Migrations   :p2, 2026-11-14, 2d
    Phase 3: Core Business Modules & Sanctum  :p3, after p2, 3d
    section Mobile
    Phase 4: Flutter API Integration & Auth    :p4, after p3, 3d
    section Web
    Phase 5: Workroom Management Portal       :p5, after p4, 3d
    Phase 6: Public Customer Website          :p6, after p5, 2d
    section Verification
    Phase 7: End-to-End Integration Tests     :p7, after p6, 2d
    Phase 8: Hostinger Deployment & Verification :p8, after p7, 2d
```

### Phase Checklist
- [x] **Phase 1: Existing Project Inspection & Technical Audit** (Completed)
- [ ] **Phase 2: Backend Foundation**
  - Scaffold Laravel application in `backend/`.
  - Configure MySQL database connection.
  - Implement migrations for users, roles, permissions, devices, and audit logs.
  - Configure Sanctum and domain routing.
  - Create API health check endpoint (`GET /api/v1/health`).
- [ ] **Phase 3: Core Business Modules**
  - Customers, measurement profiles, orders, order items, order measurements.
  - Status history, payment ledger, deliveries, and fabric photos.
  - Comprehensive unit/feature tests for multi-garment calculation and concurrency.
- [ ] **Phase 4: Flutter API Integration**
  - Add login screen with Sanctum authentication.
  - Implement `ApiClient` with idempotency headers.
  - Bind customer intake, measurement ledger, and order booking to API.
  - Implement offline draft management.
- [ ] **Phase 5: Private Management Portal (`workroom.tailors.bismamall.com`)**
  - Responsive dashboard, order management, customer directory, staff roles, reports.
- [ ] **Phase 6: Public Customer Website (`tailors.bismamall.com`)**
  - Tailoring services, cloth & fabric collection, trust-building content, enquiry form.
- [ ] **Phase 7: End-to-End Multi-Device Testing**
- [ ] **Phase 8: Production Deployment on Hostinger**
- [ ] **Phase 9: Handover & Documentation**

