# Pharmacy Inventory & Billing Management System
## Beginner-Friendly Codebase Walkthrough & Technical Guide

This guide explains how every component of the **Pharmacy Inventory & Billing Management System** works under the hood. It is written in straightforward language for students learning PHP, MySQL, and full-stack web development.

---

### 1. Directory Structure at a Glance

```
Pharmacy_Inventory_Billing_System/
│
├── config.php                  # Database credentials, constants, session init
├── database.sql                # Complete schema, tables, views, sample data
├── lab_queries.sql             # 16 DBMS syllabus practical query examples
├── index.php                   # Entry router redirecting to dashboard
├── README.txt                  # Step-by-step setup and troubleshooting guide
├── PROJECT_DOCUMENTATION.md    # Formal project report with Mermaid ER diagram
├── VIVA_QUESTIONS.md           # 35+ Viva voce questions and model answers
├── CODE_EXPLANATION.md         # This technical file
│
├── assets/
│   ├── css/
│   │   └── style.css           # 100% offline pure CSS (no CDN dependencies)
│   └── js/
│       ├── app.js              # Standard billing cart, search, clocks
│       └── busy_hour.js        # High-speed rush counter keyboard logic
│
├── includes/
│   ├── db.php                  # PDO database connection & error handling
│   ├── functions.php           # Sanitizers, CSRF, date & expiry helpers
│   ├── header.php              # Top navigation bar, live clock, flash messages
│   ├── sidebar.php             # Modern navigation sidebar
│   └── footer.php              # Footer scripts and markup closure
│
└── pages/
    ├── dashboard.php           # Real-time metrics, low-stock & expiry alerts
    ├── medicines.php           # Catalog CRUD, location tracking, reorder levels
    ├── batches.php             # Multi-batch inventory, FEFO tracking, suppliers
    ├── suppliers.php           # Vendor directory & batch procurement audits
    ├── billing.php             # Standard multi-item billing with ACID transaction
    ├── busy_hour.php           # Dedicated rapid-fire counter interface
    ├── sales.php               # Sales invoice register and date filtering
    ├── view_bill.php           # Printable receipt view (supports A4 & thermal)
    ├── reports.php             # 5 SQL aggregated reports (GROUP BY, HAVING)
    └── ajax_api.php            # JSON backend endpoint for real-time search
```

---

### 2. Configuration & Database Connection (`config.php` & `includes/db.php`)

#### `config.php`:
- Defines global constants:
  - `DB_HOST`, `DB_NAME`, `DB_USER`, `DB_PASS`, `DB_PORT`
  - Defaults match standard XAMPP setup: User `root`, empty password `""`, host `127.0.0.1`, database `pharmacy_app_db`.
  - Auto-calculates `BASE_URL` dynamically so links work regardless of whether the project is at `/Pharmacy_Inventory_Billing_System/` or a virtual host.
  - Initiates `session_start()` if not already started.

#### `includes/db.php`:
- Initializes a PDO (PHP Data Objects) connection with modern attributes:
  ```php
  $pdo = new PDO($dsn, DB_USER, DB_PASS, [
      PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
      PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
      PDO::ATTR_EMULATE_PREPARES   => false,
  ]);
  ```
- **Error Handling:** If MySQL is not running or the database is missing, it catches `PDOException` and renders an informative troubleshooting screen with exact resolution steps without exposing raw database passwords.

---

### 3. Security & Utility Functions (`includes/functions.php`)

1. **Output Escaping (`e($data)`):**
   - Calls `htmlspecialchars((string)$data, ENT_QUOTES, 'UTF-8')`.
   - Prevents Cross-Site Scripting (XSS) by neutralizing HTML tags (`<script>`).
2. **CSRF Protection (`csrf_field()`, `verify_csrf_token()`):**
   - Stores a random 32-byte cryptographic token in `$_SESSION['csrf_token']`.
   - Compares the submitted POST token with `hash_equals()`.
3. **Expiry Analysis (`get_expiry_info($expiry_date)`):**
   - Computes signed days between today's date and the batch expiration date:
     - Negative difference: `status = 'expired'`, locked from sale, red badge.
     - 0 to 30 days: `status = 'near_expiry'`, saleable under FEFO, amber badge.
     - Greater than 30 days: `status = 'healthy'`, green badge.
4. **Invoice Number Generator (`generate_bill_number($pdo)`):**
   - Queries the database for the highest sequential number of the day and outputs structured IDs like `INV-20261104-0001`.

---

### 4. Walkthrough of One Complete Sale Operation

Understanding the exact sequence of an order is the most commonly asked question in viva examinations. Here is the step-by-step lifecycle:

