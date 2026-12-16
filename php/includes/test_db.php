<?php
ini_set('display_errors', 1);
error_reporting(E_ALL);

require __DIR__ . '/../includes/db.php';

try {
    $pdo = db(true);
    echo '1. Connected as: ' . $pdo->query('SELECT current_user')->fetchColumn() . '<br>';
    echo '   Database: ' . $pdo->query('SELECT current_database()')->fetchColumn() . '<br>';
} catch (Throwable $e) {
    exit('1. CONNECT FAILED: ' . $e->getMessage());
}

try {
    $st = $pdo->prepare('SELECT user_id, role_name FROM get_login(?)');
    $st->execute(['admin']);   // use a real username
    echo '2. get_login: ' . json_encode($st->fetch()) . '<br>';
} catch (Throwable $e) {
    echo '2. get_login FAILED: ' . $e->getMessage() . '<br>';
}

foreach (ROLE_MAP as $app => $pg) {
    try {
        $p = connect();
        $p->exec('SET ROLE ' . $pg);
        $p->query('SELECT * FROM get_entry_history(1)')->fetchAll();
        echo "3. $pg: SET ROLE + get_entry_history OK<br>";
    } catch (Throwable $e) {
        echo "3. $pg FAILED: " . $e->getMessage() . '<br>';
    }
}