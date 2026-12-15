<?php if (($_SESSION['role'] ?? '') === 'Admin'): ?>
    <a href="register.php" class="btn btn-warning ms-4 rounded rounded-4 shadow d-flex align-items-center justify-content-center" style="width: 125px; height: 45px; z-index: 1050;">
        <div class="p">Register</div>
    </a>
    <a href="add_user.php" class="btn btn-warning ms-4 rounded rounded-4 shadow d-flex align-items-center justify-content-center" style="width: 125px; height: 45px; z-index: 1050;">
        <div class="p">Add User</div>
    </a>
<?php endif; ?>