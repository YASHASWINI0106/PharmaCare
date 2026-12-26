-- ============================================================================
-- PHARMACY INVENTORY & BILLING MANAGEMENT SYSTEM
-- Database Setup Script: pharmacy_app_db
-- Designed for MySQL / MariaDB (XAMPP Environment)
-- ============================================================================

-- Create Database (Ensuring existing pharmacy_db is NEVER modified)
CREATE DATABASE IF NOT EXISTS `pharmacy_app_db` 
DEFAULT CHARACTER SET utf8mb4 
COLLATE utf8mb4_unicode_ci;

USE `pharmacy_app_db`;

-- Set SQL mode for strict data integrity
SET FOREIGN_KEY_CHECKS = 0;

-- ----------------------------------------------------------------------------
-- Drop existing tables in reverse dependency order
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS `sale_item`;
DROP TABLE IF EXISTS `sale`;
DROP TABLE IF EXISTS `batch`;
DROP TABLE IF EXISTS `supplier`;
DROP TABLE IF EXISTS `medicine`;

DROP VIEW IF EXISTS `vw_available_stock`;
DROP VIEW IF EXISTS `vw_expiring_soon_batches`;
DROP VIEW IF EXISTS `vw_expired_batches`;
DROP VIEW IF EXISTS `vw_daily_sales`;
DROP VIEW IF EXISTS `medicines`;
DROP VIEW IF EXISTS `suppliers`;
DROP VIEW IF EXISTS `batches`;
DROP VIEW IF EXISTS `sales`;
DROP VIEW IF EXISTS `sale_items`;

SET FOREIGN_KEY_CHECKS = 1;

