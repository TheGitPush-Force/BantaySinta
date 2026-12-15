<?php
require_once __DIR__ . '/../includes/db.php';

$today = date('Y-m-d');
$fromInput = $_GET['from'] ?? $today;
$toInput = $_GET['to'] ?? $today;
$isValidDate = static function ($value): bool {
    if (!is_string($value)) {
        return false;
    }
    $date = DateTimeImmutable::createFromFormat('!Y-m-d', $value);
    return $date !== false && $date->format('Y-m-d') === $value;
};

$reportError = null;
$from = $isValidDate($fromInput) ? $fromInput : $today;
$to = $isValidDate($toInput) ? $toInput : $today;
if (!$isValidDate($fromInput) || !$isValidDate($toInput)) {
    $reportError = 'Choose valid start and end dates.';
} elseif ($from > $to) {
    $from = $today;
    $to = $today;
    $reportError = 'The start date must be on or before the end date.';
}

$authorizationOptions = ['', 'Authorized', 'Denied'];
$verificationOptions = ['', 'Verified', 'Not Verified'];
$authorizationFilter = $_GET['authorization'] ?? '';
$verificationFilter = $_GET['verification'] ?? '';
if (!is_string($authorizationFilter) || !in_array($authorizationFilter, $authorizationOptions, true)) {
    $authorizationFilter = '';
}
if (!is_string($verificationFilter) || !in_array($verificationFilter, $verificationOptions, true)) {
    $verificationFilter = '';
}

$dailyRows = [];
$programRows = [];
$peakHours = [];
$entryRows = [];
$programFilter = '';
$totalEntries = 0;
$authorizedEntries = 0;
$deniedEntries = 0;
$unknownEntries = 0;
$deniedPercent = 0;
$maxHourTotal = 0;

try {
    $pdo = db();
    $programs = $pdo->query('SELECT program_code FROM get_programs()')->fetchAll(PDO::FETCH_COLUMN);
    $requestedProgram = $_GET['program'] ?? '';
    if (is_string($requestedProgram) && in_array($requestedProgram, $programs, true)) {
        $programFilter = $requestedProgram;
    }

    $st = $pdo->prepare('SELECT * FROM report_daily(CAST(? AS DATE), CAST(? AS DATE))');
    $st->execute([$from, $to]);
    $dailyRows = $st->fetchAll();

    $st = $pdo->prepare('SELECT * FROM report_by_program(CAST(? AS DATE), CAST(? AS DATE))');
    $st->execute([$from, $to]);
    $programRows = $st->fetchAll();

    $st = $pdo->prepare('SELECT * FROM report_peak_hours(CAST(? AS DATE), CAST(? AS DATE))');
    $st->execute([$from, $to]);
    $peakHours = $st->fetchAll();

    $st = $pdo->prepare(
        'SELECT * FROM search_entries(
            CAST(? AS DATE), CAST(? AS DATE), CAST(? AS VARCHAR),
            CAST(? AS VARCHAR), CAST(? AS VARCHAR), CAST(? AS INT), CAST(? AS INT)
        )'
    );
    $st->execute([
        $from,
        $to,
        $authorizationFilter ?: null,
        $verificationFilter ?: null,
        $programFilter ?: null,
        100,
        0,
    ]);
    $entryRows = $st->fetchAll();

    foreach ($dailyRows as $row) {
        $totalEntries += (int) $row['total'];
        $authorizedEntries += (int) $row['authorized'];
        $deniedEntries += (int) $row['denied'];
        $unknownEntries += (int) $row['unknown'];
    }
    $deniedPercent = $totalEntries > 0 ? round(100 * $deniedEntries / $totalEntries, 2) : 0;
    foreach ($peakHours as $row) {
        $maxHourTotal = max($maxHourTotal, (int) $row['total_entries']);
    }
} catch (Throwable $e) {
    error_log('dashboard_reports: ' . $e);
    $reportError = 'Could not load dashboard reports. Check the database connection and report functions.';
}
?>
<!doctype html>
<html lang="en">

<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Dashboard</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.9/dist/css/bootstrap.min.css" rel="stylesheet"
        integrity="sha384-yEPZ7jP9S0QKiUQ0m3jjsO4ProIW7wvR9gXkI7JOGa2XVsw53Yke2bsdkBbjmmiX" crossorigin="anonymous">
    <link rel="stylesheet" href="../../public/css/style.css">
