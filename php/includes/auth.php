<?php
session_start(['cookie_httponly' => true, 'cookie_samesite' => 'Lax']);

$page = basename($_SERVER['SCRIPT_NAME']);

if (!in_array($page, ['login.php', 'logout.php'], true)) {
    if (empty($_SESSION['user_id'])) {
        header('Location: login.php');
        exit;
    }
    if ($page === 'register.php' && $_SESSION['role'] !== 'Admin') {
        http_response_code(403);
        exit('Admins only. <a href="dashboard.php">Back to dashboard</a>');
    }
    session_write_close();   // so dashboard polling doesn't block other requests
}