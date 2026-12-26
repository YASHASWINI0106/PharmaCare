================================================================================
PHARMACY INVENTORY & BILLING MANAGEMENT SYSTEM
DBMS Laboratory Project - Academic Edition
Technology Stack: PHP 8+, MySQL (InnoDB), PDO, HTML5, CSS3, JavaScript
Target Local Server: XAMPP on Windows
================================================================================

--------------------------------------------------------------------------------
TABLE OF CONTENTS:
--------------------------------------------------------------------------------
1. System Requirements
2. Quick Setup & Installation Guide (Step-by-Step)
3. Default Login / Access URLs
4. Verification & Testing Checklist
5. Troubleshooting Common XAMPP & MySQL Errors
6. Key Features to Demonstrate in DBMS Lab Evaluation
7. Project Structure & File Guide

================================================================================
1. SYSTEM REQUIREMENTS
================================================================================
- Operating System: Windows 10 or 11
- Web Server: Apache (bundled with XAMPP)
- Database: MySQL 5.7+ or MariaDB 10.4+ (bundled with XAMPP)
- PHP: Version 8.0, 8.1, or 8.2+ with PDO MySQL extension enabled
- Web Browser: Google Chrome, Microsoft Edge, or Mozilla Firefox
- Internet Connection: NOT REQUIRED (100% offline compatible)

================================================================================
2. QUICK SETUP & INSTALLATION GUIDE
================================================================================

STEP 1: Start XAMPP Control Panel
- Open "XAMPP Control Panel" from the Start Menu or desktop.
- Click the "Start" button next to "Apache". Ensure the module turns green.
- Click the "Start" button next to "MySQL". Ensure the module turns green.

STEP 2: Place Project Files in htdocs
- Ensure the project folder named "Pharmacy_Inventory_Billing_System" is located at:
  C:\xampp\htdocs\Pharmacy_Inventory_Billing_System\
- (If extracted from a ZIP, copy the folder directly into C:\xampp\htdocs\).

STEP 3: Import the Database
- Open your web browser and navigate to:
  http://localhost/phpmyadmin/
- In the top navigation bar of phpMyAdmin, click the "Import" tab.
- Click the "Choose File" button.
- Browse to:
  C:\xampp\htdocs\Pharmacy_Inventory_Billing_System\database.sql
- Leave all other options at their default settings and click the "Import" / "Go"
  button at the bottom of the page.
- You will see a green success message: "Import has been successfully finished".
- In the left sidebar of phpMyAdmin, click on "pharmacy_app_db" to verify that
  5 tables (medicine, supplier, batch, sale, sale_item) and 4 views are present.

STEP 4: Database Credentials (config.php)
- The project is pre-configured with XAMPP's standard local defaults:
  * Host: 127.0.0.1
  * Port: 3306
  * Database Name: pharmacy_app_db
  * Username: root
  * Password: "" (blank, empty string)
- If your MySQL uses a password or non-standard port, open "config.php" in VS Code
  or Notepad and update DB_USER, DB_PASS, or DB_PORT accordingly.

STEP 5: Launch the Application
- Open your web browser and go to:
  http://localhost/Pharmacy_Inventory_Billing_System/
- You will be automatically redirected to the interactive Dashboard.

================================================================================
3. DEFAULT ACCESS URLS
================================================================================
- Dashboard:        http://localhost/Pharmacy_Inventory_Billing_System/pages/dashboard.php
- Busy Hour Mode:   http://localhost/Pharmacy_Inventory_Billing_System/pages/busy_hour.php
- Standard Billing: http://localhost/Pharmacy_Inventory_Billing_System/pages/billing.php
- Medicines:        http://localhost/Pharmacy_Inventory_Billing_System/pages/medicines.php
- Batches:          http://localhost/Pharmacy_Inventory_Billing_System/pages/batches.php
- Suppliers:        http://localhost/Pharmacy_Inventory_Billing_System/pages/suppliers.php
- Sales History:    http://localhost/Pharmacy_Inventory_Billing_System/pages/sales.php
- Reports:          http://localhost/Pharmacy_Inventory_Billing_System/pages/reports.php

================================================================================
4. VERIFICATION & TESTING CHECKLIST
================================================================================
Run through this 5-minute checklist before your lab demonstration:

[ ] 1. Dashboard Metrics:
       Verify that the KPI cards display dynamic numbers (Total Medicines, In-Stock
       Units, Low Stock Alerts, Near Expiry Alerts, Expired Batches).
[ ] 2. Storage Location Indicator:
       Navigate to "Medicines Catalog". Verify each medicine displays its shelf
       location (e.g. "Rack A-01, Shelf 1").