</head>

<body>
    <!-- navbar -->
    <nav class="navbar bg-pup p-4 shadow">
        <div class="container-fluid">
            <h4 class="text-white"><strong>BantaySinta</strong></h4>
            <span id="timestamp" class="text-white"></span>
        </div>
    </nav>

    <div class="container-fluid">
        <div class="row">
            <div class="col-lg-8 col-md-6 col-12 rounded p-4" style="height: 90vh; overflow-y: auto;">

                <div class="border-bottom border-secondary border-2">
                    <h3><strong>Dashboard</strong></h3>
                </div>

                <!-- Dashboard Template -->
                <div class="col-12 bg-grey p-3 rounded rounded-3 mt-3 shadow shadow-1 mb-4">
                    <h4><strong>Camera Status</strong></h4><br>

                    <div class="d-flex ms-3">
<<<<<<< HEAD
                        <img id="cam1Icon" src="../../public/assets/offline.png" class="rounded-circle me-4" style="width: 30px; height: 30px; object-fit: cover;">
                        <h5><strong>Camera 1:</strong> <span id="cam1Status">Checking...</span></h5>
                    </div>

                    <div class="d-flex ms-3 mt-2 ">
                        <img id="cam2Icon" src="../../public/assets/offline.png" class="rounded-circle me-4" style="width: 30px; height: 30px; object-fit: cover;">
                        <h5><strong>Camera 2:</strong> <span id="cam2Status">Checking...</span></h5>
=======
                        <img src="../../public/assets/online.png" class="rounded-circle me-4"
                            style="width: 30px; height: 30px; object-fit: cover;">
                        <h5><strong>Camera 1:</strong> <span id="camStatus">Checking...</span></h5>
                    </div>

                    <div class="d-flex ms-3 mt-2 ">
                        <img src="../../public/assets/offline.png" class="rounded-circle me-4"
                            style="width: 30px; height: 30px; object-fit: cover;">
                        <h5><strong>Camera 2:</strong> Not set up</h5>
