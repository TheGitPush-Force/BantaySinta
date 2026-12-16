<?php
require_once __DIR__ . '/../includes/db.php';

// admin only (the page itself, not just the database)
$role = $_SESSION['role'] ?? '';
if ($role === '') {
    header('Location: login.php');
    exit;
}
if ($role !== 'Admin') {
    http_response_code(403);
    if ($_SERVER['REQUEST_METHOD'] === 'POST') {
        header('Content-Type: application/json');
        exit(json_encode(['ok' => false, 'error' => 'Admins only.']));
    }
    exit('Admins only. <a href="dashboard.php">Back to dashboard</a>');
}

$api = 'http://localhost:5000';      // Python server: camera + face encoding only
const STORE_PICTURE = true;          // false = keep only the embedding, no photo file
const PHOTO_DIR = __DIR__ . '/../../storage/face_photos/';   // face_tbl.photo stores just the file name
const ANGLES = ['front', 'left', 'right'];

function json_out(array $data, int $code = 200): never
{
    http_response_code($code);
    echo json_encode($data);
    exit;
}

/** send one photo to the Python server, get its face embedding (128 numbers) back */
function encode_via_python(string $api, string $path): array
{
    $ch = curl_init($api . '/api/encode');
    curl_setopt_array($ch, [
        CURLOPT_POST           => true,
        CURLOPT_POSTFIELDS     => ['photo' => new CURLFile($path, 'image/jpeg', 'photo.jpg')],
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_TIMEOUT        => 60,
    ]);
    $body = curl_exec($ch);
    curl_close($ch);

    if ($body === false) {
        return [null, 'Could not reach the face server. Check that server.py is running.', false];
    }
    $d = json_decode($body, true);
    if (!is_array($d)) {
        return [null, 'The face server sent an unexpected reply.', false];
    }
    if (empty($d['ok'])) {                       // e.g. no face / 2 faces in the photo
        return [null, $d['error'] ?? 'Face check failed.', true];
    }
    $emb = $d['embedding'] ?? null;
    if (!is_array($emb) || count($emb) !== 128) {
        return [null, 'The face server returned a bad embedding.', false];
    }
    return [array_map('floatval', $emb), null, false];
}