[ ] 3. Expiry Lock Verification:
       Go to "Batch Inventory". Notice that expired batches (e.g., PARA-2023-OLD)
       are marked with red badges and labeled "Locked from Sale".
[ ] 4. Standard Billing Test:
       Go to "New Billing". Type "Paracetamol" in the search box.
       Select Paracetamol. Notice:
       - Shelf location displays automatically.
       - The batch dropdown ONLY lists non-expired batches (FEFO order).
       - Add 5 units to the cart. Complete the sale.
       - Verify that a clean printable receipt appears and auto-prompts print.
[ ] 5. Busy Hour Mode Test:
       Click "⚡ Busy Hour Mode" in the top bar.
       - Type "Dolo" in the prominent search bar and select it.
       - Notice the giant green location banner: "Rack A-01, Shelf 2".
       - Hit Enter to add to the bill.
       - Hit Ctrl+Enter to checkout instantly.
[ ] 6. Stock Decrement Verification:
       Check "Batch Inventory" to confirm that the stock of the sold batch has
       decreased by the exact quantity sold.
[ ] 7. Aggregation Reports:
       Open "Reports & Analytics" and view the 5 SQL reports (Daily Sales, Low Stock,
       Near Expiry, Expired Dead Stock, Supplier Breakdown).

================================================================================
5. TROUBLESHOOTING COMMON XAMPP & MYSQL ERRORS
================================================================================

ISSUE 1: "Can't connect to MySQL server on 'localhost' (10013 / 2002)"
CAUSE: MySQL is not started in the XAMPP Control Panel.
FIX:
1. Open XAMPP Control Panel.
2. Click "Start" next to MySQL. If MySQL is blocked by another service, click
   "Config" on MySQL, change port from 3306 to 3307, update DB_PORT in config.php.

ISSUE 2: "Apache shutdown unexpectedly (Port 80 / 443 in use)"
CAUSE: Another program (Skype, VMware, IIS, or World Wide Web Publishing Service)
       is using port 80.
FIX:
1. In XAMPP Control Panel, click "Config" (button with wrench) -> "Service & Port Settings".
2. Or click "Config" next to Apache -> `httpd.conf` and change `Listen 80` to `Listen 8080`.
3. If changed to 8080, access URLs using: http://localhost:8080/Pharmacy_Inventory_Billing_System/

ISSUE 3: "Access denied for user 'root'@'localhost'"
CAUSE: MySQL root user has a password set, but config.php has DB_PASS as empty "".
FIX:
1. Open `config.php` in a text editor.
2. Change: `define('DB_PASS', 'your_mysql_password');`
3. Save the file and refresh your browser.

ISSUE 4: "Table 'pharmacy_app_db.medicine' doesn't exist"
CAUSE: `database.sql` has not been imported into phpMyAdmin yet.
FIX:
1. Open http://localhost/phpmyadmin/
2. Click "Import", choose `database.sql`, and click "Go".

ISSUE 5: "404 Not Found"
CAUSE: The project folder is placed in the wrong directory or renamed.
FIX:
Ensure the folder path is exactly:
C:\xampp\htdocs\Pharmacy_Inventory_Billing_System\
(Check capitalization and underscore placement).

================================================================================
6. KEY FEATURES TO DEMONSTRATE IN DBMS LAB EVALUATION
================================================================================
1. Relational Integrity: Show that Batches cannot exist without a valid Medicine
   and Supplier foreign key reference (`ON DELETE RESTRICT`).
2. ACID Transactions & Pessimistic Locking: Explain `SELECT ... FOR UPDATE` in
   `billing.php` to demonstrate concurrency control.
3. Dynamic Expiry & FEFO: Demonstrate that expired stock is mathematically locked
   from sales, and batches expiring soonest are prioritized.
4. Storage Location Optimization: Show that location is normalized in `medicine`
   so reorganizing a shelf only requires a single UPDATE query.
5. High-Speed Busy Hour Mode: Demonstrate keyboard-driven rapid billing with
   instant shelf identification for counter rush hours.

================================================================================
7. PROJECT DOCUMENTATION FILES INCLUDED
================================================================================
- README.txt               : Setup and usage instructions (this file)
- database.sql             : Full SQL database creation and demo seed data script
- lab_queries.sql          : 16 DBMS syllabus practical query examples with notes
- PROJECT_DOCUMENTATION.md : Full report, synopsis, Mermaid ER diagram, schema
- VIVA_QUESTIONS.md        : 35+ Viva voce questions and high-scoring answers
- CODE_EXPLANATION.md      : Step-by-step code walkthrough for learning

================================================================================
Created for Academic DBMS Laboratory Demonstration & Technical Evaluation.
================================================================================