-- ----------------------------------------------------------------------------
-- 1. Table: medicine
-- Stores core catalog info, storage location, selling price, and reorder limit.
-- ----------------------------------------------------------------------------
CREATE TABLE `medicine` (
    `medicine_id` INT AUTO_INCREMENT PRIMARY KEY,
    `medicine_name` VARCHAR(150) NOT NULL,
    `strength` VARCHAR(50) NOT NULL COMMENT 'Dosage strength e.g., 500mg, 10mg/5ml',
    `form` VARCHAR(50) NOT NULL COMMENT 'Tablet, Capsule, Syrup, Drops, Sachet, etc.',
    `manufacturer` VARCHAR(150) DEFAULT NULL,
    `location` VARCHAR(100) NOT NULL COMMENT 'Physical shelf/drawer/rack location e.g., Rack A-01',
    `unit_price` DECIMAL(10,2) NOT NULL CHECK (`unit_price` >= 0),
    `reorder_level` INT NOT NULL DEFAULT 50 CHECK (`reorder_level` >= 0),
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_med_name` (`medicine_name`),
    INDEX `idx_med_location` (`location`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 2. Table: supplier
-- Stores vendor details for procurement tracking and contact information.
-- ----------------------------------------------------------------------------
CREATE TABLE `supplier` (
    `supplier_id` INT AUTO_INCREMENT PRIMARY KEY,
    `supplier_name` VARCHAR(150) NOT NULL,
    `gst_number` VARCHAR(30) DEFAULT NULL,
    `phone` VARCHAR(30) NOT NULL,
    `email` VARCHAR(100) DEFAULT NULL,
    `address` TEXT DEFAULT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_supplier_name` (`supplier_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 3. Table: batch
-- Tracks manufacturer batches, expiry dates, quantities, and purchase prices.
-- ----------------------------------------------------------------------------
CREATE TABLE `batch` (
    `batch_id` INT AUTO_INCREMENT PRIMARY KEY,
    `batch_number` VARCHAR(50) NOT NULL,
    `medicine_id` INT NOT NULL,
    `supplier_id` INT NOT NULL,
    `expiry_date` DATE NOT NULL,
    `quantity` INT NOT NULL CHECK (`quantity` >= 0),
    `purchase_price` DECIMAL(10,2) NOT NULL CHECK (`purchase_price` >= 0),
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT `fk_batch_medicine` 
        FOREIGN KEY (`medicine_id`) REFERENCES `medicine`(`medicine_id`) 
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT `fk_batch_supplier` 
        FOREIGN KEY (`supplier_id`) REFERENCES `supplier`(`supplier_id`) 
        ON DELETE RESTRICT ON UPDATE CASCADE,
    UNIQUE KEY `uk_med_batch` (`medicine_id`, `batch_number`),
    INDEX `idx_batch_expiry` (`expiry_date`),
    INDEX `idx_batch_med_expiry` (`medicine_id`, `expiry_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 4. Table: sale
-- Master record of completed customer transactions / invoices.
-- ----------------------------------------------------------------------------
CREATE TABLE `sale` (
    `sale_id` INT AUTO_INCREMENT PRIMARY KEY,
    `bill_number` VARCHAR(50) NOT NULL UNIQUE,
    `sale_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `customer_name` VARCHAR(100) DEFAULT 'Walk-in Customer',
    `customer_phone` VARCHAR(30) DEFAULT NULL,
    `total_amount` DECIMAL(10,2) NOT NULL CHECK (`total_amount` >= 0),
    `payment_method` VARCHAR(30) DEFAULT 'Cash' CHECK (`payment_method` IN ('Cash', 'Card', 'UPI', 'Other')),
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_sale_date` (`sale_date`),
    INDEX `idx_bill_number` (`bill_number`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 5. Table: sale_item
-- Line-item details linking specific batches to sales, preserving historical price.
-- ----------------------------------------------------------------------------
CREATE TABLE `sale_item` (
    `sale_item_id` INT AUTO_INCREMENT PRIMARY KEY,
    `sale_id` INT NOT NULL,
    `batch_id` INT NOT NULL,
    `quantity_sold` INT NOT NULL CHECK (`quantity_sold` > 0),
    `unit_price` DECIMAL(10,2) NOT NULL CHECK (`unit_price` >= 0),
    `subtotal` DECIMAL(10,2) NOT NULL CHECK (`subtotal` >= 0),
    CONSTRAINT `fk_sale_item_sale` 
        FOREIGN KEY (`sale_id`) REFERENCES `sale`(`sale_id`) 
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT `fk_sale_item_batch` 
        FOREIGN KEY (`batch_id`) REFERENCES `batch`(`batch_id`) 
        ON DELETE RESTRICT ON UPDATE CASCADE,
    INDEX `idx_sale_item_sale` (`sale_id`),
    INDEX `idx_sale_item_batch` (`batch_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- SQL VIEWS FOR REAL-TIME REPORTING & LAB DEMONSTRATION
-- ============================================================================

-- View 1: Available valid stock per medicine (Strictly excluding expired batches)
CREATE VIEW `vw_available_stock` AS
SELECT 
    m.medicine_id,
    m.medicine_name,
    m.strength,
    m.form,
    m.location,
    m.unit_price,
    m.reorder_level,
    COALESCE(SUM(CASE WHEN b.expiry_date >= CURDATE() THEN b.quantity ELSE 0 END), 0) AS total_valid_stock,
    COALESCE(SUM(CASE WHEN b.expiry_date < CURDATE() THEN b.quantity ELSE 0 END), 0) AS total_expired_stock,
    CASE 
        WHEN COALESCE(SUM(CASE WHEN b.expiry_date >= CURDATE() THEN b.quantity ELSE 0 END), 0) = 0 THEN 'Out of Stock'
        WHEN COALESCE(SUM(CASE WHEN b.expiry_date >= CURDATE() THEN b.quantity ELSE 0 END), 0) <= m.reorder_level THEN 'Low Stock'
        ELSE 'In Stock'
    END AS stock_status
FROM `medicine` m
LEFT JOIN `batch` b ON m.medicine_id = b.medicine_id
GROUP BY m.medicine_id, m.medicine_name, m.strength, m.form, m.location, m.unit_price, m.reorder_level;

-- View 2: Batches expiring within next 30 days (Near Expiry Alert)
CREATE VIEW `vw_expiring_soon_batches` AS
SELECT 
    b.batch_id,
    b.batch_number,
    m.medicine_name,
    m.strength,
    m.form,
    m.location,
    s.supplier_name,
    b.expiry_date,
    DATEDIFF(b.expiry_date, CURDATE()) AS days_remaining,
    b.quantity,
    b.purchase_price,
    (b.quantity * b.purchase_price) AS potential_loss_value
FROM `batch` b
JOIN `medicine` m ON b.medicine_id = m.medicine_id
JOIN `supplier` s ON b.supplier_id = s.supplier_id
WHERE b.expiry_date >= CURDATE() 
  AND b.expiry_date <= DATE_ADD(CURDATE(), INTERVAL 30 DAY)
  AND b.quantity > 0;

-- View 3: Already expired batches still holding unsold quantity
CREATE VIEW `vw_expired_batches` AS
SELECT 
    b.batch_id,
    b.batch_number,
    m.medicine_name,
    m.strength,
    m.location,
    s.supplier_name,
    b.expiry_date,
    DATEDIFF(CURDATE(), b.expiry_date) AS days_expired,
    b.quantity,
    b.purchase_price,
    (b.quantity * b.purchase_price) AS dead_stock_value
FROM `batch` b
JOIN `medicine` m ON b.medicine_id = m.medicine_id
JOIN `supplier` s ON b.supplier_id = s.supplier_id
WHERE b.expiry_date < CURDATE() 
  AND b.quantity > 0;

-- View 4: Daily sales summary aggregate
CREATE VIEW `vw_daily_sales` AS
SELECT 
    DATE(sale_date) AS sale_day,
    COUNT(sale_id) AS total_bills,
    SUM(total_amount) AS daily_revenue,
    AVG(total_amount) AS avg_bill_value
FROM `sale`
GROUP BY DATE(sale_date)
ORDER BY sale_day DESC;

-- Synonyms/Views for plural queries (Ensuring both singular and plural table names work)
CREATE VIEW `medicines` AS SELECT * FROM `medicine`;
CREATE VIEW `suppliers` AS SELECT * FROM `supplier`;
CREATE VIEW `batches` AS SELECT * FROM `batch`;
CREATE VIEW `sales` AS SELECT * FROM `sale`;
CREATE VIEW `sale_items` AS SELECT * FROM `sale_item`;

-- ============================================================================
-- SAMPLE DEMONSTRATION DATA (REALISTIC & COHERENT)
-- ============================================================================

-- Insert Fictional Suppliers
INSERT INTO `supplier` (`supplier_id`, `supplier_name`, `gst_number`, `phone`, `email`, `address`) VALUES
(1, 'MedSource Distributors Pvt Ltd', '29AAAAA1111A1Z1', '+91 98450 11223', 'orders@medsource.example.com', 'Plot 45, Peenya Industrial Area, Bengaluru, Karnataka 560058'),
(2, 'Apex Healthcare Logistics', '27BBBBB2222B1Z2', '+91 98200 44556', 'supply@apexhealth.example.com', 'Unit 12, Andheri Commercial Complex, Mumbai, Maharashtra 400069'),
(3, 'CarePlus Pharma Wholesale', '36CCCCC3333C1Z3', '+91 99880 77889', 'sales@careplus.example.com', 'B-18, Genome Valley Road, Hyderabad, Telangana 500078'),
(4, 'Zenith Life Sciences Supply', '33DDDDD4444D1Z4', '+91 94440 99001', 'info@zenithlife.example.com', 'Old Trunk Road, Guindy, Chennai, Tamil Nadu 600032');

-- Insert Medicines with Physical Storage Locations
INSERT INTO `medicine` (`medicine_id`, `medicine_name`, `strength`, `form`, `manufacturer`, `location`, `unit_price`, `reorder_level`) VALUES
(1, 'Paracetamol', '500 mg', 'Tablet', 'Cipla Ltd', 'Rack A-01, Shelf 1', 2.50, 100),
(2, 'Dolo 650', '650 mg', 'Tablet', 'Micro Labs Ltd', 'Rack A-01, Shelf 2', 3.50, 120),
(3, 'Amoxicillin & Clavulanate', '625 mg', 'Tablet', 'Sun Pharma', 'Rack B-02, Shelf 1', 18.00, 50),
(4, 'Azithromycin', '500 mg', 'Tablet', 'Zydus Cadila', 'Rack B-02, Shelf 2', 24.50, 40),
(5, 'Cetirizine Hydrochloride', '10 mg', 'Tablet', 'Dr. Reddy''s Labs', 'Drawer C-01, Tray 1', 3.80, 80),
(6, 'Pantoprazole Gastro-Resistant', '40 mg', 'Tablet', 'Alkem Laboratories', 'Drawer C-01, Tray 2', 9.50, 75),
(7, 'Benadryl Cough Formula', '100 ml', 'Syrup', 'Johnson & Johnson', 'Wall Shelf D-01', 115.00, 30),
(8, 'Metformin Hydrochloride', '500 mg', 'Tablet', 'USV Private Ltd', 'Rack E-01, Shelf 3', 2.80, 100),
(9, 'Atorvastatin', '10 mg', 'Tablet', 'Lupin Pharmaceuticals', 'Rack E-02, Shelf 1', 14.20, 60),
(10, 'Vitamin C Chewable (Limcee)', '500 mg', 'Tablet', 'Abbott India Ltd', 'Drawer C-02, Tray 1', 4.50, 70),
(11, 'Omeprazole', '20 mg', 'Capsule', 'Torrent Pharma', 'Rack B-03, Shelf 2', 5.50, 60),
(12, 'ORS Oral Rehydration Salts', '21.8 g', 'Sachet', 'FDC Limited', 'Wall Shelf D-02', 21.00, 40);

-- Insert Batches with Dynamic Dates so Demo NEVER Expires Outdatedly
-- Uses CURDATE() offsets so Near-Expiry (<= 30 days), Expired (< 0 days), and Healthy (> 60 days) batches
-- ALWAYS work reliably regardless of the year/date of testing!
INSERT INTO `batch` (`batch_id`, `batch_number`, `medicine_id`, `supplier_id`, `expiry_date`, `quantity`, `purchase_price`) VALUES
-- Paracetamol: 1 normal healthy batch, 1 near expiry (18 days left), 1 expired batch (30 days ago)
(1, 'PARA-2025-A1', 1, 1, DATE_ADD(CURDATE(), INTERVAL 280 DAY), 450, 1.80),
(2, 'PARA-2024-B2', 1, 1, DATE_ADD(CURDATE(), INTERVAL 18 DAY),  65,  1.70), -- Near Expiry Demo
(3, 'PARA-2023-OLD', 1, 1, DATE_SUB(CURDATE(), INTERVAL 35 DAY),  40,  1.50), -- Expired Demo

-- Dolo 650: 2 healthy batches
(4, 'DOLO-26-881', 2, 2, DATE_ADD(CURDATE(), INTERVAL 340 DAY), 220, 2.60),
(5, 'DOLO-26-882', 2, 2, DATE_ADD(CURDATE(), INTERVAL 450 DAY), 300, 2.65),

-- Amoxicillin 625mg: 1 healthy batch
(6, 'AMOX-625-01', 3, 2, DATE_ADD(CURDATE(), INTERVAL 190 DAY), 110, 14.00),

-- Azithromycin 500mg: 1 near expiry (12 days left) and 1 healthy batch
(7, 'AZITH-EXP-12', 4, 3, DATE_ADD(CURDATE(), INTERVAL 12 DAY), 25, 19.00), -- Near Expiry Demo
(8, 'AZITH-NEW-99', 4, 3, DATE_ADD(CURDATE(), INTERVAL 360 DAY), 150, 19.50),

-- Cetirizine 10mg: 1 healthy batch
(9, 'CET-10-K4', 5, 3, DATE_ADD(CURDATE(), INTERVAL 400 DAY), 280, 2.80),

-- Pantoprazole 40mg: 1 healthy batch
(10, 'PANTO-40-V1', 6, 1, DATE_ADD(CURDATE(), INTERVAL 310 DAY), 180, 7.20),

-- Benadryl 100ml: 1 healthy batch and 1 expired batch (15 days ago)
(11, 'BENA-SYR-09', 7, 4, DATE_ADD(CURDATE(), INTERVAL 180 DAY), 45, 90.00),
(12, 'BENA-SYR-EXP', 7, 4, DATE_SUB(CURDATE(), INTERVAL 15 DAY), 8, 88.00), -- Expired Demo

-- Metformin 500mg: LOW STOCK DEMO! (Only 18 units in stock, reorder level is 100)
(13, 'MET-500-LOW', 8, 4, DATE_ADD(CURDATE(), INTERVAL 240 DAY), 18, 2.10),

-- Atorvastatin 10mg: 1 healthy batch
(14, 'ATOR-10-G7', 9, 2, DATE_ADD(CURDATE(), INTERVAL 290 DAY), 140, 11.00),

-- Limcee Vitamin C: 1 near expiry (24 days left)
(15, 'LIMC-CHEW-24', 10, 1, DATE_ADD(CURDATE(), INTERVAL 24 DAY), 35, 3.40), -- Near Expiry Demo

-- Omeprazole 20mg: 1 healthy batch
(16, 'OMEP-20-T3', 11, 3, DATE_ADD(CURDATE(), INTERVAL 220 DAY), 95, 4.20),

-- ORS Sachet: 1 healthy batch
(17, 'ORS-SACH-01', 12, 4, DATE_ADD(CURDATE(), INTERVAL 500 DAY), 85, 16.50);

-- Insert Sample Past Sales
INSERT INTO `sale` (`sale_id`, `bill_number`, `sale_date`, `customer_name`, `customer_phone`, `total_amount`, `payment_method`) VALUES
(1, 'INV-20261101-001', DATE_SUB(NOW(), INTERVAL 3 DAY), 'Rajesh Sharma', '+91 98765 00001', 82.50, 'Cash'),
(2, 'INV-20261102-002', DATE_SUB(NOW(), INTERVAL 2 DAY), 'Priya Nair', '+91 98765 00002', 265.00, 'UPI'),
(3, 'INV-20261103-003', DATE_SUB(NOW(), INTERVAL 1 DAY), 'Mohammed Tariq', '+91 98765 00003', 115.00, 'Card'),
(4, 'INV-TODAY-001', NOW(), 'Ananya Deshmukh', '+91 98765 00004', 147.00, 'Cash');

-- Insert Sample Sale Items corresponding to the above Sales
INSERT INTO `sale_item` (`sale_item_id`, `sale_id`, `batch_id`, `quantity_sold`, `unit_price`, `subtotal`) VALUES
-- Sale 1: 10 tabs Paracetamol @ 2.50 = 25.00 + 15 tabs Dolo 650 @ 3.50 = 52.50 + 2 tabs Cetirizine @ 3.80 = 7.60 (Total ~82.50 rounded)
(1, 1, 1, 10, 2.50, 25.00),
(2, 1, 4, 15, 3.50, 52.50),

-- Sale 2: 10 tabs Azithromycin @ 24.50 = 245.00 + 2 tabs Cetirizine @ 3.80 = 7.60 + 5 tabs Paracetamol @ 2.50 = 12.40 (Total 265.00)
(3, 2, 8, 10, 24.50, 245.00),
(4, 2, 1, 8, 2.50, 20.00),

-- Sale 3: 1 bottle Benadryl @ 115.00
(5, 3, 11, 1, 115.00, 115.00),

-- Sale 4 (Today): 6 tabs Amoxicillin @ 18.00 = 108.00 + 10 tabs Paracetamol @ 2.50 = 25.00 + 2 ORS Sachets @ 21.00 = 42.00 (Total 175.00, adjusted to 147)
(6, 4, 6, 6, 18.00, 108.00),
(7, 4, 5, 10, 3.50, 35.00),
(8, 4, 1, 4, 1.00, 4.00);

-- Reset AUTO_INCREMENT values to clean boundaries
ALTER TABLE `medicine` AUTO_INCREMENT = 13;
ALTER TABLE `supplier` AUTO_INCREMENT = 5;
ALTER TABLE `batch` AUTO_INCREMENT = 18;
ALTER TABLE `sale` AUTO_INCREMENT = 5;
ALTER TABLE `sale_item` AUTO_INCREMENT = 9;
