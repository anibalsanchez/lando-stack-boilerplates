# Changelog

All notable changes to this project are documented in this file.

## 2026-12-30

### Added

- Reusable `pi/.lando.base.yml` fragment with an isolated `node:24` `pi` service for `lando pi` (masking `/user` and `/lando`, mounting host `~/.lando/pi` at `/home/node/.pi` and host `~/.lando/certs` read-only at `/lando/certs`), including `lando db-anonymize` and per-recipe `config/db-anonymize.sql` SQL profiles for WordPress, Joomla, Laravel, and Drupal user data, documented in `docs/pi-agent.md`.

- New `lemp/` recipe using Lando's `recipe: lemp` with nginx, PHP 8.4, MySQL 8.0, Mailpit, phpMyAdmin, Xdebug, and webroot `www`.
- Per-recipe guides under `docs/recipes/` and supporting documentation: customization, Lando best practices, troubleshooting, and migration.
- `CONTRIBUTING.md`, `CHANGELOG.md`, `scripts/validate.sh`, and GitHub Actions validation workflow.
- Namespaced proxy hostnames per project (`<project>.lndo.site`, `<project>-pma.lndo.site`, `<project>-mailpit.lndo.site`).
- Project-local fixed host port examples kept as commented blocks in `.lando.yml`.

### Changed

- Renamed the project to **Lando Stack Boilerplates** and updated repository references to `anibalsanchez/lando-stack-boilerplates`.
- Renamed the Joomla recipe guidance and updated Joomla tooling:
  - `lando install` now installs Joomla 6 (6.2.2); added `lando install-j5` for Joomla 5 (5.4.12).
  - `lando install-extension` and `lando install-patchtester` now use the Joomla core CLI (`www/cli/joomla.php extension:install`).
  - Patch Tester updated to 5.1.0; Kickstart updated to 9.2.0.
- Replaced MailHog with Mailpit in all recipes and updated Joomla `dev-config` SMTP host to `mailpit`.
- Pinned PHP 8.4 and MySQL 8.0 explicitly in all recipes.
- Added `keys: false` to the LAMP recipe for consistency.
- Replaced the copied full `php.ini` files with one compact canonical `config/php.ini` across all recipes; Xdebug remains `mode=debug`, `start_with_request=yes`, `client_port=9099`.
- Removed fixed host port mappings from active configuration; they remain as commented snippets. Documented `.lando.local.yml` overrides.
- Drupal webroot moved from `www/` to `web/`, matching the Drupal 11 Composer scaffold; updated VS Code path mapping.
- Fixed Laravel VS Code path mapping to `/app/public` and built-in server `cwd`; removed the build-time Laravel installer command.
- Removed legacy commented Xdebug/mcrypt/PHP 7.4 configuration snippets and outdated tooling examples.
- Updated Extly copyright year to 2012-2026.

### Removed

- MailHog services and static `phpmyadmin.lndo.site` / `mailhog.lndo.site` proxy hostnames.
- Vendored Joomla 3-era `joomla/config/install-joomla-extension.php` helper.
- Old Joomla 3.9.12 and Joomla 4.0.0-alpha11 install commands.

### Migration

See [`docs/migration.md`](docs/migration.md) for updating projects copied from earlier versions.