function handle_register(string $api): void
{
    // ---------- student fields ----------
    $no          = trim($_POST['student_no'] ?? '');
    $first       = trim($_POST['firstname'] ?? '');
    $last        = trim($_POST['lastname'] ?? '');
    $programCode = trim($_POST['program_code'] ?? '');
    $dateStr     = $_POST['enrollment_date'] ?? '';

    if ($no === '' || mb_strlen($no) > 20) {
        json_out(['ok' => false, 'error' => 'Student number is required (max 20 characters).'], 400);
    }
    if ($first === '' || $last === '' || mb_strlen($first) > 50 || mb_strlen($last) > 50) {
        json_out(['ok' => false, 'error' => 'First and last name are required (max 50 characters each).'], 400);
    }
    if ($programCode === '') {
        json_out(['ok' => false, 'error' => 'Choose a program.'], 400);
    }
    $d = DateTime::createFromFormat('!Y-m-d', $dateStr);
    if (!$d || $d->format('Y-m-d') !== $dateStr) {
        json_out(['ok' => false, 'error' => 'The enrollment date is not valid.'], 400);
    }

    $pdo = db();

    // cheap check first, so nobody waits for face encoding just to hit a duplicate
    $st = $pdo->prepare('SELECT 1 FROM get_student_by_no(?)');
    $st->execute([$no]);
    if ($st->fetchColumn()) {
        json_out(['ok' => false, 'error' => "Student number $no is already registered."], 409);
    }

    // ---------- photos -> embeddings ----------
    $faces = [];                                  // angle => [embedding, jpeg]
    foreach (ANGLES as $angle) {
        $f = $_FILES["photo_$angle"] ?? null;
        if (!$f || $f['error'] !== UPLOAD_ERR_OK || !is_uploaded_file($f['tmp_name'])) {
            json_out(['ok' => false, 'error' => "The $angle photo is missing.", 'angle' => $angle], 400);
        }
        $info = @getimagesize($f['tmp_name']);
        if (!$info || $info['mime'] !== 'image/jpeg' || $f['size'] > 5 * 1024 * 1024) {
            json_out(['ok' => false, 'error' => "The $angle photo is not a valid JPEG.", 'angle' => $angle], 400);
        }

        [$emb, $err, $photoProblem] = encode_via_python($api, $f['tmp_name']);
        if ($emb === null) {
            if ($photoProblem) {
                json_out(['ok' => false, 'error' => ucfirst($angle) . " photo: $err. Retake it.", 'angle' => $angle], 422);
            }
            json_out(['ok' => false, 'error' => $err], 502);
        }
        $faces[$angle] = [$emb, file_get_contents($f['tmp_name'])];
    }

    // ---------- save everything in ONE transaction, through stored procedures ----------
    if (STORE_PICTURE && !is_dir(PHOTO_DIR)) {
        mkdir(PHOTO_DIR, 0777, true);
    }
    $written = [];                                // photo files, deleted again if the save fails
    $pdo->beginTransaction();
    try {
        // creates the student AND the 'Enrolled' enrollment (school year is worked out in the database)
        $st = $pdo->prepare(
            'CALL sp_register_student(
                CAST(? AS VARCHAR), CAST(? AS VARCHAR), CAST(? AS VARCHAR),
                CAST(? AS VARCHAR), CAST(? AS DATE), NULL)'
        );
        $st->execute([$no, $first, $last, $programCode, $dateStr]);
        $studentId = (int) $st->fetchColumn();    // the INOUT p_student_id

        $fs = $pdo->prepare(
            'CALL sp_add_face(
                CAST(? AS INT), CAST(? AS DOUBLE PRECISION[]),
                CAST(? AS VARCHAR), CAST(? AS VARCHAR), NULL)'
        );
        foreach ($faces as $angle => [$emb, $jpeg]) {
            $fileName = null;
            if (STORE_PICTURE && $angle === 'front') {
                $fileName = $studentId . '_' . $angle . '.jpg';      // e.g. 12_front.jpg
                if (file_put_contents(PHOTO_DIR . $fileName, $jpeg) === false) {
                    throw new RuntimeException("could not save $fileName");
                }
                $written[] = PHOTO_DIR . $fileName;
            }
            // PHP array -> Postgres array text, e.g. {0.12,-0.05,...}
            $fs->execute([$studentId, '{' . trim(json_encode($emb), '[]') . '}', $angle, $fileName]);
        }

        $st = $pdo->prepare(
            'SELECT student_no, student_firstname, student_lastname, program_code, year_level, academic_status
             FROM get_student(CAST(? AS INT))'
        );
        $st->execute([$studentId]);
        $r = $st->fetch();

        $pdo->commit();
    } catch (Throwable $e) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        foreach ($written as $path) {
            @unlink($path);
        }
        // the procedures raise readable messages, match on those
        if ($e instanceof PDOException) {
            $msg = $e->getMessage();
            if (str_contains($msg, 'already exists')) {
                json_out(['ok' => false, 'error' => "Student number $no is already registered."], 409);
            }
            if (str_contains($msg, 'Unknown program')) {
                json_out(['ok' => false, 'error' => 'That program does not exist.'], 400);
            }
        }
        throw $e;
    }

    json_out(['ok' => true, 'student' => [
        'student_no'      => $r['student_no'],
        'name'            => $r['student_firstname'] . ' ' . $r['student_lastname'],
        'program_code'    => $r['program_code'],
        'year_level'      => $r['year_level'],
        'academic_status' => $r['academic_status'],
    ]]);
}

// ---------------------------------------------------------
// the form posts back to this same file
// ---------------------------------------------------------
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    header('Content-Type: application/json');
    ini_set('display_errors', '0');
    set_time_limit(180);                          // 3 photos can take a while on the first request
    register_shutdown_function(function () {      // a PHP fatal error becomes a readable message
        $e = error_get_last();
        if ($e && in_array($e['type'], [E_ERROR, E_PARSE, E_CORE_ERROR, E_COMPILE_ERROR], true)) {
            echo json_encode(['ok' => false, 'error' => 'PHP fatal error: ' . $e['message']]);
        }
    });
    try {
        handle_register($api);
    } catch (Throwable $e) {
        error_log('register_student: ' . $e);
        json_out(['ok' => false, 'error' => 'Registration failed. Check the PHP error log.'], 500);
    }
    exit;
}

// ---------------------------------------------------------
// page
// ---------------------------------------------------------
$programs = [];
$dbError  = null;
try {
    $programs = db()->query('SELECT program_code, program_name FROM get_programs()')->fetchAll();
} catch (Throwable $e) {
    error_log('register_student: ' . $e);
    $dbError = 'Could not load the program list. Check that PostgreSQL is running and the connection settings in db.php.';
}
?>

