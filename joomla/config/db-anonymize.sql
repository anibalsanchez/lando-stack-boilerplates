--
-- package     Extly.Container
-- subpackage  Lando Stack Boilerplates - Joomla database anonymization
-- author      Extly, CB.
-- copyright   Copyright (C) 2012-2026 Extly, CB <team@extly.com>
-- license     MIT
-- link        https://github.com/anibalsanchez/lando-stack-boilerplates
--
-- Run after restoring a production backup into the local Lando database.
-- Review this file before running it: it updates all rows in jos_users and
-- clears jos_session.
--
-- Table prefix: jos_. Replace jos_ with the $dbprefix value from
-- configuration.php before running this file.
-- Passwords are cleared; reset a local admin password after running this.
--

START TRANSACTION;

UPDATE `jos_users`
SET `name` = CONCAT('User ', `id`),
    `username` = CONCAT('user', `id`),
    `email` = CONCAT('user', `id`, '@example.test'),
    `password` = '',
    `activation` = '',
    `otp_key` = ''
WHERE `id` > 0;

DELETE FROM `jos_session`;

COMMIT;
