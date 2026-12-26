<?php
/**
 * Pharmacy Inventory & Billing Management System
 * Entry Point / Index Router
 */

require_once __DIR__ . '/config.php';
require_once __DIR__ . '/includes/functions.php';

// Redirect to primary dashboard page
redirect(BASE_URL . 'pages/dashboard.php');
