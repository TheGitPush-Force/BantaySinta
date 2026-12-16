<?php
require_once __DIR__ . '/../includes/auth.php';   // starts the session (login.php skips the checks)
require_once __DIR__ . '/../includes/db.php';

$error = null;
$username = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $username = trim($_POST['username'] ?? '');
    $password = $_POST['password'] ?? '';

    try {
        $st = db(true)->prepare('SELECT * FROM get_login(?)');
        $st->execute([$username]);
        $user = $st->fetch();

        if ($user && password_verify($password, $user['password_hash'])) {
            session_regenerate_id(true);
            $_SESSION['user_id'] = $user['user_id'];
            $_SESSION['name']    = $user['first_name'];
            $_SESSION['role']    = $user['role_name'];
            header('Location: dashboard.php');
            exit;
        }
        $error = 'Wrong username or password.';
    } catch (Throwable $e) {
        error_log('login: ' . $e);
        $error = 'Could not log in. Check the database connection.';
    }
}
?>
<!DOCTYPE html>
<html lang="en">

<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>BantaySinta | Login</title>
    <link rel="icon" type="image/x-icon" href="../../public/assets/puplogotitle.png">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.9/dist/css/bootstrap.min.css" rel="stylesheet"
        integrity="sha384-yEPZ7jP9S0QKiUQ0m3jjsO4ProIW7wvR9gXkI7JOGa2XVsw53Yke2bsdkBbjmmiX" crossorigin="anonymous">
    <link rel="stylesheet" href="../../public/css/style.css">
</head>

<body>
    <main class="container-fluid min-vh-100 bg-grey">
        <div class="row min-vh-100">

            <!-- University landscape section -->
            <section class="col-12 col-lg-7 university-image d-flex align-items-end">
                <div class="image-overlay p-4 p-md-5 text-white">
                    <p class="mb-2 fw-semibold text-uppercase">Polytechnic University of the Philippines</p>
                    <h1 class="display-5 fw-bold mb-0">BantaySinta</h1>
                    <p class="mt-2 mb-0">
                        A Real-time Facial Recognition Security System for PUP Sto. Tomas Campus
                    </p>
                </div>
            </section>

            <!-- Login section -->
            <section class="col-12 col-lg-5 d-flex align-items-center justify-content-center py-5 px-3 px-md-5">
                <div class="login-wrapper w-100">

                    <div class="text-center mb-4">
                        <div class="brand-icon mx-auto mb-5">
                            <img src="../../public/assets/pupstc.png" alt="PUP Logo" class="img-fluid" style="max-width: 120px;">
                        </div>
                        <h2 class="fw-bold text-pup mb-2">Welcome Back</h2>
                        <p class="text-secondary mb-0">Sign in to access the security dashboard.</p>
                    </div>

                    <div class="card border-0 shadow rounded-4">
                        <div class="card-body p-4 p-md-5">

                            <?php if ($error): ?>
                                <div class="alert alert-danger" role="alert"><?= htmlspecialchars($error) ?></div>
                            <?php endif; ?>

                            <form method="POST">
                                <div class="mb-4">
                                    <label for="username" class="form-label fw-semibold">Username</label>
                                    <input type="text" id="username" name="username" class="form-control form-control-lg fs-6"
                                        value="<?= htmlspecialchars($username) ?>" placeholder="Enter your username"
                                        autocomplete="username" required>
                                </div>

                                <div class="mb-3">
                                    <label for="loginpass" class="form-label fw-semibold">Password</label>
                                    <input type="password" id="loginpass" name="password" class="form-control form-control-lg fs-6"
                                        placeholder="Enter your password" autocomplete="current-password" required>
                                </div>

                                <div class="form-check mb-4">
                                    <input type="checkbox" id="show-password" class="form-check-input">
                                    <label for="show-password" class="form-check-label text-secondary">Show password</label>
                                </div>

                                <div class="d-grid">
                                    <button type="submit" class="btn btn-warning rounded rounded-5 btn-lg fw-bold">LOG IN</button>
                                </div>
                            </form>

                        </div>
                    </div>

                    <p class="text-center text-secondary small mt-4 mb-0">&copy; 2026 BantaySinta &middot; PUP Sto. Tomas</p>
                </div>
            </section>

        </div>
    </main>

    <script>
        document.getElementById('show-password').addEventListener('change', function() {
            document.getElementById('loginpass').type = this.checked ? 'text' : 'password';
        });
    </script>
</body>

</html>