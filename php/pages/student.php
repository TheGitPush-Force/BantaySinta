<?php
require_once __DIR__ . '/../includes/db.php';

// front photo
if (isset($_GET['photo'])) {
    $st = db()->prepare("SELECT photo FROM face_tbl WHERE student_id = ? AND angle = 'front' LIMIT 1");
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

// student details
header('Content-Type: application/json');
$st = db()->prepare(
    'SELECT s.student_id, g.student_no, g.student_firstname, g.student_lastname, g.academic_status
     FROM student_tbl s CROSS JOIN LATERAL get_student(s.student_id) g
     WHERE s.student_no = ?'
);
$st->execute([$_GET['student_no'] ?? '']);
echo json_encode($st->fetch(PDO::FETCH_ASSOC) ?: null);