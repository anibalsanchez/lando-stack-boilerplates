<?php

/*
 * package     Extly.Container
 * subpackage  Lando Stack Boilerplates - database anonymization
 *
 * author      Extly, CB. <team@extly.com>
 * copyright   Copyright (C) 2012-2026 Extly, CB <team@extly.com>
 * license     MIT
 *
 * @see         https://github.com/anibalsanchez/lando-stack-boilerplates
 */

declare(strict_types=1);

const DEFAULT_PASSWORD = 'password';

/**
 * Stop with a clear error message.
 */
function fail(string $message): never
{
    fwrite(STDERR, "db-anonymize: {$message}\n");
    exit(1);
}

/**
 * Validate a database identifier or table prefix.
 */
function check_ident(string $value, string $label): string
{
    if ($value !== '' && !preg_match('/^[A-Za-z0-9_]+$/', $value)) {
        fail("invalid {$label}: {$value}");
    }

    return $value;
}

function table_exists(PDO $pdo, string $table): bool
{
    $stmt = $pdo->prepare(
        'SELECT 1 FROM information_schema.tables '
        . 'WHERE table_schema = DATABASE() AND table_name = ?'
    );
    $stmt->execute([$table]);

    return (bool) $stmt->fetchColumn();
}

function column_exists(PDO $pdo, string $table, string $column): bool
{
    $stmt = $pdo->prepare(
        'SELECT 1 FROM information_schema.columns '
        . 'WHERE table_schema = DATABASE() AND table_name = ? AND column_name = ?'
    );
    $stmt->execute([$table, $column]);

    return (bool) $stmt->fetchColumn();
}

function update_or_report(
    PDO $pdo,
    bool $apply,
    string $table,
    string $label,
    string $sql,
    array $params = [],
    ?string $countSql = null
): void {
    $rows = (int) $pdo->query($countSql ?? "SELECT COUNT(*) FROM `{$table}`")->fetchColumn();

    if (!$apply) {
        echo "  [dry-run] {$label}: would affect {$rows} rows\n";

        return;
    }

    $stmt = $pdo->prepare($sql);
    $stmt->execute($params);
    echo "  {$label}: " . $stmt->rowCount() . " rows\n";
}

function parse_config_value(string $file, string $pattern): string
{
    $contents = file_get_contents($file);
    if ($contents === false) {
        fail("cannot read {$file}");
    }

    if (!preg_match($pattern, $contents, $match)) {
        fail("cannot find table prefix in {$file}");
    }

    return $match[1];
}

function profile_wordpress(PDO $pdo, string $webroot, bool $apply, string $password): void
{
    $prefix = check_ident(
        parse_config_value("{$webroot}/wp-config.php", '/\$table_prefix\s*=\s*[\'"]([^\'"]*)[\'"]\s*;/'),
        'WordPress table prefix'
    );
    $users = "{$prefix}users";
    $usermeta = "{$prefix}usermeta";

    if (!table_exists($pdo, $users)) {
        fail("WordPress table {$users} was not found");
    }

    $versionFile = "{$webroot}/wp-includes/version.php";
    if (is_file($versionFile)) {
        $versionSource = (string) file_get_contents($versionFile);
        if (preg_match('/\$wp_version\s*=\s*[\'"]([^\'"]+)/', $versionSource, $match)
            && version_compare($match[1], '6.8', '<')) {
            fail('WordPress 6.8 or newer is required for automatic password hashing; use a project script');
        }
    }

    $prehash = base64_encode(hash_hmac('sha384', trim($password), 'wp-sha384', true));
    $hash = '$wp' . password_hash($prehash, PASSWORD_BCRYPT);

    $sets = [
        "`user_login` = CONCAT('user', `ID`)",
        "`user_nicename` = CONCAT('user-', `ID`)",
        "`user_email` = CONCAT('user', `ID`, '@example.test')",
        "`display_name` = CONCAT('User ', `ID`)",
        '`user_pass` = ?',
    ];
    $params = [$hash];
    if (column_exists($pdo, $users, 'user_activation_key')) {
        $sets[] = "`user_activation_key` = ''";
    }
    if (column_exists($pdo, $users, 'user_url')) {
        $sets[] = "`user_url` = ''";
    }

    update_or_report(
        $pdo,
        $apply,
        $users,
        "Update WordPress users ({$users})",
        "UPDATE `{$users}` SET " . implode(', ', $sets),
        $params
    );

    if (table_exists($pdo, $usermeta)) {
        update_or_report(
            $pdo,
            $apply,
            $usermeta,
            "Anonymize WordPress user names ({$usermeta})",
            "UPDATE `{$usermeta}` SET `meta_value` = CONCAT('User ', `user_id`) "
            . "WHERE `meta_key` IN ('first_name', 'last_name', 'nickname')",
            [],
            "SELECT COUNT(*) FROM `{$usermeta}` "
            . "WHERE `meta_key` IN ('first_name', 'last_name', 'nickname')"
        );
        update_or_report(
            $pdo,
            $apply,
            $usermeta,
            "Anonymize WordPress user emails ({$usermeta})",
            "UPDATE `{$usermeta}` SET `meta_value` = CONCAT('user', `user_id`, '@example.test') "
            . "WHERE `meta_key` LIKE '%email%'",
            [],
            "SELECT COUNT(*) FROM `{$usermeta}` WHERE `meta_key` LIKE '%email%'"
        );
        update_or_report(
            $pdo,
            $apply,
            $usermeta,
            "Clear WordPress user descriptions ({$usermeta})",
            "UPDATE `{$usermeta}` SET `meta_value` = '' "
            . "WHERE `meta_key` IN ('description', 'bio')",
            [],
            "SELECT COUNT(*) FROM `{$usermeta}` WHERE `meta_key` IN ('description', 'bio')"
        );
    }
}