>>>>>>> eb63dfa (Added data retrieval)
                    </div>

                </div>

                <div class="mb-3">
                    <h3><strong>Summary Report</strong></h3>
                </div>

                

                <?php if ($reportError !== null): ?>
                    <div class="alert alert-danger py-2" role="alert">
                        <?= htmlspecialchars($reportError, ENT_QUOTES, 'UTF-8') ?></div>
                <?php endif; ?>

                <div class="row g-2 mb-3 shadow-sm">
                    <div class="col-6 col-xl-3">
                        <div class="bg-white border-start border-4 border-dark rounded p-3 h-100">
                            <div class="small text-secondary">Entries</div><strong
                                class="fs-4"><?= number_format($totalEntries) ?></strong>
                        </div>
                    </div>
                    <div class="col-6 col-xl-3">
                        <div class="bg-white border-start border-4 border-success rounded p-3 h-100">
                            <div class="small text-secondary">Authorized</div><strong
                                class="fs-4"><?= number_format($authorizedEntries) ?></strong>
                        </div>
                    </div>
                    <div class="col-6 col-xl-3">
                        <div class="bg-white border-start border-4 border-danger rounded p-3 h-100">
                            <div class="small text-secondary">Denied</div><strong
                                class="fs-4"><?= number_format($deniedEntries) ?></strong>
                        </div>
                    </div>
                    <div class="col-6 col-xl-3">
                        <div class="bg-white border-start border-4 border-secondary rounded p-3 h-100">
                            <div class="small text-secondary">Unknown / no decision</div><strong
                                class="fs-4"><?= number_format($unknownEntries) ?></strong>
                            <div class="small text-secondary">Denied rate: <?= number_format($deniedPercent, 2) ?>%
                            </div>
                        </div>
                    </div>
                </div>

                <form method="get" class="row g-2 align-items-end mt-2 mb-3">
                    <div class="col-6 col-md-4 col-xl-2">
                        <label for="fromDate" class="form-label">From</label>
                        <input type="date" class="form-control" id="fromDate" name="from"
                            value="<?= htmlspecialchars($from, ENT_QUOTES, 'UTF-8') ?>" required>
                    </div>
                    <div class="col-6 col-md-4 col-xl-2">
                        <label for="toDate" class="form-label">To</label>
                        <input type="date" class="form-control" id="toDate" name="to"
                            value="<?= htmlspecialchars($to, ENT_QUOTES, 'UTF-8') ?>" required>
                    </div>
                    <div class="col-6 col-md-4 col-xl-2">
                        <label for="authorization" class="form-label">Access</label>
                        <select class="form-select" id="authorization" name="authorization">
                            <option value="">All</option>
                            <?php foreach (array_slice($authorizationOptions, 1) as $option): ?>
                                <option value="<?= htmlspecialchars($option, ENT_QUOTES, 'UTF-8') ?>"
                                    <?= $authorizationFilter === $option ? 'selected' : '' ?>>
                                    <?= htmlspecialchars($option, ENT_QUOTES, 'UTF-8') ?></option>
                            <?php endforeach; ?>
                        </select>
                    </div>
                    <div class="col-6 col-md-4 col-xl-2">
                        <label for="verification" class="form-label">Verification</label>
                        <select class="form-select" id="verification" name="verification">
                            <option value="">All</option>
                            <?php foreach (array_slice($verificationOptions, 1) as $option): ?>
                                <option value="<?= htmlspecialchars($option, ENT_QUOTES, 'UTF-8') ?>"
                                    <?= $verificationFilter === $option ? 'selected' : '' ?>>
                                    <?= htmlspecialchars($option, ENT_QUOTES, 'UTF-8') ?></option>
                            <?php endforeach; ?>
                        </select>
                    </div>
                    <div class="col-6 col-md-4 col-xl-2">
                        <label for="program" class="form-label">Program</label>
                        <select class="form-select" id="program" name="program">
                            <option value="">All</option>
                            <?php foreach ($programs ?? [] as $code): ?>
                                <option value="<?= htmlspecialchars($code, ENT_QUOTES, 'UTF-8') ?>"
                                    <?= $programFilter === $code ? 'selected' : '' ?>>
                                    <?= htmlspecialchars($code, ENT_QUOTES, 'UTF-8') ?></option>
                            <?php endforeach; ?>
                        </select>
                    </div>
                    <div class="col-6 col-md-4 col-xl-2 d-grid">
                        <button class="btn btn-warning" type="submit">Apply</button>
                    </div>
                </form>


                <div class="row g-3 mt-1">
                    <div class="col-xl-6">
                        <section class="bg-white rounded shadow-sm p-3 h-100">
                            <h5 class="mb-2">Entries by program</h5>
                            <div class="table-responsive">
                                <table class="table table-sm mb-0">
                                    <thead>
                                        <tr>
                                            <th>Program</th>
                                            <th>Entries</th>
                                            <th>Students</th>
                                        </tr>
                                    </thead>
                                    <tbody>
                                        <?php foreach ($programRows as $row): ?>
                                            <tr>
                                                <td><?= htmlspecialchars($row['program_code'], ENT_QUOTES, 'UTF-8') ?></td>
                                                <td><?= number_format((int) $row['total_entries']) ?></td>
                                                <td><?= number_format((int) $row['unique_students']) ?></td>
                                            </tr>
                                        <?php endforeach; ?>
                                        <?php if (!$programRows): ?>
                                            <tr>
                                                <td colspan="3" class="text-secondary">No report data.</td>
                                            </tr><?php endif; ?>
                                    </tbody>
                                </table>
                            </div>
                        </section>
                    </div>
                    <div class="col-xl-6">
                        <section class="bg-white rounded shadow-sm p-3 h-100">
                            <h5 class="mb-2">Entries by hour</h5>
                            <?php foreach ($peakHours as $row): ?>
                                <?php $barWidth = $maxHourTotal > 0 ? (int) round(100 * (int) $row['total_entries'] / $maxHourTotal) : 0; ?>
                                <div class="d-flex align-items-center gap-2 mb-2">
                                    <span class="small text-secondary"
                                        style="width: 3.5rem"><?= sprintf('%02d:00', (int) $row['hour_of_day']) ?></span>
                                    <div class="progress flex-grow-1" role="img"
                                        aria-label="<?= (int) $row['total_entries'] ?> entries">
                                        <div class="progress-bar bg-pup" style="width: <?= $barWidth ?>%"></div>
                                    </div>
                                    <span class="small"
                                        style="width: 2rem; text-align: right"><?= number_format((int) $row['total_entries']) ?></span>
                                </div>
                            <?php endforeach; ?>
                            <?php if (!$peakHours): ?>
                                <p class="text-secondary mb-0">No entry activity for this date range.</p><?php endif; ?>
                        </section>
                    </div>
                </div>

                <section class="bg-white rounded shadow-sm p-3 mt-3 mb-5">
                    <h5 class="mb-2">Filtered entries <span class="small text-secondary">(up to 100)</span></h5>
                    <div class="table-responsive">
                        <table class="table table-sm table-hover align-middle mb-0">
                            <thead>
                                <tr>
                                    <th>Time</th>
                                    <th>Student</th>
                                    <th>Program</th>
                                    <th>Verification</th>
                                    <th>Access</th>
                                    <th>Camera</th>
                                </tr>
                            </thead>
                            <tbody>
                                <?php foreach ($entryRows as $row): ?>
                                    <tr>
                                        <td class="text-nowrap">
                                            <?= htmlspecialchars($row['entry_datetime'], ENT_QUOTES, 'UTF-8') ?></td>
                                        <td><?= htmlspecialchars($row['full_name'] . ($row['student_no'] ? ' (' . $row['student_no'] . ')' : ''), ENT_QUOTES, 'UTF-8') ?>
                                        </td>
                                        <td><?= htmlspecialchars($row['program_code'] ?? '-', ENT_QUOTES, 'UTF-8') ?></td>
                                        <td><?= htmlspecialchars($row['verification'], ENT_QUOTES, 'UTF-8') ?></td>
                                        <td><?= htmlspecialchars($row['authorization_status'] ?? 'No decision', ENT_QUOTES, 'UTF-8') ?>
                                        </td>
                                        <td><?= htmlspecialchars($row['camera'] ?? '-', ENT_QUOTES, 'UTF-8') ?></td>
                                    </tr>
                                <?php endforeach; ?>
                                <?php if (!$entryRows): ?>
                                    <tr>
                                        <td colspan="6" class="text-secondary">No entries match these filters.</td>
                                    </tr><?php endif; ?>
                            </tbody>
                        </table>
                    </div>
                </section>

            </div>

            <div class="col-lg-4 col-md-6 col-12">
                <section class="mt-4 shadow-sm p-1 d-flex flex-column bg-grey rounded rounded-3"
                    style="height:85vh; overflow:hidden;">
                    <header class="d-flex align-items-center mb-1 justify-content-between p-1">
                        <h3 class="my-2 ms-3"><strong>History</strong></h3>
                    </header>
                    <div id="history" class="flex-column p-2" style="overflow-y:auto; flex:1;">
                        <div class="p-2 text-center text-secondary">Loading entries...</div>
                    </div>
                    <footer class="d-flex justify-content-between align-items-center p-2">
                        <button id="newerBtn" class="btn btn-sm btn-outline-secondary" disabled>&laquo; Newer</button>
                        <span id="pageLabel" class="small text-muted">Page 1</span>
                        <button id="olderBtn" class="btn btn-sm btn-outline-secondary" disabled>Older &raquo;</button>
                    </footer>
                </section>
            </div>
            <!-- <div class="col-lg-4 col-md-6 col-12 bg-grey">
                <h3 class="text-black p-2 mt-3 ms-2"><strong>History</strong></h3>
                <div class="col-12 bg-grey p-4 ps-4 rounded rounded-3" style="height: 85vh; overflow-y: auto;">
                    <div id="history"></div>

                </div>

            </div> -->
        </div>



        <div class="position-fixed bottom-0 start-0 m-1 rounded rounded-5 d-flex align-items-center">
            <?php include __DIR__ . '/../includes/notify.php'; ?>
            <a href="servercam.php"
                class="btn btn-warning rounded rounded-4 shadow d-flex align-items-center justify-content-center"
                style="width: 125px; height: 45px; z-index: 1050;">
                <div class="p">Monitor View</div>
            </a>
            <?php include __DIR__ . '/../includes/register_button.php'; ?>
        </div>

    </div>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.9/dist/js/bootstrap.bundle.min.js"
        integrity="sha384-WyOxWvTyr1QaMPfiPJSv76iReVthorl5uWlFtZPyK0IEB0hGzo9y5Bp9mYanr8Bu"
        crossorigin="anonymous"></script>
    <script>
        var timestamp = document.getElementById('timestamp');

        function clock() {
            timestamp.textContent = new Date().toString();
        }

        setInterval(clock, 1000);

        const API = 'http://localhost:5000';
        const historyBox = document.getElementById('history');
        let latest = null;

        function setCamera(num, online, text) {
            document.getElementById('cam' + num + 'Status').textContent = text;
            document.getElementById('cam' + num + 'Icon').src =
                '../../public/assets/' + (online ? 'online.png' : 'offline.png');
        }

        function makeCard(e) {
            const unknown = !e.student_id;
            const card = document.createElement('div');
            card.className = 'col-12 bg-white rounded p-2 shadow mb-4 d-flex' +
                (unknown ? ' border border-danger border-2' : '');

            const img = document.createElement('img');
            img.src = unknown ? 'student.php?snapshot=' + e.entry_id : 'student.php?photo=' + e.student_id;
            img.onerror = () => { img.onerror = null; img.src = '../../public/assets/offline.png'; };
            img.alt = 'profile';
            img.className = 'rounded-circle me-2 mt-1';
            img.style.cssText = 'width:50px;height:50px;object-fit:cover';

            const lines = unknown
                ? ['Unidentified person', 'Not verified - ' + e.time_label]
                : [e.full_name, e.student_no, e.academic_status, e.authorization_status + ' - ' + e.time_label];
            const info = document.createElement('div');
            lines.forEach((text, i) => {
                const el = document.createElement(i === 0 ? 'h5' : 'h6');
                el.className = 'ps-2';
                el.textContent = text;
                info.appendChild(el);
            });

            card.append(img, info);
            return card;
        }

        // ---- history pagination (5 per page, keyset cursor) ----
        const newerBtn = document.getElementById('newerBtn');
        const olderBtn = document.getElementById('olderBtn');
        const pageLabel = document.getElementById('pageLabel');

        let currentCursor = null; // null = newest page
        let cursorStack = [];     // cursors of the pages we came from (for "Newer")
        let nextCursor = null;

        async function loadHistory(force = false) {
            const url = new URL('student.php', location.href);
            url.searchParams.set('history', 1);
            if (currentCursor) {
                url.searchParams.set('before_time', currentCursor.time);
                url.searchParams.set('before_id', currentCursor.id);
            }
            const data = await (await fetch(url)).json();

            const newest = data.rows[0]?.entry_id ?? 0;
            if (force || newest !== latest) {
                if (data.rows.length) {
                    historyBox.replaceChildren(...data.rows.map(makeCard));
                } else {
                    historyBox.innerHTML = '<div class="p-2 text-center text-secondary">No entries yet</div>';
                }
                latest = newest;
            }
            nextCursor = data.next_cursor;
            olderBtn.disabled = !nextCursor;
            newerBtn.disabled = cursorStack.length === 0;
            pageLabel.textContent = 'Page ' + (cursorStack.length + 1);
        }

        olderBtn.onclick = () => {
            cursorStack.push(currentCursor);
            currentCursor = nextCursor;
            loadHistory(true).catch(err => console.error('history failed', err));
        };
        newerBtn.onclick = () => {
            currentCursor = cursorStack.pop() ?? null;
            loadHistory(true).catch(err => console.error('history failed', err));
        };

        async function poll() {
            try {
                const d = await (await fetch(API + '/api/status', {
                    signal: AbortSignal.timeout(3000)
                })).json();
                [1, 2].forEach(n => setCamera(n, d.cameras[n], d.cameras[n] ? 'Active' : 'Offline'));
            } catch {
                [1, 2].forEach(n => setCamera(n, false, 'Server offline'));
            }
            try {
                // auto-refresh only on page 1, so new entries don't pull you off the page you're reading
                if (currentCursor === null) await loadHistory();
            } catch (err) {
                console.error('history failed', err);
            }
            setTimeout(poll, 2000);
        }
        poll();
    </script>
</body>

</html>