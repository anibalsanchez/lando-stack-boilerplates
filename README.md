# Lando Stack Boilerplates

Pre-configured [Lando](https://docs.lando.dev/) 3 recipes for local development with WordPress, Joomla, Drupal, LAMP, LEMP, and Laravel. Each platform folder is a self-contained template: copy it into your project, replace one placeholder with your project name, and run `lando start`.

> **Starting point for agents**: read [`AGENTS.md`](AGENTS.md) before working in this repository.

## Requirements

- [Lando 3+](https://github.com/lando/lando/releases)
- Docker (Docker Desktop or equivalent)
- Mailpit Lando plugin: `lando plugin-add @lando/mailpit`

## How it works

Every recipe folder ships the common baseline files, and the four framework recipes add a SQL anonymization profile:

| File | Purpose |
| --- | --- |
| `.lando.yml` | Lando recipe, services, proxy URLs, database credentials, and tooling commands |
| `config/php.ini` | Compact PHP 8.4 overrides (Xdebug enabled on port 9099) |
| `config/db-anonymize.sql` | Sample SQL anonymization profile (WordPress, Joomla, Drupal, and Laravel) |
| `vscode/launch.json` | VS Code PHP/Xdebug launch configurations |
| `www/` (`web/` in Drupal, `public/` in Laravel) | Document root placeholder to copy into the project |

Common baseline: PHP 8.4, MySQL 8.0, Apache 2.4 (nginx in LEMP), Xdebug 3 on port 9099, phpMyAdmin (`pma`), and Mailpit. Laravel adds a Redis cache service. All recipes disable SSH key loading (`keys: false`) and pin PHP 8.4 and MySQL 8.0 explicitly.

## Available recipes

| Platform | Folder | Lando recipe | Webroot | Notes |
| --- | --- | --- | --- | --- |
| WordPress | `wordpress/` | `wordpress` | `www` | `lando install` provisions WordPress via WP-CLI |
| Joomla | `joomla/` | `lamp` | `www` | Joomla 5/6 installers, CLI extension installer, Patch Tester, dev config, Akeeba restore |
| Drupal | `drupal/` | `drupal11` | `web` | Drupal 11 recipe with Composer/drush tooling |
| LAMP | `lamp/` | `lamp` | `www` | Generic PHP 8.4 + Apache stack |
| LEMP | `lemp/` | `lemp` | `www` | Generic PHP 8.4 + nginx stack |
| Laravel | `laravel/` | `laravel` | `public` | Redis cache, Composer and Artisan tooling |

## Quick start

1. **Copy a recipe** into your project directory (include hidden files):

   ```bash
   cp -r wordpress/. /path/to/your/project/
   ```

1. **Install the Mailpit plugin** if you have not already:

   ```bash
   lando plugin-add @lando/mailpit
   ```

1. **Replace `<NEW-CONTAINER-NAME>`** with your project name (lowercase, no spaces). It appears in `name:`, the proxy hostnames, and the database credentials:

   ```bash
   sed -i 's/<NEW-CONTAINER-NAME>/my-project/g' .lando.yml
   ```

1. **Start the environment**:

   ```bash
   cd /path/to/your/project
   lando start
   ```

## Services, URLs, and credentials

After `lando start`, use the project-namespaced proxy URLs (the same for every recipe):

| Service | URL |
| --- | --- |
| Application | `https://<project-name>.lndo.site` |
| phpMyAdmin | `https://<project-name>-pma.lndo.site` |
| Mailpit | `https://<project-name>-mailpit.lndo.site` |

Default database settings, identical in all recipes:

| Setting | Value |
| --- | --- |
| Host | `database` |
| Database / user / password | `<project-name>db` |
| Internal port | `3306` (MySQL 8.0) |

By default, no fixed host port mappings are configured, so several projects can run at the same time. Lando assigns available host ports where a service exposes one. To pin a mapping such as `http://localhost:8080`, uncomment the commented `ports`/`portforward` block in `.lando.yml` or override it locally with `.lando.local.yml`. Run `lando info` to see the current connection details.

## Common commands

| Command | What it does |
| --- | --- |
| `lando start` / `lando stop` / `lando restart` | Start, stop, or restart the environment |
| `lando rebuild` / `lando destroy` | Rebuild containers from config / destroy the environment |
| `lando info` | Show URLs, ports, and service connection details |
| `lando mysql` | Open the MySQL CLI |
| `lando logs` | Inspect service logs |

## Platform tooling

### Joomla

| Command | What it does |
| --- | --- |
| `lando install` | Download and unpack Joomla 6 (6.2.2) into `www` |
| `lando install-j5` | Download and unpack Joomla 5 (5.4.12) into `www` |
| `lando install-extension` | Install the package at `www/tmp/the-extension.gz` via the Joomla CLI |
| `lando install-patchtester` | Download and install Joomla Patch Tester 5.1.0 |
| `lando dev-config` | Apply dev defaults to `configuration.php`, disable production plugins, and replace `.htaccess` |
| `lando kick-restore` | Restore an Akeeba `.jpa` backup with Kickstart 9.2.0 |
| `lando unite-restore` | Full restore of an Akeeba `.jpa` backup with Unite (local backup) |
| `lando unite-restore-s3` | Full restore from an Amazon S3 `.jpa` backup (drops the DB and wipes `www`) |

`lando dev-config` (also invoked by the restore commands when `configuration.php` exists) sets SMTP to `mailpit:1025`, disables caching, SEF, SSL, and gzip, and renames known production plugins (Admin Tools, JCH Optimize, JotCache, etc.) to `.disabled`.

### WordPress

`lando install` runs `config/install_wp.php`, which uses WP-CLI to download WordPress, write `wp-config.php` for the Lando database, and install the site with admin credentials `team@extly.com` / `team@extly.com`. Lando's WordPress recipe also provides `lando wp` and `lando composer`.

### Drupal

The `drupal11` recipe provides Composer and drush tooling. The webroot is `web/`, matching the Drupal 11 Composer scaffold.

### Laravel

Redis is configured as the cache service (`cache: redis`), and the Laravel
recipe provides Composer, Artisan (`lando artisan`), and Laravel installer
tooling.

### LAMP / LEMP

No extra tooling commands: each recipe provides the web server (Apache or nginx), database, phpMyAdmin, and Mailpit.

## Pi coding agent

Copy `pi/.lando.base.yml` into a project root as `.lando.base.yml` to add an
isolated `lando pi` command. Pi runs in its own Lando `node:24` container with
the project at `/app`. The host `~/.lando/pi` configuration is exposed at
`/home/node/.pi`. Lando's `/user` and `/lando` mounts are masked with tmpfs,
except `/lando/certs`, which is mapped read-only for Node's CA certificate.
The fragment also adds `lando db-anonymize` to run the framework's
`config/db-anonymize.sql` profile after restoring a production database backup.
See [Pi coding agent integration](docs/pi-agent.md) for assumptions, the
isolation boundary, the per-site override, rebuild steps, and the verification
checklist.

## Xdebug and VS Code

Xdebug is enabled with `mode=debug`, `start_with_request=yes`, and client port
**9099** in every `config/php.ini` and every `vscode/launch.json`. Path mappings
match each recipe webroot:

| Recipe | Container path | Workspace path |
| --- | --- | --- |
| `drupal/` | `/app/web` | `${workspaceRoot}/web` |
| `laravel/` | `/app/public` | `${workspaceRoot}/public` |
| `joomla/`, `lamp/`, `lemp/`, `wordpress/` | `/app/www` | `${workspaceRoot}/www` |

## Repository layout

```text
drupal/       drupal11 recipe (webroot web)
joomla/       lamp recipe + Joomla scripts (install, dev config, Akeeba/Unite restore)
lamp/         generic lamp recipe (Apache)
lemp/         generic lemp recipe (nginx)
laravel/      laravel recipe (public webroot, Redis cache)
wordpress/    wordpress recipe + WP-CLI install script
docs/         per-recipe guides, customization, best practices,
              troubleshooting, migration, Pi integration
pi/           reusable Pi coding agent Lando base fragment
scripts/      validation script
```

## Documentation

- [Recipe guides](docs/recipes/)
- [Customization](docs/customization.md)
- [Lando best practices](docs/lando-best-practices.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Migration from Lando LAMP Boilerplates](docs/migration.md)
- [Pi coding agent integration](docs/pi-agent.md)

## License

MIT License - Copyright (c) 2012-2026 Extly, CB
