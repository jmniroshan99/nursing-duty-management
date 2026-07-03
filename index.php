<?php
require __DIR__ . '/includes/auth.php';
redirect(empty($_SESSION['user_id']) ? 'login.php' : 'dashboard.php');