function profile_joomla(PDO $pdo, string $webroot, bool $apply, string $password): void
{
    $prefix = check_ident(
        parse_config_value("{$webroot}/configuration.php", '/\$dbprefix\s*=\s*[\'"]([^\'"]*)[\'"]/'),
        'Joomla table prefix'
    );
    $users = "{$prefix}users";
    if (!table_exists($pdo, $users)) {
        fail("Joomla table {$users} was not found");
    }

    $hash = password_hash($password, PASSWORD_BCRYPT);
    $sets = [
        "`name` = CONCAT('User ', `id`)",
        "`username` = CONCAT('user', `id`)",
        "`email` = CONCAT('user', `id`, '@example.test')",
        '`password` = ?',
    ];
    if (column_exists($pdo, $users, 'activation')) {
        $sets[] = "`activation` = ''";
    }
    if (column_exists($pdo, $users, 'otp_key')) {
        $sets[] = "`otp_key` = ''";
    }

    update_or_report(
        $pdo,
        $apply,
        $users,
        "Update Joomla users ({$users})",
        "UPDATE `{$users}` SET " . implode(', ', $sets),
        [$hash]
    );

    $sessions = "{$prefix}session";
    if (table_exists($pdo, $sessions)) {
        update_or_report(
            $pdo,
            $apply,
            $sessions,
            "Clear Joomla sessions ({$sessions})",
            "DELETE FROM `{$sessions}`"
        );
    }
}

function profile_laravel(PDO $pdo, bool $apply, string $password): void
{
    if (!table_exists($pdo, 'users')) {
        fail('Laravel table users was not found');
    }

    $hash = password_hash($password, PASSWORD_BCRYPT);
    $sets = [
        "`name` = CONCAT('User ', `id`)",
        "`email` = CONCAT('user', `id`, '@example.test')",
        '`password` = ?',
    ];
    if (column_exists($pdo, 'users', 'remember_token')) {
        $sets[] = '`remember_token` = NULL';
    }

    update_or_report(
        $pdo,
        $apply,
        'users',
        'Update Laravel users (users)',
        'UPDATE `users` SET ' . implode(', ', $sets),
        [$hash]
    );

    foreach (['password_reset_tokens', 'personal_access_tokens'] as $table) {
        if (table_exists($pdo, $table)) {
            update_or_report(
                $pdo,
                $apply,
                $table,
                "Clear Laravel {$table}",
                "DELETE FROM `{$table}`"
            );
        }
    }
}

