# AGENTS.md — Lando Stack Boilerplates

Guide for AI agents working in this repository. Project: public collection of [Lando](https://docs.lando.dev/) 3 recipe templates for WordPress, Joomla, Drupal, LAMP, LEMP, and Laravel, published by Extly (`anibalsanchez/lando-stack-boilerplates`). User-facing setup lives in [`README.md`](README.md); this file is the working contract for changes.

## The repository in one sentence

Six parallel, self-contained recipe folders (`wordpress/`, `joomla/`, `drupal/`, `lamp/`, `lemp/`, `laravel/`) copied into a target project and customized by replacing `<NEW-CONTAINER-NAME>`, sharing the same PHP 8.4 / MySQL 8.0 / Apache 2.4 or nginx / phpMyAdmin / Mailpit / Xdebug 3 baseline.

## Repository map

| Path | What it is |
| --- | --- |
| `wordpress/` | `wordpress` recipe, webroot `www`; `lando install` runs `config/install_wp.php` via WP-CLI |
| `joomla/` | `lamp` recipe, webroot `www`: Joomla 5/6 install, core CLI extension installer, Patch Tester, dev config, Akeeba Kickstart/Unite restores; `config/` holds shell/XML helpers + `defaults.env` |
| `drupal/` | `drupal11` recipe, webroot `web`; Composer/drush tooling from the recipe |
| `lamp/` | Generic `lamp` recipe (Apache), webroot `www` |
| `lemp/` | Generic `lemp` recipe (nginx), webroot `www` |
| `laravel/` | `laravel` recipe, webroot `public`, `cache: redis`; Composer/Artisan tooling from the recipe |
| `*/.lando.yml` | Recipe config: container name, namespaced proxies, PHP 8.4 + `config/php.ini`, PHP/MySQL/service declarations, tooling |
| `*/config/php.ini` | Compact canonical PHP 8.4 overrides, identical in all six recipes; Xdebug `mode=debug`, `start_with_request=yes`, port 9099 |
| `*/vscode/launch.json` | VS Code Xdebug configs matching port 9099 and the recipe webroot |
| `*/www/` (`drupal/web/`, `laravel/public/`) | Webroot placeholder (`.gitkeep`; Joomla also ships `index.html`) |
| `docs/` | User documentation: recipe guides, customization, best practices, troubleshooting, migration, plans |
| `scripts/validate.sh` | Local/CI validation checks |
| `pi/.lando.base.yml` | Reusable Pi coding agent base fragment, copied to a project as `.lando.base.yml`; adds an isolated `pi` service on `node:24` (`lando pi`, mask `/user` and `/lando`, config `~/.lando/pi`, certs `/lando/certs` read-only) and `lando db-anonymize`; see `docs/pi-agent.md` |
| `*/config/db-anonymize.sql` | Sample SQL user-data anonymization profiles for WordPress, Joomla, Laravel, and Drupal; run with `lando db-anonymize --apply` |
| `CONTRIBUTING.md` | Recipe parity contract and smoke-test checklist |
| `CHANGELOG.md` | Keep a Changelog release history |

## Rules for changes (memorize)

- **Recipes are templates, not an app.** No build step, `package.json`, Makefile, test suite, or CI beyond `.github/workflows/validate.yml`. Verification is `scripts/validate.sh` plus copying a recipe into a project and running `lando start`; Lando/Docker may not be available in the shell you run in, so report what was actually verified.
- **Placeholder contract**: every project-specific value is the literal `<NEW-CONTAINER-NAME>` — container `name:`, proxy hostnames (`<NEW-CONTAINER-NAME>.lndo.site`, `<NEW-CONTAINER-NAME>-pma.lndo.site`, `<NEW-CONTAINER-NAME>-mailpit.lndo.site`), DB user/password/database, and the DB name arguments in the `unite-*` tooling commands. Keep that exact spelling so one replace works repo-wide.
- **Baseline consistency**: recipes are maintained in parallel. When changing a baseline (PHP/MySQL version, Mailpit, proxy pattern, Xdebug, `config/php.ini`, tooling), apply it to all six recipes unless the difference is intentional (Drupal `web` webroot, Laravel `public` webroot + Redis cache, Joomla/WordPress helper scripts).
- **Versions**: PHP 8.4 and MySQL 8.0 are pinned explicitly in every recipe; Apache uses `apache:2.4`; LEMP uses the `lemp` recipe's nginx service. Do not rely on recipe defaults.
- **Lando best practices**: `keys: false` in every recipe; namespaced proxy hosts; no active fixed host port mappings (keep them as commented examples in `.lando.yml` and document `.lando.local.yml`); use recipe config before service overrides; no network installs in `build_as_root`.
- **Mailpit**: all recipes use `services.mailpit` (`type: mailpit`, `mailFrom: [appserver]`) and the plugin prerequisite `lando plugin-add @lando/mailpit`. Do not reintroduce MailHog.
- **Xdebug contract**: `xdebug.mode = debug`, `xdebug.start_with_request = yes`, `xdebug.discover_client_host = true`, `xdebug.client_port = 9099` in the canonical `config/php.ini`; VS Code configs use port 9099.
- **Container layout**: scripts run inside `appserver` and assume the project root is `/app` (`/app/www`, Drupal `/app/web`, Laravel `/app/public`). `joomla/config/*-setup*.sh` hardcode `/app/www`, matching that recipe's `www` webroot; `dev-configuration.sh` sets SMTP host `mailpit`.
- **Extly header**: every `.lando.yml` carries the package/author/copyright (2012-2026)/MIT header block pointing at `https://github.com/anibalsanchez/lando-stack-boilerplates`. Keep it on new files.
- **Language**: all documentation and comments in English; code identifiers in English.
- **Style**: plain Lando YAML and POSIX shell/PHP scripts, matching the surrounding recipes. No new tooling, config layers, or dependencies unless the task asks for them.
- **Documentation**: when changing a recipe baseline or behavior, update the affected `docs/recipes/` page, `README.md`, `AGENTS.md`, and `CHANGELOG.md`.

## Destructive and networked tooling (read before editing)

- `joomla/config/unite-s3-setup.sh` drops and recreates the database and deletes everything under `$WEBROOT` — no confirmation prompt. It is a full reset; do not reuse it outside `lando unite-restore-s3`.
- `joomla/config/dev-configuration.sh` rewrites `configuration.php` in place (keeps `.bak`), renames production plugins to `.disabled` (`adaptiveimagesforjoomla`, `admintools`, `cdnforjoomla`, `jch_optimize`, `jotcache`, `jotmarker`, `twofactorauth`, `loginguard`), and replaces `.htaccess` with `htaccess.txt`. The `dev-config` and restore commands only call it when `configuration.php` exists.
- `joomla` tooling downloads from the network at pinned versions: Joomla 6.2.2 (`install`), Joomla 5.4.12 (`install-j5`), Patch Tester 5.1.0, Kickstart 9.2.0; `unite.phar` is expected at `/lando/unite.phar`. `wordpress/config/install_wp.php` downloads WordPress core via WP-CLI. Treat pins as intentional; update them only with a verified URL and a documented change.
- `lando unite-restore` copies `unite.phar` from `/lando/unite.phar` into `www`; `unite-restore-s3` relies on `remove-unite-files.sh` to clean up `joomla-unite.xml`, `unite.phar`, and `*.jpa`.
- Joomla `install-extension` and `install-patchtester` call the core Joomla CLI (`www/cli/joomla.php extension:install --path=...`); Joomla files must be installed first.

## Verified pitfalls

- `joomla/` deliberately uses `recipe: lamp`. Lando publishes a separate official `joomla` recipe plugin, but the owner chose to keep `lamp`; do not switch it without an explicit decision.
- `lamp/` is the generic Apache recipe (proxy service `appserver`); `lemp/` is the generic nginx recipe (proxy service `appserver_nginx`). Do not add Apache-only `a2enmod` steps to `lemp/`.
- MailHog was replaced by Mailpit; consumers must run `lando plugin-add @lando/mailpit` once. The top-level `proxy:` block routes `mailpit` to `<NEW-CONTAINER-NAME>-mailpit.lndo.site`.
- Fixed host port mappings (`8080:80`, `3306`, `1025`, `6379`) are intentionally commented in `.lando.yml`; do not enable them by default. Verification should reject active `ports`/`portforward` keys.
- Xdebug client port is **9099** (not the default 9003) in all `config/php.ini` and `vscode/launch.json` files.
- All six `config/php.ini` files are byte-identical; the compact file intentionally omits stock PHP comments and obsolete directives. Edit the canonical file once and copy it to all recipes.
- Drupal's webroot is `web`, so its VS Code mapping is `/app/web` ↔ `${workspaceRoot}/web`; Laravel's is `/app/public` ↔ `${workspaceRoot}/public`; the other four use `www`.
- DB creds are repeated in two places in the Joomla recipe: the `database` service `creds` and the trailing arguments of the `unite-restore` / `unite-restore-s3` commands. Change both together.
- Joomla `install-extension` expects the package at `www/tmp/the-extension.gz`; the `install-patchtester` download target is `www/tmp/com_patchtester.tar.gz`.
- Old project name/URL and MailHog references belong only in `docs/migration.md` and historical plan/change notes, not in recipes or user-facing setup docs.

## Verification

- Run `./scripts/validate.sh` (YAML parse, version/service/proxy/placeholder/webroot checks, stale-reference checks, shell syntax, PHP syntax).
- YAML: parse each changed `.lando.yml` with `python3 -c "import yaml,sys; yaml.safe_load(open(sys.argv[1]))" <file>`.
- Shell: `sh -n` for POSIX scripts; `bash -n` for `remove-unite-files.sh` and `unite-s3-setup.sh`.
- PHP: `php -l` on changed PHP helpers.
- `vscode/launch.json` is JSONC (contains comments); validate the path mappings or use a JSONC-tolerant parser.
- End to end (when Lando + Docker are available): copy a recipe, replace `<NEW-CONTAINER-NAME>`, `lando plugin-add @lando/mailpit` once, `lando start`, run the changed tooling command, `lando destroy`.