<!doctype html>
<html lang="en">

<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Register Student</title>
    <link rel="icon" type="image/x-icon" href="../../public/assets/puplogotitle.png">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.9/dist/css/bootstrap.min.css" rel="stylesheet"
        integrity="sha384-yEPZ7jP9S0QKiUQ0m3jjsO4ProIW7wvR9gXkI7JOGa2XVsw53Yke2bsdkBbjmmiX" crossorigin="anonymous">
    <link rel="stylesheet" href="../../public/css/style.css">
    <style>
        .slot {
            cursor: pointer;
        }

        .slot-img {
            aspect-ratio: 4 / 3;
            overflow: hidden;
            outline: 3px solid transparent;
        }

        .slot-img img {
            width: 100%;
            height: 100%;
            object-fit: cover;
        }

        .slot.active .slot-img {
            outline-color: var(--pup-gold);
        }

        .slot:focus-visible .slot-img {
            outline-color: var(--pup-maroon);
        }
    </style>
</head>

<body>
    <!-- navbar -->
    <nav class="navbar bg-pup p-4 shadow">
        <div class="container-fluid">
            <h4 class="text-white"><strong>BantaySinta</strong></h4>
            <div class="d-flex align-items-center gap-3">
                <span id="timestamp" class="text-white d-none d-md-inline"></span>
            </div>
        </div>
    </nav>

    <div class="container-fluid p-4">
        <h3 class="mb-3">Register Student</h3>

        <?php if ($dbError): ?>
            <div class="alert alert-danger" role="alert"><?= htmlspecialchars($dbError) ?></div>
        <?php endif; ?>
        <div id="alertBox" class="alert d-none" role="alert"></div>

        <div class="row g-4">

            <!-- face capture -->
            <div class="col-lg-7">
                <div class="card border-0 shadow rounded-4">
                    <div class="card-body p-5">
                        <h5 class="fw-bold text-pup mb-3">Face Photos</h5>

                        <img id="feed" class="img-fluid bg-grey p-1 rounded-3 shadow-sm" alt="Camera feed" style="width:750px;height:420px;">

                        <p id="instruction" class="fw-semibold mt-3 mb-2"></p>

                        <div class="d-grid">
                            <button type="button" id="captureBtn" class="btn btn-warning btn-lg fw-bold rounded rounded-5"></button>
                        </div>

                        <div class="row g-2 mt-3">
                            <div class="col-4">
                                <div class="slot" data-angle="front" role="button" tabindex="0">
                                    <div class="slot-img bg-grey rounded-3 d-flex align-items-center justify-content-center"></div>
                                    <div class="small fw-semibold text-center mt-1">Front</div>
                                </div>
                            </div>
                            <div class="col-4">
                                <div class="slot" data-angle="left" role="button" tabindex="0">
                                    <div class="slot-img bg-grey rounded-3 d-flex align-items-center justify-content-center"></div>
                                    <div class="small fw-semibold text-center mt-1">Left</div>
                                </div>
                            </div>
                            <div class="col-4">
                                <div class="slot" data-angle="right" role="button" tabindex="0">
                                    <div class="slot-img bg-grey rounded-3 d-flex align-items-center justify-content-center"></div>
                                    <div class="small fw-semibold text-center mt-1">Right</div>
                                </div>
                            </div>
                        </div>
                        <p class="text-secondary small mt-2 mb-0">Click a photo to retake it. Only one face should be in view.</p>
                    </div>
                </div>
            </div>

            <!-- student details -->
            <div class="col-lg-5">
                <div class="card border-0 shadow rounded-4">
                    <div class="card-body p-5">
                        <h5 class="fw-bold text-pup mb-3">Student details</h5>

                        <form id="regForm" autocomplete="off">
                            <div class="mb-3">
                                <label for="student_no" class="form-label fw-semibold">Student number</label>
                                <input type="text" class="form-control" id="student_no" name="student_no"
                                    maxlength="20" placeholder="e.g. 2023-00123-ST-0" required>
                            </div>

                            <div class="row">
                                <div class="col-6 mb-3">
                                    <label for="firstname" class="form-label fw-semibold">First name</label>
                                    <input type="text" class="form-control" id="firstname" name="firstname"
                                        maxlength="50" required>
                                </div>
                                <div class="col-6 mb-3">
                                    <label for="lastname" class="form-label fw-semibold">Last name</label>
                                    <input type="text" class="form-control" id="lastname" name="lastname"
                                        maxlength="50" required>
                                </div>
                            </div>

                            <div class="mb-3">
                                <label for="program_code" class="form-label fw-semibold">Program</label>
                                <select class="form-select" id="program_code" name="program_code" required
                                    style="border-radius: 0.65rem;">
                                    <option value="">Choose a program</option>
                                    <?php foreach ($programs as $p): ?>
                                        <option value="<?= htmlspecialchars($p['program_code']) ?>">
                                            <?= htmlspecialchars($p['program_code'] . ' - ' . $p['program_name']) ?>
                                        </option>
                                    <?php endforeach; ?>
                                </select>
                            </div>

                            <div class="row">
                                <div class="col-7 mb-3">
                                    <label for="enrollment_date" class="form-label fw-semibold">Date first enrolled</label>
                                    <input type="date" class="form-control" id="enrollment_date"
                                        name="enrollment_date" required>
                                </div>
                                <div class="col-5 mb-3">
                                    <label for="school_year" class="form-label fw-semibold">School year</label>
                                    <input type="text" class="form-control bg-light" id="school_year" readonly>
                                </div>
                            </div>
                            <p class="text-secondary small mb-4">
                                Year level is worked out from this date. For a current 3rd year, enter when they
                                first enrolled (for example 2024-08-05).
                            </p>

                            <div class="d-grid">
                                <button type="submit" id="registerBtn" class="btn btn-warning btn-lg fw-bold rounded rounded-5" disabled>
                                    Register student
                                </button>
                            </div>
                        </form>
                    </div>
                </div>
            </div>

        </div>
    </div>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.9/dist/js/bootstrap.bundle.min.js"
        integrity="sha384-WyOxWvTyr1QaMPfiPJSv76iReVthorl5uWlFtZPyK0IEB0hGzo9y5Bp9mYanr8Bu"
        crossorigin="anonymous"></script>
    <script>
        const API = '<?= $api ?>'; // camera feed + snapshots only

        // ---------- clock ----------
        const timestamp = document.getElementById('timestamp');
        setInterval(() => {
            timestamp.textContent = new Date().toString();
        }, 1000);

        // ---------- live feed ----------
        const feed = document.getElementById('feed');

        function connect() {
            feed.src = API + '/video_feed?t=' + Date.now();
        }
        feed.onerror = () => setTimeout(connect, 3000);
        connect();

        // ---------- elements ----------
        const form = document.getElementById('regForm');
        const alertBox = document.getElementById('alertBox');
        const instruction = document.getElementById('instruction');
        const captureBtn = document.getElementById('captureBtn');
        const registerBtn = document.getElementById('registerBtn');
        const dateInput = document.getElementById('enrollment_date');
        const yearInput = document.getElementById('school_year');

        function showAlert(type, msg) {
            if (!msg) {
                alertBox.className = 'alert d-none';
                return;
            }
            alertBox.className = 'alert alert-' + type;
            alertBox.textContent = msg; // textContent: never inject server text as HTML
        }

        // ---------- photos ----------
        const ANGLES = ['front', 'left', 'right'];
        const PROMPTS = {
            front: 'Look straight at the camera.',
            left: 'Turn your head slightly to your left.',
            right: 'Turn your head slightly to your right.'
        };
        const photos = {
            front: null,
            left: null,
            right: null
        }; // Blobs
        const urls = {}; // preview URLs
        let current = 'front';
        let busy = false;

        function render() {
            ANGLES.forEach(a => {
                const slot = document.querySelector('.slot[data-angle="' + a + '"]');
                const box = slot.querySelector('.slot-img');
                slot.classList.toggle('active', a === current);
                box.textContent = '';
                if (photos[a]) {
                    const img = document.createElement('img');
                    img.src = urls[a];
                    img.alt = a + ' photo';
                    box.appendChild(img);
                } else {
                    const s = document.createElement('span');
                    s.className = 'text-secondary small';
                    s.textContent = 'No photo yet';
                    box.appendChild(s);
                }
            });

            const done = ANGLES.every(a => photos[a]);
            const taken = ANGLES.filter(a => photos[a]).length;
            instruction.textContent = done ?
                'All 3 photos taken. Fill in the details and register, or click a photo to retake it.' :
                'Photo ' + (taken + 1) + ' of 3: ' + PROMPTS[current];
            captureBtn.textContent = photos[current] ? 'Retake ' + current + ' photo' : 'Take ' + current + ' photo';
            captureBtn.disabled = busy;
            registerBtn.disabled = !done || busy;
        }

        function selectAngle(a) {
            current = a;
            render();
        }
        document.querySelectorAll('.slot').forEach(slot => {
            slot.addEventListener('click', () => selectAngle(slot.dataset.angle));
            slot.addEventListener('keydown', e => {
                if (e.key === 'Enter' || e.key === ' ') {
                    e.preventDefault();
                    selectAngle(slot.dataset.angle);
                }
            });
        });

        captureBtn.addEventListener('click', async () => {
            busy = true;
            render();
            showAlert(null);
            try {
                const r = await fetch(API + '/api/snapshot?t=' + Date.now());
                if (!r.ok) {
                    throw new Error(
                        r.status === 404 ? 'server.py is running an old version (no /api/snapshot). Replace server.py and restart it.' :
                        r.status === 503 ? 'The camera is offline.' :
                        'Taking the photo failed (HTTP ' + r.status + ').');
                }
                const blob = await r.blob();
                if (urls[current]) URL.revokeObjectURL(urls[current]);
                photos[current] = blob;
                urls[current] = URL.createObjectURL(blob);
                const next = ANGLES.find(a => !photos[a]);
                if (next) current = next;
            } catch (err) {
                // fetch() network failures are TypeErrors; the errors thrown above carry their own message
                showAlert('danger', err instanceof TypeError ?
                    'Could not reach server.py at ' + API + '.' :
                    err.message);
            }
            busy = false;
            render();
        });

        function clearPhotos() {
            ANGLES.forEach(a => {
                if (urls[a]) URL.revokeObjectURL(urls[a]);
                urls[a] = null;
                photos[a] = null;
            });
            current = 'front';
        }

        // ---------- form defaults ----------
        function localToday() {
            return new Date(Date.now() - new Date().getTimezoneOffset() * 60000).toISOString().slice(0, 10);
        }

        // display only: the database works out the real school year from the date
        function updateSchoolYear() {
            const d = new Date(dateInput.value + 'T00:00:00');
            if (isNaN(d)) {
                yearInput.value = '';
                return;
            }
            const start = (d.getMonth() + 1) >= 8 ? d.getFullYear() : d.getFullYear() - 1;
            yearInput.value = start + '-' + (start + 1);
        }
        dateInput.addEventListener('input', updateSchoolYear);

        function setDefaults() {
            dateInput.value = localToday();
            updateSchoolYear();
        }

        // ---------- submit (posts back to this PHP file) ----------
        form.addEventListener('submit', async e => {
            e.preventDefault();
            if (!ANGLES.every(a => photos[a])) return;

            const fd = new FormData(form);
            ANGLES.forEach(a => fd.append('photo_' + a, photos[a], a + '.jpg'));

            busy = true;
            render();
            showAlert('info', 'Checking the photos and saving. This takes a few seconds...');
            let r, text, d;
            try {
                r = await fetch('register.php', {
                    method: 'POST',
                    body: fd
                });
                text = await r.text();
            } catch {
                showAlert('danger', 'The request got no response at all. Check the Apache error log (xampp\\apache\\logs\\error.log).');
                busy = false;
                render();
                return;
            }
            try {
                d = JSON.parse(text);
            } catch {
                showAlert('danger', 'register_student.php did not reply with JSON (HTTP ' + r.status + '). It sent: ' +
                    (text.trim().slice(0, 300) || '(nothing)'));
                busy = false;
                render();
                return;
            }
            if (d.ok) {
                const s = d.student;
                showAlert('success', 'Registered ' + s.name + ' (' + s.student_no + ') - ' +
                    s.program_code + ', year ' + s.year_level + ', ' + s.academic_status + '.');
                form.reset();
                clearPhotos();
                setDefaults();
            } else {
                showAlert('danger', d.error || 'Registration failed.');
                if (d.angle && photos[d.angle]) { // bad photo: ask for just that one again
                    URL.revokeObjectURL(urls[d.angle]);
                    urls[d.angle] = null;
                    photos[d.angle] = null;
                    current = d.angle;
                }
            }
            busy = false;
            render();
        });

        setDefaults();
        render();
    </script>
</body>

</html>