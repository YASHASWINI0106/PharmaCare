<?php
/**
 * Pharmacy Inventory & Billing Management System
 * Core Configuration File
 *
 * Designed for XAMPP local environment:
 * - Default user: 'root'
 * - Default password: '' (empty string)
 * - Default port: 3306
 * - Target Database: 'pharmacy_app_db'
 */

// Prevent multiple inclusions
if (!defined('APP_CONFIG_LOADED')) {
    define('APP_CONFIG_LOADED', true);

    // Enable output buffering to prevent "headers already sent" warnings on redirects
    if (ob_get_level() === 0) {
        ob_start();
    }

    // Start PHP session if not already active
    if (session_status() === PHP_SESSION_NONE) {
        session_start();
    }

    // Application Constants
    define('APP_NAME', 'Pharmacy Inventory & Billing Management System');
    define('APP_SHORT_NAME', 'PharmaCare');
    define('APP_VERSION', '1.0.0 (DBMS Laboratory Project)');
    define('CURRENCY_SYMBOL', '₹');
    define('EXPIRY_WARNING_DAYS', 30); // Alert threshold in days

    // Database Credentials (Standard XAMPP default)
    define('DB_HOST', '127.0.0.1');
    define('DB_PORT', '3306');
    define('DB_NAME', 'pharmacy_app_db');
    define('DB_USER', 'root');
    define('DB_PASS', '');
    define('DB_CHARSET', 'utf8mb4');

    // Timezone setup (Adjust if required)
    date_default_timezone_set('Asia/Kolkata');

    // Error reporting: Show errors for development / debugging
    error_reporting(E_ALL);
    ini_set('display_errors', '1');

    // Auto-detect base URL path for links and assets
    $script_dir = str_replace('\\', '/', dirname($_SERVER['SCRIPT_NAME']));
    // Strip '/pages' or subfolder from root base
    $base_path = preg_replace('#/(pages|includes|assets.*)$#', '', $script_dir);
    if ($base_path === '/' || $base_path === '') {
        define('BASE_URL', '/');
    } else {
        define('BASE_URL', rtrim($base_path, '/') . '/');
    }
}
