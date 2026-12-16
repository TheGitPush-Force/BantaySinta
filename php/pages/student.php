<?php
require_once __DIR__ . '/../includes/auth.php';
require_once __DIR__ . '/../includes/db.php';

// front photo
if (isset($_GET['photo'])) {
    $st = db()->prepare('SELECT get_front_photo(?)');
    $st->execute([(int) $_GET['photo']]);
    $path = __DIR__ . '/../../storage/face_photos/' . basename((string) $st->fetchColumn());
    if (!is_file($path)) {
        http_response_code(404);
        exit;
    }
    header('Content-Type: image/jpeg');
    readfile($path);
    exit;
}

// cropped face of an unknown person, by entry id (saved by python/backend/server.py)
if (isset($_GET['snapshot'])) {
    $st = db()->prepare('SELECT get_unknown_snapshot(?)');
    $st->execute([(int) $_GET['snapshot']]);
    $name = basename((string) $st->fetchColumn());
    $path = __DIR__ . '/../../storage/unknown/' . $name;
    if ($name === '' || !is_file($path)) {
        http_response_code(404);
        exit;
    }
    header('Content-Type: image/jpeg');
    header('Cache-Control: private, max-age=86400');
    readfile($path);
    exit;
}

// one page of entry history (keyset pagination, see database/pagination.sql)
function getHistoryPage(int $limit = 5, ?string $beforeTime = null, ?int $beforeId = null): array
{
    $limit = max(1, min($limit, 50));

    $st = db()->prepare(
        'SELECT * FROM get_entry_history(:lim, CAST(:bt AS timestamptz), CAST(:bid AS bigint))'
    );
    $st->bindValue(':lim', $limit + 1, PDO::PARAM_INT);   // one extra row = "is there an older page?"
    $st->bindValue(':bt', $beforeTime, $beforeTime === null ? PDO::PARAM_NULL : PDO::PARAM_STR);
    $st->bindValue(':bid', $beforeId, $beforeId === null ? PDO::PARAM_NULL : PDO::PARAM_INT);
    $st->execute();

    $rows    = $st->fetchAll(PDO::FETCH_ASSOC);
    $hasMore = count($rows) > $limit;
    $rows    = array_slice($rows, 0, $limit);
    $last    = $rows ? end($rows) : null;

    return [
        'rows'        => $rows,
        'next_cursor' => ($hasMore && $last)
            ? ['time' => $last['entry_datetime'], 'id' => (int) $last['entry_id']]
            : null,
    ];
}

if (isset($_GET['history'])) {
    header('Content-Type: application/json');
    echo json_encode(getHistoryPage(
        5,
        isset($_GET['before_time']) && $_GET['before_time'] !== '' ? (string) $_GET['before_time'] : null,
        isset($_GET['before_id']) && $_GET['before_id'] !== '' ? (int) $_GET['before_id'] : null
    ));
    exit;
}

// student details
header('Content-Type: application/json');
$st = db()->prepare('SELECT * FROM get_student_by_no(?)');
$st->execute([$_GET['student_no'] ?? '']);
echo json_encode($st->fetch(PDO::FETCH_ASSOC) ?: null);