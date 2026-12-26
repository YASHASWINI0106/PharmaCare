-- ============================================================================
-- PHARMACY INVENTORY & BILLING MANAGEMENT SYSTEM
-- DBMS Laboratory Query Reference & Demonstration Script
-- Database: pharmacy_app_db
-- 
-- This script contains 16 comprehensive sections aligned with university DBMS
-- lab curriculum. Each query is fully executable against the pharmacy_app_db schema.
-- Comments distinguish queries used in the live web application from lab-practice queries.
-- ============================================================================

USE `pharmacy_app_db`;

-- ============================================================================
-- SECTION 1: DDL - CREATE DATABASE & TABLE STRUCTURES
-- [Used during initial database setup in database.sql]
-- ============================================================================

-- Example: Demonstrating Table Creation with Constraints and Data Types
CREATE TABLE IF NOT EXISTS `medicine_lab_demo` (
    `demo_id` INT AUTO_INCREMENT PRIMARY KEY,
    `brand_name` VARCHAR(100) NOT NULL,
    `dosage_form` VARCHAR(50) NOT NULL,
    `unit_rate` DECIMAL(10,2) NOT NULL CHECK (`unit_rate` >= 0),
    `created_timestamp` TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- Clean up demo table to preserve clean environment
DROP TABLE IF EXISTS `medicine_lab_demo`;


-- ============================================================================
-- SECTION 2: PRIMARY KEYS, FOREIGN KEYS & REFERENTIAL INTEGRITY
-- [Concept: Linking child Batch to parent Medicine & Supplier]
-- ============================================================================

-- Demonstrating Referential Integrity:
-- When a batch references medicine_id = 1, MySQL enforces that medicine_id 1 MUST exist.
-- If someone tries to insert a batch with a non-existent medicine (e.g., ID 99999),
-- MySQL throws Foreign Key constraint violation error (1452).
-- Test query showing constraint behavior:
SELECT 
    b.batch_id,
    b.batch_number,
    b.medicine_id,
    m.medicine_name,
    b.supplier_id,
    s.supplier_name
FROM `batch` b
JOIN `medicine` m ON b.medicine_id = m.medicine_id
JOIN `supplier` s ON b.supplier_id = s.supplier_id
LIMIT 5;


-- ============================================================================
-- SECTION 3: DML - INSERT STATEMENTS
-- [Used by: pages/medicines.php, pages/batches.php, pages/suppliers.php]
-- ============================================================================

-- 3.1 Insert a new medicine into the catalog
INSERT INTO `medicine` 
(`medicine_name`, `strength`, `form`, `manufacturer`, `location`, `unit_price`, `reorder_level`) 
VALUES 
('Ibuprofen', '400 mg', 'Tablet', 'Abbott India', 'Rack A-02, Shelf 3', 4.50, 80);

-- 3.2 Insert a new procurement batch for the newly added medicine
INSERT INTO `batch` 
(`batch_number`, `medicine_id`, `supplier_id`, `expiry_date`, `quantity`, `purchase_price`) 
VALUES 
('IBU-2026-X1', LAST_INSERT_ID(), 1, DATE_ADD(CURDATE(), INTERVAL 365 DAY), 200, 3.10);


-- ============================================================================
-- SECTION 4: BASIC PROJECTION & SELECTION (SELECT & DISTINCT)
-- [Used by: Dropdown filters in pages/medicines.php]
-- ============================================================================

-- 4.1 Project specific columns (Projection)
SELECT medicine_id, medicine_name, strength, location, unit_price 
FROM `medicine`;

-- 4.2 Find all distinct dosage forms available in inventory
SELECT DISTINCT form 
FROM `medicine` 
ORDER BY form ASC;


-- ============================================================================
-- SECTION 5: FILTERING WITH WHERE CLAUSE & LOGICAL OPERATORS
-- [Used by: Live search and status filtering]
-- ============================================================================

-- 5.1 Find medicines that are either Tablets or Capsules with price under ₹ 10
SELECT medicine_name, strength, form, unit_price 
FROM `medicine`
WHERE (form = 'Tablet' OR form = 'Capsule') AND unit_price < 10.00;

-- 5.2 Pattern matching (LIKE) to locate medicines by storage rack
SELECT medicine_id, medicine_name, location 
FROM `medicine`
WHERE location LIKE 'Rack A%';


-- ============================================================================
-- SECTION 6: SORTING WITH ORDER BY (ASC / DESC)
-- [Used by: pages/batches.php for FEFO sorting]
-- ============================================================================

-- FEFO (First Expiring First Out) Sort:
-- Prioritizes dispensing batches that will expire earliest to prevent financial loss.
SELECT 
    b.batch_number, 
    m.medicine_name, 
    b.expiry_date, 
    b.quantity,
    DATEDIFF(b.expiry_date, CURDATE()) AS days_until_expiry
FROM `batch` b
JOIN `medicine` m ON b.medicine_id = m.medicine_id
WHERE b.quantity > 0 AND b.expiry_date >= CURDATE()
ORDER BY b.expiry_date ASC, b.quantity DESC;


-- ============================================================================
-- SECTION 7: DML - UPDATE STATEMENTS
-- [Used by: Stock deduction in pages/billing.php & pages/busy_hour.php]
-- ============================================================================

-- 7.1 Deduct stock when an item is sold
UPDATE `batch` 
SET quantity = quantity - 5 
WHERE batch_id = 1 AND quantity >= 5;

-- 7.2 Update physical storage location when reorganizing shelves
UPDATE `medicine` 
SET location = 'Drawer C-01, Tray 3' 
WHERE medicine_name = 'Cetirizine Hydrochloride';


-- ============================================================================
-- SECTION 8: DML - DELETE STATEMENTS (WITH INTEGRITY CHECKS)
-- [Used by: Delete handlers with foreign key protection]
-- ============================================================================

-- Safe demonstration: Deleting the temporary Ibuprofen test record
DELETE FROM `batch` 
WHERE batch_number = 'IBU-2026-X1';

DELETE FROM `medicine` 
WHERE medicine_name = 'Ibuprofen';


-- ============================================================================
-- SECTION 9: AGGREGATE FUNCTIONS (COUNT, SUM, AVG, MIN, MAX)
-- [Used by: pages/dashboard.php & pages/reports.php]
-- ============================================================================

-- Aggregate statistical summary of inventory valuation and catalog metrics
SELECT 
    COUNT(DISTINCT m.medicine_id) AS total_distinct_medicines,
    COUNT(b.batch_id)             AS total_active_batches,
    SUM(b.quantity)               AS total_units_in_warehouse,
    AVG(m.unit_price)             AS average_selling_price,
    MIN(b.purchase_price)         AS lowest_purchase_cost,
    MAX(b.purchase_price)         AS highest_purchase_cost,
    SUM(b.quantity * b.purchase_price) AS total_inventory_cost_valuation
FROM `medicine` m
LEFT JOIN `batch` b ON m.medicine_id = b.medicine_id AND b.expiry_date >= CURDATE();


-- ============================================================================
-- SECTION 10: GROUP BY AND HAVING CLAUSES
-- [Crucial DBMS Concept: Filter groups vs individual rows]
-- ============================================================================

-- 10.1 GROUP BY: Aggregate valid stock per medicine
-- [Used in vw_available_stock and pages/medicines.php]
SELECT 
    m.medicine_name,
    m.strength,
    m.reorder_level,
    COALESCE(SUM(b.quantity), 0) AS total_available_stock
FROM `medicine` m
LEFT JOIN `batch` b ON m.medicine_id = b.medicine_id AND b.expiry_date >= CURDATE()
GROUP BY m.medicine_id, m.medicine_name, m.strength, m.reorder_level;

-- 10.2 HAVING: Identify medicines whose aggregate stock is below reorder minimum
-- [WHERE filters rows before grouping; HAVING filters aggregated groups!]
SELECT 
    m.medicine_name,
    m.location,
    m.reorder_level,
    COALESCE(SUM(b.quantity), 0) AS current_stock
FROM `medicine` m
LEFT JOIN `batch` b ON m.medicine_id = b.medicine_id AND b.expiry_date >= CURDATE()
GROUP BY m.medicine_id, m.medicine_name, m.location, m.reorder_level
HAVING current_stock <= m.reorder_level;


-- ============================================================================
-- SECTION 11: SQL JOINS (INNER JOIN, LEFT JOIN, MULTI-TABLE JOIN)
-- ============================================================================

-- 11.1 INNER JOIN: Get line-items of a bill with medicine details
-- [Used by: pages/view_bill.php]
SELECT 
    s.bill_number,
    s.sale_date,
    m.medicine_name,
    b.batch_number,
    si.quantity_sold,
    si.unit_price,
    si.subtotal
FROM `sale` s
INNER JOIN `sale_item` si ON s.sale_id = si.sale_id
INNER JOIN `batch` b      ON si.batch_id = b.batch_id
INNER JOIN `medicine` m   ON b.medicine_id = m.medicine_id
WHERE s.sale_id = 1;

-- 11.2 LEFT JOIN: List all suppliers and their delivered batches
-- (Includes suppliers even if they have 0 active batches)
SELECT 
    s.supplier_name,
    s.phone,
    b.batch_number,
    b.quantity,
    b.expiry_date
FROM `supplier` s
LEFT JOIN `batch` b ON s.supplier_id = b.supplier_id
ORDER BY s.supplier_name ASC;


-- ============================================================================
-- SECTION 12: SUBQUERIES (CORRELATED & NESTED)
-- ============================================================================

-- 12.1 Scalar Subquery: Find medicines priced above the catalog average
SELECT medicine_name, strength, unit_price 
FROM `medicine`
WHERE unit_price > (SELECT AVG(unit_price) FROM `medicine`);

-- 12.2 Correlated Subquery: Find medicines that have at least one batch expiring in <= 30 days
SELECT m.medicine_id, m.medicine_name, m.location 
FROM `medicine` m
WHERE EXISTS (
    SELECT 1 FROM `batch` b 
    WHERE b.medicine_id = m.medicine_id 
      AND b.expiry_date BETWEEN CURDATE() AND DATE_ADD(CURDATE(), INTERVAL 30 DAY)
      AND b.quantity > 0
);


-- ============================================================================
-- SECTION 13: SQL VIEWS (VIRTUAL TABLES)
-- [Defined in database.sql for real-time reporting]
-- ============================================================================

-- 13.1 Querying the Available Stock View
SELECT * FROM `vw_available_stock` 
WHERE stock_status = 'Low Stock';

-- 13.2 Querying the Near-Expiry View
SELECT batch_number, medicine_name, days_remaining, potential_loss_value 
FROM `vw_expiring_soon_batches`;

-- 13.3 Querying the Daily Sales View
SELECT * FROM `vw_daily_sales`;


-- ============================================================================
-- SECTION 14: INDEXES & PERFORMANCE OPTIMIZATION
-- [Demonstrating EXPLAIN query plan execution]
-- ============================================================================

-- Check index usage when searching by expiry date:
-- Since idx_batch_expiry exists on batch(expiry_date), MySQL performs an index range scan!
EXPLAIN SELECT batch_id, batch_number, quantity 
FROM `batch` 
WHERE expiry_date <= DATE_ADD(CURDATE(), INTERVAL 30 DAY);


-- ============================================================================
-- SECTION 15: DATABASE TRANSACTIONS (ACID IMPLEMENTATION)
-- [The exact logic executed by PDO in pages/billing.php and pages/busy_hour.php]
-- ============================================================================

START TRANSACTION;

-- Step 1: Pessimistic Row Lock on Batch (Prevents race conditions / overselling)
SELECT quantity, expiry_date 
FROM `batch` 
WHERE batch_id = 4 
FOR UPDATE;

-- Step 2: Deduct stock from the batch
UPDATE `batch` 
SET quantity = quantity - 2 
WHERE batch_id = 4;

-- Step 3: Insert master sale record
INSERT INTO `sale` (`bill_number`, `sale_date`, `customer_name`, `total_amount`, `payment_method`)
VALUES ('INV-DEMO-TRANS1', NOW(), 'Lab Demo Customer', 7.00, 'Cash');

SET @demo_sale_id = LAST_INSERT_ID();

-- Step 4: Insert line item referencing the sale and batch
INSERT INTO `sale_item` (`sale_id`, `batch_id`, `quantity_sold`, `unit_price`, `subtotal`)
VALUES (@demo_sale_id, 4, 2, 3.50, 7.00);

-- Step 5: Commit changes atomically
COMMIT;

-- Clean up demo transaction to leave sample data intact
DELETE FROM `sale` WHERE `bill_number` = 'INV-DEMO-TRANS1';


-- ============================================================================
-- SECTION 16: STORED PROCEDURE FOR INVENTORY AUDIT
-- [Demonstrates advanced procedural SQL in MySQL / MariaDB]
-- ============================================================================

DELIMITER $$

DROP PROCEDURE IF EXISTS `sp_GetMedicineInventoryAudit`$$

CREATE PROCEDURE `sp_GetMedicineInventoryAudit`(IN p_med_id INT)
BEGIN
    -- 1. Medicine Master Record
    SELECT 
        medicine_id, medicine_name, strength, form, location, unit_price, reorder_level
    FROM `medicine`
    WHERE medicine_id = p_med_id;

    -- 2. Breakdown of all Batches (Valid, Near Expiry, and Expired)
    SELECT 
        b.batch_id,
        b.batch_number,
        s.supplier_name,
        b.expiry_date,
        DATEDIFF(b.expiry_date, CURDATE()) AS days_left,
        b.quantity,
        b.purchase_price,
        CASE 
            WHEN b.expiry_date < CURDATE() THEN 'EXPIRED (Dead Stock)'
            WHEN b.expiry_date <= DATE_ADD(CURDATE(), INTERVAL 30 DAY) THEN 'NEAR EXPIRY (FEFO Priority)'
            ELSE 'HEALTHY (Active)'
        END AS batch_condition
    FROM `batch` b
    JOIN `supplier` s ON b.supplier_id = s.supplier_id
    WHERE b.medicine_id = p_med_id
    ORDER BY b.expiry_date ASC;
END$$

DELIMITER ;

-- Test the Stored Procedure for Paracetamol (medicine_id = 1):
CALL sp_GetMedicineInventoryAudit(1);
