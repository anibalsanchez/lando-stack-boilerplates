# Joomla Recipe

`joomla/` is a self-contained template using Lando's `lamp` recipe with Joomla tooling and helper scripts. It intentionally uses `recipe: lamp` instead of Lando's separate Joomla recipe plugin.

## Configuration

- **Recipe:** `lamp`
- **Webroot:** `www`
- **PHP:** 8.4 on Apache 2.4
- **Database:** MySQL 8.0
- **Services:** `appserver`, `database`, `pma`, `mailpit`
- **Environment:** `config/defaults.env` (disables Joomla's localhost check)

## Setup

```bash
cp -r joomla/. /path/to/your/project/
cd /path/to/your/project
sed -i 's/<NEW-CONTAINER-NAME>/my-project/g' .lando.yml
lando start
lando install
```

`lando install` downloads Joomla 6 (6.2.2) into `www`. Use `lando install-j5` for Joomla 5 (5.4.12).

## Tooling

| Command | Purpose |
| --- | --- |
| `lando install` | Download and unpack Joomla 6 (6.2.2) |
| `lando install-j5` | Download and unpack Joomla 5 (5.4.12) |
| `lando install-extension` | Install the package at `www/tmp/the-extension.gz` via `www/cli/joomla.php extension:install` |
| `lando install-patchtester` | Download and install Patch Tester 5.1.0 via the Joomla CLI |
| `lando dev-config` | Apply development defaults to `configuration.php`, disable production plugins, use `htaccess.txt` |
| `lando kick-restore` | Restore an Akeeba `.jpa` backup with Kickstart 9.2.0 |
| `lando unite-restore` | Full restore with Unite from a local `.jpa` backup |
| `lando unite-restore-s3` | Full reset and restore from an S3 `.jpa` backup (drops the DB, wipes `www`) |

## Helper scripts

- `config/dev-configuration.sh` rewrites `configuration.php` (keeps `.bak`), sets SMTP to `mailpit:1025`, disables caching/SEF/SSL/gzip, renames known production plugins to `.disabled`, and replaces `.htaccess` with `htaccess.txt`.
- `config/unite-setup.sh`, `config/unite-setup-db.sh`, `config/unite-s3-setup.sh`, `config/remove-unite-files.sh`, and the `joomla-unite_tpl*.xml` templates support the Akeeba restore workflow.

## Destructive commands

`lando unite-restore-s3` drops and recreates the database and deletes everything under the webroot without prompting. Use it only for a deliberate full reset.

## Database anonymization

After restoring a production backup, review `config/db-anonymize.sql` (replace `jos_` with the `$dbprefix` from `configuration.php`) and run `lando db-anonymize`, then `lando db-anonymize --apply`. The profile clears passwords, so reset a local admin password afterwards. See [Pi coding agent integration](../pi-agent.md#database-anonymization-after-a-production-restore).

## Notes

- The webroot is `www`; the VS Code mapping is `/app/www` ↔ `${workspaceRoot}/www`.
- Helper scripts assume the project root is `/app` and the webroot is `/app/www`.
- Akeeba restore commands require network access to download Kickstart or Unite.
- Database credentials are repeated in the `unite-restore` and `unite-restore-s3` tooling commands; keep them in sync with `services.database.creds`.
