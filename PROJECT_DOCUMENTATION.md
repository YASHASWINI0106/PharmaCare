# Pharmacy Inventory & Billing Management System
## DBMS Laboratory Project Report & Technical Documentation

---

### Executive Synopsis & Abstract
The **Pharmacy Inventory & Billing Management System** is a full-stack database application designed to solve critical operational bottlenecks encountered by retail pharmacy stores. Key challenges in pharmaceutical retail include inventory mismatches between physical shelves and ledger records, delays in locating medicines during peak customer hours, inadvertent dispensing of expired medications, and overselling due to uncoordinated stock updates.

This system addresses these challenges through:
1. **Centralized Relational Inventory Tracking:** Maintaining strict referential integrity across medicines, suppliers, manufacturing batches, sales, and line-item details.
2. **Batch-Level Expiry Tracking & FEFO Priority:** Tracking stock at the individual manufacturing batch level, enforcing First-Expiring-First-Out (FEFO) dispensing rules, and mechanically prohibiting the sale of expired medicines.
3. **Dedicated Busy Hour Mode:** A high-speed, contrast-optimized counter interface that highlights physical storage locations (racks, shelves, drawers) in prominent typography, auto-selects the nearest-expiring batch, and supports rapid keyboard billing (`Enter` to add, `Ctrl+Enter` to checkout).
4. **ACID Transactions with Concurrency Control:** Using MySQL InnoDB row-level locking (`SELECT ... FOR UPDATE`) inside PDO transactions to guarantee that multi-item billing operations, stock decrements, and sales records succeed atomically without race conditions or partial updates.

---

### System Architecture

```mermaid
graph TD
    User["Pharmacist / Counter Staff (Web Browser)"]
    
    subgraph Frontend["Client-Side Presentation Layer"]
        UI["Responsive HTML5 / CSS3 Interface"]
        CartJS["Vanilla JS Cart & Keyboard Handlers (app.js / busy_hour.js)"]
    end
    
    subgraph Backend["Server-Side Application Layer (PHP 8+)"]
        Router["Entry & Page Controllers (index.php, pages/*.php)"]
        AJAX["Asynchronous API Endpoint (pages/ajax_api.php)"]
        AuthCSRF["Security & Validation Layer (CSRF, XSS Escaping)"]
        PDOTrans["PDO Transaction Engine (ACID / Row-Locks)"]
    end
    
    subgraph Database["Relational Database Layer (MySQL / InnoDB)"]
        DB[(pharmacy_app_db)]
        T_Med[medicine Table]
        T_Sup[supplier Table]
        T_Bat[batch Table]
        T_Sale[sale Table]
        T_Item[sale_item Table]
        Views[SQL Views & Aggregates]
    end

    User --> UI
    UI --> CartJS
    CartJS -->|AJAX Fetch (JSON)| AJAX
    UI -->|HTTP POST (Form Data)| Router
    Router --> AuthCSRF
    AJAX --> AuthCSRF
    AuthCSRF --> PDOTrans
    PDOTrans -->|Pessimistic Row Lock & Updates| DB
    DB --> T_Med
    DB --> T_Sup
    DB --> T_Bat
    DB --> T_Sale
    DB --> T_Item
    DB --> Views
```

---

### Entity-Relationship (ER) Diagram

The following Mermaid ER Diagram models the exact entities, attributes, primary keys, foreign keys, and cardinalities implemented in `pharmacy_app_db`:

```mermaid
erDiagram
    MEDICINE ||--o{ BATCH : "has multiple"
    SUPPLIER ||--o{ BATCH : "supplies"
    BATCH ||--o{ SALE_ITEM : "dispensed in"
    SALE ||--|{ SALE_ITEM : "contains"

    MEDICINE {
        int medicine_id PK
        string medicine_name
        string strength
        string form
        string manufacturer
        string location
        decimal unit_price
        int reorder_level
        timestamp created_at
    }

    SUPPLIER {
        int supplier_id PK
        string supplier_name
        string gst_number
        string phone
        string email
        text address
        timestamp created_at
    }

    BATCH {
        int batch_id PK
        string batch_number
        int medicine_id FK
        int supplier_id FK
        date expiry_date
        int quantity
        decimal purchase_price
        timestamp created_at
    }

    SALE {
        int sale_id PK
        string bill_number UK
        datetime sale_date
        string customer_name
        string customer_phone
        decimal total_amount
        string payment_method
        timestamp created_at
    }

    SALE_ITEM {
        int sale_item_id PK
        int sale_id FK
        int batch_id FK
        int quantity_sold
        decimal unit_price
        decimal subtotal
    }
```

---

### Relational Schema & Normalization Analysis

The database is normalized to **Boyce-Codd Normal Form (BCNF)**:

1. **First Normal Form (1NF):**
   - All attribute values are atomic (e.g., strength, form, phone, and batch numbers contain single values).
   - Each table has a defined primary key (`medicine_id`, `supplier_id`, `batch_id`, `sale_id`, `sale_item_id`).
   - No repeating groups exist.

