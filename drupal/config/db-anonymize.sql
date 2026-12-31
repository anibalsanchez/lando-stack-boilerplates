--
-- package     Extly.Container
-- subpackage  Lando Stack Boilerplates - Drupal database anonymization
-- author      Extly, CB.
-- copyright   Copyright (C) 2012-2026 Extly, CB <team@extly.com>
-- license     MIT
-- link        https://github.com/anibalsanchez/lando-stack-boilerplates
--
-- Run after restoring a production backup into the local Lando database.
-- Review this file before running it: it updates all rows in
-- users_field_data and clears sessions.
--
-- Drupal 11 is supported.
-- Passwords are cleared; reset a local password with drush after running this.
--

START TRANSACTION;

UPDATE `users_field_data`
SET `name` = CONCAT('user', `uid`),
    `mail` = CONCAT('user', `uid`, '@example.test'),
    `pass` = '',
    `init` = CONCAT('user', `uid`, '@example.test')
WHERE `uid` > 0;

DELETE FROM `sessions`;

COMMIT;
