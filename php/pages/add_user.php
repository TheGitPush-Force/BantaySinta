<?php
require_once __DIR__ . '/../includes/db.php';

if (($_SESSION['role'] ?? '') !== 'Admin') {
    http_response_code(403);
    exit('Admins only. <a href="dashboard.php">Back to dashboard</a>');
}

$error = null;
$success = null;

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $username = trim($_POST['username'] ?? '');
    $password = $_POST['password'] ?? '';
    $first    = trim($_POST['firstname'] ?? '');
    $last     = trim($_POST['lastname'] ?? '');
    $role     = $_POST['role'] ?? '';

    if ($username === '' || $first === '' || $last === '') {
        $error = 'Fill in all the fields.';
    } elseif (strlen($password) < 8) {
        $error = 'Password must be at least 8 characters.';
    } elseif (!in_array($role, ['Admin', 'Guard'], true)) {
        $error = 'Choose a role.';
    } else {
        try {
            $st = db()->prepare('CALL sp_add_user(?, ?, ?, ?, ?)');
            $st->execute([$username, password_hash($password, PASSWORD_DEFAULT), $first, $last, $role]);
            $success = "User $username created.";
        } catch (PDOException $e) {
            error_log('add_user: ' . $e->getMessage());
            $error = str_contains($e->getMessage(), 'already taken')
                ? 'That username is already taken.'
                : 'Could not create the user.';
        }
    }
}
?>
<!DOCTYPE html>
<html lang="en">

<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>BantaySinta | Add User</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.9/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="../../public/css/style.css">
</head>

<body>
    <nav class="navbar bg-pup p-4 shadow">
        <div class="container-fluid">
            <h4 class="text-white"><strong>BantaySinta</strong></h4>
            <a href="dashboard.php" class="btn btn-warning">Dashboard</a>
        </div>
    </nav>

    <div class="container mt-4" style="max-width: 500px;">
        <h3><strong>Add User</strong></h3>

        <?php if ($error): ?>
            <div class="alert alert-danger"><?= htmlspecialchars($error) ?></div>
        <?php endif; ?>
        <?php if ($success): ?>
            <div class="alert alert-success"><?= htmlspecialchars($success) ?></div>
        <?php endif; ?>

        <form method="POST" class="bg-grey p-4 rounded rounded-3 shadow">
            <input type="text" name="firstname" class="form-control mb-3" placeholder="First name" maxlength="50" required>
            <input type="text" name="lastname" class="form-control mb-3" placeholder="Last name" maxlength="50" required>
            <input type="text" name="username" class="form-control mb-3" placeholder="Username" maxlength="50" required>
            <input type="password" name="password" class="form-control mb-3" placeholder="Password (8+ characters)" minlength="8" autocomplete="new-password" required>
            <select name="role" class="form-select mb-3" required>
                <option value="Guard">Guard</option>
                <option value="Admin">Admin</option>
            </select>
            <button type="submit" class="btn btn-warning w-100">Create User</button>
        </form>
    </div>
</body>

</html>