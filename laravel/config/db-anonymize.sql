--
-- package     Extly.Container
-- subpackage  Lando Stack Boilerplates - Laravel database anonymization
-- author      Extly, CB.
-- copyright   Copyright (C) 2012-2026 Extly, CB <team@extly.com>
-- license     MIT
-- link        https://github.com/anibalsanchez/lando-stack-boilerplates
--
-- Run after restoring a production backup into the local Lando database.
-- Review this file before running it: it updates all rows in users.
--
-- Passwords are cleared; reset a local password with Artisan after running this.
--

START TRANSACTION;

UPDATE `users`
SET `name` = CONCAT('User ', `id`),
    `email` = CONCAT('user', `id`, '@example.test'),
    `password` = '',
    `remember_token` = NULL
WHERE `id` > 0;

DELETE FROM `password_reset_tokens`;

-- Uncomment this line if the application uses Laravel Sanctum.
-- DELETE FROM `personal_access_tokens`;

COMMIT;
