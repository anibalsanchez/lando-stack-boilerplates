# WordPress Recipe

`wordpress/` is a self-contained template using Lando's `wordpress` recipe.

## Configuration

- **Recipe:** `wordpress`
- **Webroot:** `www`
- **PHP:** 8.4 on Apache 2.4
- **Database:** MySQL 8.0
- **Services:** `appserver`, `database`, `pma`, `mailpit`

## Setup

```bash
cp -r wordpress/. /path/to/your/project/
cd /path/to/your/project
sed -i 's/<NEW-CONTAINER-NAME>/my-project/g' .lando.yml
lando start
lando install
```

`lando install` runs `config/install_wp.php`, which uses WP-CLI to download WordPress into `www`, writes `wp-config.php` for the Lando database, and installs the site with admin credentials `team@extly.com` / `team@extly.com`.

## Tooling

| Command | Purpose |
| --- | --- |
| `lando install` | Provision WordPress via `config/install_wp.php` |
| `lando wp ...` | WP-CLI provided by the Lando recipe |
| `lando composer ...` | Composer provided by the Lando recipe |

## Database anonymization

After restoring a production backup, review `config/db-anonymize.sql` (change the `wp_` table prefix if needed) and run `lando db-anonymize`, then `lando db-anonymize --apply`. The profile clears passwords, so set a local login with `lando wp user update 1 --user_pass=...` afterwards. See [Pi coding agent integration](../pi-agent.md#database-anonymization-after-a-production-restore).

## Notes

- The webroot is `www`; the VS Code mapping is `/app/www` ↔ `${workspaceRoot}/www`.
- Mail from WordPress is routed through Mailpit via the `mailFrom` configuration.
- Change the admin credentials in `config/install_wp.php` before
  provisioning if you need different local defaults.