2. **Second Normal Form (2NF):**
   - The tables meet 1NF criteria.
   - All non-key attributes are fully functionally dependent on the entire primary key (no partial dependencies on composite keys).
   - In `sale_item`, while a composite key `(sale_id, batch_id)` could theoretically exist, a surrogate primary key `sale_item_id` is utilized with strict foreign keys to allow multiple dispensations cleanly.

3. **Third Normal Form (3NF) & BCNF:**
   - No transitive dependencies exist.
   - *Design Decision on Storage Location:* In pharmacy logistics, all batches of a specific medicine are stocked together in the same physical shelf/box (e.g., all Paracetamol 500mg batches reside in `Rack A-01, Shelf 1`). Thus, `location` is functionally dependent strictly on `medicine_id` ($medicine\_id \rightarrow location$). Placing `location` in the `medicine` table eliminates massive redundancy across hundreds of incoming batches.
   - *Design Decision on Historical Pricing:* In `sale_item`, the selling `unit_price` is explicitly recorded at transaction time. This preserves audit integrity so that future catalog price updates do not distort historical financial records.

---

### Concurrency Control & ACID Transaction Flow

Billing in a pharmacy involves concurrent transactions where two counters might attempt to sell the final units of a medicine simultaneously. To prevent race conditions and overselling, the application uses **Pessimistic Row-Level Locking**:

```
[Start Transaction]
         │
         ▼
[Pessimistic Row Lock]
  SELECT quantity, expiry_date, unit_price 
  FROM batch JOIN medicine ON ...
  WHERE batch_id = ? 
  FOR UPDATE;
         │
         ├─────────────────────────────────────┐
         ▼                                     ▼
[Server Validations]                 [Stock Insufficient / Expired]
  • Quantity > 0?                              │
  • Expiry >= CURDATE()?                       ▼
  • Available >= Requested?             [Rollback Transaction]
         │                                     │
         ▼ (Passed)                            ▼
[Deduct Stock from Batch]               [Report Exact Error]
  UPDATE batch SET quantity = quantity - ? 
  WHERE batch_id = ?;
         │
         ▼
[Insert Master Sale]
  INSERT INTO sale (bill_number, ...) VALUES (...);
         │
         ▼
[Insert Line Items]
  INSERT INTO sale_item (sale_id, batch_id, ...) VALUES (...);
         │
         ▼
[Commit Transaction]
         │
         ▼
[Display & Auto-Print Receipt]
```

---

### Module Specifications

1. **Dashboard Module (`pages/dashboard.php`):**
   - Dynamic KPI computation from SQL aggregates.
   - Visual warnings for near-expiry (within 30 days) and expired batches.
   - Low-stock shortage alerts relative to reorder minimums.

2. **Medicines Catalogue (`pages/medicines.php`):**
   - Comprehensive CRUD operations with CSRF protection and server-side validation.
   - Dosage form filters and live stock status calculation.
   - Foreign key constraint checks preventing accidental deletion of catalog items linked to inventory.

3. **Supplier Management (`pages/suppliers.php`):**
   - Vendor directory management.
   - Batch procurement audit modal revealing all batches delivered by a vendor.

4. **Batch Inventory Management (`pages/batches.php`):**
   - Multi-batch tracking per medicine.
   - Expiry calculation relative to `CURDATE()` with color-coded status badges.
   - Strict First-Expiring-First-Out (FEFO) ordering.

5. **Standard Counter Billing (`pages/billing.php`):**
   - Dynamic AJAX search with instant shelf location display.
   - Client-side multi-item cart table with quantity limits.
   - Server-side price recalculation and ACID checkout.

6. **Busy Hour Mode (`pages/busy_hour.php`):**
   - High-contrast, minimal-overhead counter layout.
   - Giant storage shelf identification banner.
   - Instant FEFO batch preselection and keyboard shortcuts (`Enter` to add item, `Ctrl+Enter` to pay).

7. **Sales History & Invoicing (`pages/sales.php` & `pages/view_bill.php`):**
   - Comprehensive sales register with date-range filters.
   - Clean invoice view with printer-friendly styling (`@media print`) suitable for standard A4 or 80mm thermal receipt printers.

8. **Reports & Analytics (`pages/reports.php`):**
   - 5 essential DBMS reports utilizing SQL aggregations (`GROUP BY`, `HAVING`, `SUM`, `AVG`, `COUNT`).

---

### Academic Limitations & Production Roadmap

1. **Current Academic Scope:**
   - Designed for single-store local deployments using XAMPP.
   - Uses session-based CSRF protection and role simulation.
2. **Future Enhancements for Enterprise Production:**
   - Barcode / 2D DataMatrix scanner hardware integration.
   - Role-Based Access Control (RBAC) with granular permissions (Admin, Pharmacist, Cashier).
   - Automated purchase order generation and email dispatch to suppliers upon reaching reorder levels.
   - Multi-branch inventory synchronization via RESTful APIs.
