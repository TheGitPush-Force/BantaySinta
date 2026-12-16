<?php

// SERVER1, SERVER2. libpq tries them in order and keeps the first writable one.
const DB_HOST = '192.168.18.28,192.168.18.18';
const DB_PORT = '5432';
const DB_NAME = 'test';
const DB_USER = 'app_login';   // NOT postgres
const DB_PASS = 'App_New';     // must match the app_login password in the DB
const DB_TIMEOUT = 3;          // seconds per connection attempt

// session role_name => postgres role
const ROLE_MAP = [
    'Admin' => 'app_admin',
    'Guard' => 'app_guard',
];

function connect(): PDO
{
    try {
        return new PDO(
            'pgsql:host=' . DB_HOST . ';port=' . DB_PORT . ';dbname=' . DB_NAME
                . ';target_session_attrs=read-write',
            DB_USER,
            DB_PASS,
            [
                PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
                PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
                PDO::ATTR_PERSISTENT         => false,
                // pdo_pgsql sets connect_timeout from this option
                PDO::ATTR_TIMEOUT            => DB_TIMEOUT,
            ]
        );
    } catch (PDOException $e) {
        // real reason goes to the PHP error log, not to the browser
        error_log('DB connection failed: ' . $e->getMessage());
        http_response_code(503);
        header('Content-Type: application/json');
        echo json_encode(['error' => 'No writable database server available']);
        exit;
    }
}

function db(bool $anonymous = false): PDO
{
    static $pdo = null;
    static $pdoAnon = null;

    if ($anonymous) {
        return $pdoAnon ??= connect();
    }

    // $_SESSION is still readable after session_write_close()
    $dbRole = ROLE_MAP[$_SESSION['role'] ?? ''] ?? null;
    if ($dbRole === null) {
        // fetch() calls get a 401 instead of a redirect to an HTML page
        if (($_SERVER['HTTP_SEC_FETCH_MODE'] ?? 'navigate') !== 'navigate') {
            http_response_code(401);
            header('Content-Type: application/json');
            echo json_encode(['error' => 'Not logged in']);
            exit;
        }
        header('Location: login.php');
        exit;
    }

    if ($pdo === null) {
        $pdo = connect();
        $pdo->exec('SET ROLE ' . $dbRole);   // value comes from ROLE_MAP, never from user input
    }
    return $pdo;
}