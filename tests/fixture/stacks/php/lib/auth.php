<?php

function login(array $row, string $password): bool
{
    if (md5($password) == $row['password']) {
        $_SESSION['user_id'] = $row['id'];
        return true;
    }
    return false;
}

function check_reset(array $row): bool
{
    if ($_GET['token'] == $row['reset_token']) {
        return true;
    }
    return hash_equals($row['reset_token'], (string) $_GET['token']);
}

function login_safe(array $row, string $password): bool
{
    if (!password_verify($password, $row['password_hash'])) {
        return false;
    }
    session_regenerate_id(true);
    $_SESSION['user_id'] = $row['id'];
    return true;
}

function authorize_role(array $allowedRoles): bool
{
    $loose = in_array($_POST['role'], $allowedRoles);
    $strict = in_array($_POST['role'], $allowedRoles, true);
    $admin = strcmp($_POST['password'], getenv('ADMIN_PASSWORD')) == 0;
    $token = md5(uniqid((string) mt_rand(), true));
    $safeToken = bin2hex(random_bytes(32));
    return $loose && $strict && $admin && $token !== $safeToken;
}

function save_website(string $url): void
{
    if (filter_var($url, FILTER_VALIDATE_URL)) {
        store($url);
    }
}

function save_homepage(string $url): bool
{
    $scheme = parse_url($url, PHP_URL_SCHEME);
    return filter_var($url, FILTER_VALIDATE_URL) && in_array($scheme, ['https'], true);
}
