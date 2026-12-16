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

// ---------- user management (admin only, stored procedures) ----------
$isAdmin = ($_SESSION['role'] ?? '') === 'Admin';
$myUserId = (int) ($_SESSION['user_id'] ?? 0);
$csrf = $_SESSION['csrf'] ??= bin2hex(random_bytes(16));
$userRows = [];
$userMsg = null;
$userErr = null;

$flash = ['updated' => 'User updated.', 'deleted' => 'User deleted.'];
if (is_string($_GET['um'] ?? null)) {
    $userMsg = $flash[$_GET['um']] ?? null;
}

if ($isAdmin && $_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['user_action'])) {
    try {
        if (!hash_equals($csrf, (string) ($_POST['csrf'] ?? ''))) {
            throw new InvalidArgumentException('Session expired. Reload the page and try again.');
        }

        $pdo = db();
        $uid = filter_var($_POST['user_id'] ?? '', FILTER_VALIDATE_INT);
        $target = null;
        foreach ($pdo->query('SELECT * FROM get_users()')->fetchAll() as $u) {
            if ((int) $u['user_id'] === $uid) {
                $target = $u;
                break;
            }
        }
        if ($target === null) {
            throw new InvalidArgumentException('User not found.');
        }
        $isSelf = (int) $target['user_id'] === $myUserId;

        if ($_POST['user_action'] === 'update') {
            $first = trim($_POST['first_name'] ?? '');
            $last  = trim($_POST['last_name'] ?? '');
            $role  = $isSelf ? $target['role_name'] : ($_POST['role'] ?? '');   // you can't change your own role

            if ($first === '' || $last === '' || mb_strlen($first) > 50 || mb_strlen($last) > 50) {
                throw new InvalidArgumentException('First and last name are required (max 50 characters each).');
            }
            if (!in_array($role, ['Admin', 'Guard'], true)) {
                throw new InvalidArgumentException('Choose a role.');
            }

            $st = $pdo->prepare(
                'CALL sp_update_user(CAST(? AS INT), CAST(? AS VARCHAR), CAST(? AS VARCHAR), CAST(? AS VARCHAR))' //STORED PROCEDURE OF ROLE AND NAME UPDATE
            );
            $st->execute([$uid, $first, $last, $role]);
            header('Location: dashboard.php?um=updated#users');
            exit;
        }

        if ($_POST['user_action'] === 'delete') {
            if ($target['role_name'] === 'Admin') {
                throw new InvalidArgumentException('Admin accounts cannot be deleted.');
            }
            if ($isSelf) {
                throw new InvalidArgumentException('You cannot delete your own account.');
            }

            $st = $pdo->prepare('CALL sp_delete_user(CAST(? AS INT))'); //STORED PROCEDURE OF DELETE USER
            $st->execute([$uid]);
            header('Location: dashboard.php?um=deleted#users');
            exit;
        }

        throw new InvalidArgumentException('Unknown action.');
    } catch (InvalidArgumentException $e) {
        $userErr = $e->getMessage();
    } catch (PDOException $e) {
        error_log('dashboard_users: ' . $e);
        $msg = $e->getMessage();
        if (str_contains($msg, 'has entry records')) {
            $userErr = 'This user has logged entries, so the account cannot be deleted.';
        } elseif (str_contains($msg, 'active Admin')) {
            $userErr = 'At least one active Admin account is required.';
        } elseif (str_contains($msg, 'not found')) {
            $userErr = 'User not found.';
        } else {
            $userErr = 'Could not save the change. Check the database connection.';
        }
    }
}