function profile_drupal(PDO $pdo, bool $apply, string $password): void
{
    if (!table_exists($pdo, 'users_field_data')) {
        fail('Drupal table users_field_data was not found');
    }

    $hash = password_hash($password, PASSWORD_BCRYPT);
    $sets = [
        "`name` = CONCAT('user', `uid`)",
        "`mail` = CONCAT('user', `uid`, '@example.test')",
        '`pass` = ?',
    ];
    if (column_exists($pdo, 'users_field_data', 'init')) {
        $sets[] = "`init` = CONCAT('user', `uid`, '@example.test')";
    }

    update_or_report(
        $pdo,
        $apply,
        'users_field_data',
        'Update Drupal users (users_field_data)',
        'UPDATE `users_field_data` SET ' . implode(', ', $sets),
        [$hash]
    );

    if (table_exists($pdo, 'sessions')) {
        update_or_report(
            $pdo,
            $apply,
            'sessions',
            'Clear Drupal sessions (sessions)',
            'DELETE FROM `sessions`'
        );
    }
}

$args = array_slice($argv, 1);
$apply = false;
$profile = 'auto';
$showHelp = false;

foreach ($args as $arg) {
    if ($arg === '--apply') {
        $apply = true;
    } elseif ($arg === '--help' || $arg === '-h') {
        $showHelp = true;
    } elseif (str_starts_with($arg, '--profile=')) {
        $profile = substr($arg, strlen('--profile='));
    } else {
        fail("unknown argument: {$arg}");
    }
}

if ($showHelp) {
    echo "Usage: lando db-anonymize [--profile=auto|wordpress|joomla|laravel|drupal] [--apply]\n";
    echo "Without --apply the command only reports what would change.\n";
    echo "Dev password comes from PI_DB_ANONYMIZE_PASSWORD (default: password).\n";
    exit(0);
}

$info = json_decode((string) getenv('LANDO_INFO'), true);
if (!is_array($info) || !isset($info['database']['internal_connection'], $info['database']['creds'])) {
    fail('LANDO_INFO does not contain the Lando database connection');
}

$connection = $info['database']['internal_connection'];
$creds = $info['database']['creds'];
$host = (string) ($connection['host'] ?? '');
$port = (string) ($connection['port'] ?? '3306');
$database = (string) ($creds['database'] ?? '');
$user = (string) ($creds['user'] ?? '');
$dbPassword = (string) ($creds['password'] ?? '');

if ($host === '' || $database === '' || $user === '') {
    fail('LANDO_INFO database connection is incomplete');
}

$mount = rtrim((string) (getenv('LANDO_MOUNT') ?: '/app'), '/');
$webroot = (string) (getenv('LANDO_WEBROOT') ?: "{$mount}/www");
if ($webroot !== '' && $webroot[0] !== '/') {
    $webroot = "{$mount}/{$webroot}";
}

if ($profile === 'auto') {
    if (is_file("{$webroot}/wp-config.php")) {
        $profile = 'wordpress';
    } elseif (is_file("{$webroot}/configuration.php")) {
        $profile = 'joomla';
    } elseif (is_file("{$mount}/artisan")) {
        $profile = 'laravel';
    } elseif (is_file("{$webroot}/core/lib/Drupal.php")) {
        $profile = 'drupal';
    } else {
        fail('no supported framework detected; add .lando/db-anonymize.php for this project');
    }
}

$password = getenv('PI_DB_ANONYMIZE_PASSWORD');
if ($password === false || $password === '') {
    $password = DEFAULT_PASSWORD;
}

$dsn = "mysql:host={$host};port={$port};dbname={$database};charset=utf8mb4";
$pdo = new PDO($dsn, $user, $dbPassword, [
    PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
    PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
]);

echo "db-anonymize: profile={$profile}, database={$database}@{$host}\n";

try {
    if ($apply) {
        $pdo->beginTransaction();
    }

    switch ($profile) {
        case 'wordpress':
            profile_wordpress($pdo, $webroot, $apply, $password);
            break;
        case 'joomla':
            profile_joomla($pdo, $webroot, $apply, $password);
            break;
        case 'laravel':
            profile_laravel($pdo, $apply, $password);
            break;
        case 'drupal':
            profile_drupal($pdo, $apply, $password);
            break;
        default:
            fail("unsupported profile: {$profile}");
    }

    if ($apply) {
        $pdo->commit();
    }
} catch (Throwable $exception) {
    if ($apply && $pdo->inTransaction()) {
        $pdo->rollBack();
    }
    fail($exception->getMessage());
}

if ($apply) {
    echo "Done. Anonymized accounts use the dev password from PI_DB_ANONYMIZE_PASSWORD (default: " . DEFAULT_PASSWORD . ").\n";
} else {
    echo "Dry run complete. Re-run with --apply to modify the local Lando database.\n";
}
