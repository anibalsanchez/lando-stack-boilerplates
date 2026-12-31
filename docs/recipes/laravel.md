# Laravel Recipe

`laravel/` is a self-contained template using Lando's `laravel` recipe with a Redis cache service.

## Configuration

- **Recipe:** `laravel`
- **Webroot:** `public`
- **PHP:** 8.4 on Apache 2.4
- **Database:** MySQL 8.0
- **Cache:** Redis (`config.cache: redis`)
- **Services:** `appserver`, `database`, `pma`, `mailpit`, `cache` (Redis, provided by the recipe)

## Setup

```bash
cp -r laravel/. /path/to/your/project/
cd /path/to/your/project
sed -i 's/<NEW-CONTAINER-NAME>/my-project/g' .lando.yml
lando start
```

## Tooling

The Lando Laravel recipe provides Composer, the Laravel installer, and Artisan tooling (for example `lando composer`, `lando artisan`). The template does not install application dependencies during build.

## Database anonymization

After restoring a production backup, review `config/db-anonymize.sql` and run `lando db-anonymize`, then `lando db-anonymize --apply`. The profile clears passwords, so reset a local password with Artisan afterwards. Uncomment the Sanctum token cleanup line if that table exists. See [Pi coding agent integration](../pi-agent.md#database-anonymization-after-a-production-restore).

## Notes

- The webroot is `public`; the VS Code mapping is `/app/public` ↔ `${workspaceRoot}/public`.
- Redis is reachable from `appserver` as host `cache` on port 6379. No fixed host port mapping is configured by default; uncomment the `cache` snippet in `.lando.yml` or use `.lando.local.yml` if you need host access to port 6379.
- The compact `config/php.ini` matches all other recipes and keeps Xdebug 3 on port 9099.