if ($isAdmin) {
    try {
        $userRows = db()->query('SELECT * FROM get_users()')->fetchAll();
    } catch (Throwable $e) {
        error_log('dashboard_users: ' . $e);
        $userErr = $userErr ?? 'Could not load the user list.';
    }
}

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
    <link rel="icon" type="image/x-icon" href="../../public/assets/puplogotitle.png">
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

                <div class="border-bottom border-secondary border-1">
                    <h3><strong>Dashboard</strong></h3>
                </div>

                <!-- Dashboard Template -->
                <div class="col-12 bg-grey p-3 rounded rounded-3 mt-3 shadow shadow-1 mb-4">
                    <h4><strong>Camera Status</strong></h4><br>

                    <div class="d-flex ms-3">

                        <img id="cam1Icon" src="../../public/assets/offline.png" class="rounded-circle me-4"
                            style="width: 30px; height: 30px; object-fit: cover;">
                        <h5><strong>Camera 1:</strong> <span id="cam1Status">Checking...</span></h5>
                    </div>

                    <div class="d-flex ms-3 mt-2 ">
                        <img src="../../public/assets/offline.png" class="rounded-circle me-4"
                            style="width: 30px; height: 30px; object-fit: cover;">
                        <h5><strong>Camera 2:</strong> Not set up</h5>
                    </div>

                </div>

                <div class="border-bottom border-secondary border-1 mb-3">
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

                <?php if ($isAdmin): ?>
                    <!-- User management (admin only) -->
                    <div id="users" class="border-bottom border-secondary border-1 mb-3">
                        <h3><strong>Users</strong></h3>
                    </div>

                    <?php if ($userMsg !== null): ?>
                        <div class="alert alert-success py-2" role="alert">
                            <?= htmlspecialchars($userMsg, ENT_QUOTES, 'UTF-8') ?></div>
                    <?php endif; ?>
                    <?php if ($userErr !== null): ?>
                        <div class="alert alert-danger py-2" role="alert">
                            <?= htmlspecialchars($userErr, ENT_QUOTES, 'UTF-8') ?></div>
                    <?php endif; ?>

                    <section class="bg-white rounded shadow-sm p-3 mb-5">
                        <div class="table-responsive">
                            <table class="table table-sm align-middle mb-0">
                                <thead>
                                    <tr>
                                        <th>Username</th>
                                        <th>First name</th>
                                        <th>Last name</th>
                                        <th>Role</th>
                                        <th>Status</th>
                                        <th></th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <?php foreach ($userRows as $u): ?>
                                        <?php
                                        $uid = (int) $u['user_id'];
                                        $isSelfRow = $uid === $myUserId;
                                        $isAdminRow = $u['role_name'] === 'Admin';
                                        $formId = 'uf' . $uid;
                                        ?>
                                        <tr>
                                            <td class="text-nowrap">
                                                <?= htmlspecialchars($u['username'], ENT_QUOTES, 'UTF-8') ?>
                                                <?php if ($isSelfRow): ?><span class="badge text-bg-secondary">you</span><?php endif; ?>
                                            </td>
                                            <td><input type="text" name="first_name" form="<?= $formId ?>"
                                                    class="form-control form-control-sm" maxlength="50" required
                                                    value="<?= htmlspecialchars($u['first_name'], ENT_QUOTES, 'UTF-8') ?>"></td>
                                            <td><input type="text" name="last_name" form="<?= $formId ?>"
                                                    class="form-control form-control-sm" maxlength="50" required
                                                    value="<?= htmlspecialchars($u['last_name'], ENT_QUOTES, 'UTF-8') ?>"></td>
                                            <td>
                                                <select name="role" form="<?= $formId ?>" class="form-select form-select-sm"
                                                    <?= $isSelfRow ? 'disabled title="You cannot change your own role"' : '' ?>>
                                                    <?php foreach (['Guard', 'Admin'] as $r): ?>
                                                        <option value="<?= $r ?>" <?= $u['role_name'] === $r ? 'selected' : '' ?>><?= $r ?></option>
                                                    <?php endforeach; ?>
                                                </select>
                                            </td>
                                            <td>
                                                <?php if ($u['is_active']): ?>
                                                    <span class="badge text-bg-success">Active</span>
                                                <?php else: ?>
                                                    <span class="badge text-bg-secondary">Inactive</span>
                                                <?php endif; ?>
                                            </td>
                                            <td class="text-nowrap">
                                                <form id="<?= $formId ?>" method="post" action="dashboard.php#users" class="d-flex gap-1">
                                                    <input type="hidden" name="csrf" value="<?= htmlspecialchars($csrf, ENT_QUOTES, 'UTF-8') ?>">
                                                    <input type="hidden" name="user_id" value="<?= $uid ?>">
                                                    <button type="submit" name="user_action" value="update"
                                                        class="btn btn-sm btn-warning">Save</button>
                                                    <?php if (!$isAdminRow): ?>
                                                        <button type="submit" name="user_action" value="delete"
                                                            class="btn btn-sm btn-outline-danger"
                                                            formnovalidate
                                                            onclick="return confirm('Delete user <?= htmlspecialchars($u['username'], ENT_QUOTES, 'UTF-8') ?>? This cannot be undone.');">Delete</button>
                                                    <?php endif; ?>
                                                </form>
                                            </td>
                                        </tr>
                                    <?php endforeach; ?>
                                    <?php if (!$userRows): ?>
                                        <tr>
                                            <td colspan="6" class="text-secondary">No users found.</td>
                                        </tr>
                                    <?php endif; ?>
                                </tbody>
                            </table>
                        </div>
                    </section>
                <?php endif; ?>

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
            const statusEl = document.getElementById('cam' + num + 'Status');
            const iconEl = document.getElementById('cam' + num + 'Icon');
            if (statusEl) statusEl.textContent = text;
            if (iconEl) iconEl.src = '../../public/assets/' + (online ? 'online.png' : 'offline.png');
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
                // camera status
                try {
                    const d = await (await fetch(API + '/api/status', {
                        signal: AbortSignal.timeout(3000)
                    })).json();
                    setCamera(1, !!d.cameras[1], d.cameras[1] ? 'Active' : 'Offline');
                } catch (err) {
                    setCamera(1, false, 'Server offline');
                }

                // history (auto-refresh only on page 1, so new entries don't pull you off the page you're reading)
                try {
                    if (currentCursor === null) await loadHistory();
                } catch (err) {
                    console.error('history failed', err);
                }
            } finally {
                setTimeout(poll, 2000);
            }
        }
        poll();
    </script>
</body>

</html>