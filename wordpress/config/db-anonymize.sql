--
-- package     Extly.Container
-- subpackage  Lando Stack Boilerplates - WordPress database anonymization
-- author      Extly, CB.
-- copyright   Copyright (C) 2012-2026 Extly, CB <team@extly.com>
-- license     MIT
-- link        https://github.com/anibalsanchez/lando-stack-boilerplates
--
-- Run after restoring a production backup into the local Lando database.
-- Review this file before running it: it updates all rows in wp_users and
-- related rows in wp_usermeta.
--
-- Table prefix: wp_. If wp-config.php uses another prefix, replace wp_ below.
-- Passwords are cleared; set a local password with WP-CLI after running this.
--

START TRANSACTION;

UPDATE `wp_users`
SET `user_login` = CONCAT('user', `ID`),
    `user_nicename` = CONCAT('user-', `ID`),
    `user_email` = CONCAT('user', `ID`, '@example.test'),
    `display_name` = CONCAT('User ', `ID`),
    `user_pass` = '',
    `user_activation_key` = '',
    `user_url` = ''
WHERE `ID` > 0;

UPDATE `wp_usermeta`
SET `meta_value` = CONCAT('User ', `user_id`)
WHERE `meta_key` IN ('first_name', 'last_name', 'nickname');

UPDATE `wp_usermeta`
SET `meta_value` = CONCAT('user', `user_id`, '@example.test')
WHERE `meta_key` LIKE '%email%';

UPDATE `wp_usermeta`
SET `meta_value` = ''
WHERE `meta_key` IN ('description', 'bio');

COMMIT;