```
[Customer arrives at counter]
              │
              ▼
1. Staff types medicine name into search input (e.g. "Dolo")
              │
              ▼
2. JavaScript app.js sends debounced fetch request:
   GET ajax_api.php?action=search_medicines&q=Dolo
              │
              ▼
3. Server returns matching medicines with available stock and storage location
              │
              ▼
4. Staff selects medicine:
   • Location is displayed: "Rack A-01, Shelf 2"
   • Frontend fetches valid batches: GET ajax_api.php?action=get_batches&medicine_id=2
   • Expired batches are excluded; valid batches are sorted with earliest expiry first (FEFO)
              │
              ▼
5. Staff enters quantity (e.g., 10 units) and clicks "Add to Bill"
   • JavaScript validates: requested <= batch.quantity and requested > 0
   • Item is appended to cartItems array and rendered in cart table
              │
              ▼
6. Staff clicks "Complete & Print Bill"
   • Browser sends POST request with CSRF token and items_json payload
              │
              ▼
7. PHP Backend receives request in pages/billing.php:
   • Verifies CSRF token: verify_csrf_token($_POST['csrf_token'])
   • Starts ACID Transaction: $pdo->beginTransaction()
              │
              ▼
8. Pessimistic Row Lock & Server Validation:
   • For each item, executes:
     SELECT quantity, expiry_date, unit_price FROM batch JOIN medicine ... WHERE batch_id = ? FOR UPDATE;
   • Checks if batch.expiry_date < CURDATE() -> If expired, throws Exception!
   • Checks if batch.quantity < requested_quantity -> If insufficient, throws Exception!
              │
              ▼
9. Stock Decrement & Calculation:
   • Updates batch: UPDATE batch SET quantity = quantity - ? WHERE batch_id = ?
   • Multiplies verified database unit_price * requested_quantity
              │
              ▼
10. Database Inserts:
    • Inserts Master Record into `sale` (bill_number, customer, grand_total, payment_method)
    • Inserts Line Items into `sale_item` (sale_id, batch_id, quantity_sold, unit_price, subtotal)
              │
              ▼
11. Commit Transaction:
    • $pdo->commit();
    • Row locks are released.
              │
              ▼
12. Redirect to Receipt:
    • Redirects to pages/view_bill.php?id={sale_id}&autoprint=1
    • Clean printable receipt renders and auto-triggers browser print dialog.
```

*What if an error occurs during step 8 or 9?*
The `catch (Exception $e)` block immediately executes `$pdo->rollBack()`. Any stock decrements or sale records created during this attempt are completely discarded, leaving the database clean and consistent.

---

### 5. Busy Hour Mode Architecture (`pages/busy_hour.php`)

Busy Hour Mode solves the operational issue of counter congestion:
1. **Direct FEFO Item Resolution:**
   Instead of forcing the staff to manually pick a batch from a dropdown, the backend endpoint `ajax_api.php?action=get_fefo_item` executes:
   ```sql
   SELECT b.batch_id, b.batch_number, b.expiry_date, b.quantity, DATEDIFF(b.expiry_date, CURDATE()) AS days_left
   FROM batch b
   WHERE b.medicine_id = ? AND b.expiry_date >= CURDATE() AND b.quantity > 0
   ORDER BY b.expiry_date ASC 
   LIMIT 1;
   ```
   This automatically picks the earliest-expiring active batch without pharmacist intervention.
2. **Prominent Location Indicator:**
   Displays `Rack A-01, Shelf 2` in large typography so staff can immediately grab the box.
3. **Keyboard Acceleration:**
   - Hitting `Enter` in the quantity field adds the item to the bill.
   - Hitting `Ctrl + Enter` (or `Cmd + Enter`) completes the sale and prints the receipt in one action.
4. **Data Integrity:**
   Busy Hour Mode runs the exact same ACID transaction, row-locking, and stock deduction logic as the standard billing screen.

---

### 6. Summary of Reports (`pages/reports.php`)

All reports use native SQL aggregation:
1. **Daily Sales:** Uses `GROUP BY DATE(sale_date)` with `SUM(total_amount)` and `COUNT(sale_id)`.
2. **Low Stock:** Uses `GROUP BY medicine_id` with `HAVING total_valid_stock <= reorder_level`.
3. **Near Expiry:** Uses `WHERE expiry_date BETWEEN CURDATE() AND DATE_ADD(CURDATE(), INTERVAL 30 DAY)`.
4. **Expired Stock Audit:** Computes write-off financial loss using `SUM(quantity * purchase_price)` for batches where `expiry_date < CURDATE()`.
5. **Supplier Summary:** Aggregates delivered batches and stock valuation per supplier.
