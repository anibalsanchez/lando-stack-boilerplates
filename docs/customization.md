# Customization

Recipes are copied templates. Customize the copy in your project, not the template repository.

## Replace the placeholder

Every recipe uses the literal `<NEW-CONTAINER-NAME>` in `.lando.yml` for the container name, proxy hosts, and database credentials:

```bash
sed -i 's/<NEW-CONTAINER-NAME>/my-project/g' .lando.yml
```

Use lowercase letters, digits, and hyphens for the project name. The same value appears in Joomla tooling commands where the database name is required.

## Change PHP or MySQL versions

Versions are pinned explicitly in `config:` of each `.lando.yml`:

```yaml
config:
  php: "8.4"
  database: mysql:8.0
```

Change the version string and run `lando rebuild`. Pick versions supported by the application and by the Lando service. PHP 8.4 and MySQL 8.0 are the verified baseline for all six recipes.

## Use a different database backend

Recipe config supports `mysql`, `mariadb`, and `postgres` with an optional version. Update `config.database` and the Lando database credentials in `services.database` together. The Joomla restore tooling also passes the database name explicitly; replace it there as well.

## Proxy hostnames

Proxy hosts are namespaced by project to avoid collisions when several recipes run at once:

| Service | Host |
| --- | --- |
| Application | `<NEW-CONTAINER-NAME>.lndo.site` |
| phpMyAdmin | `<NEW-CONTAINER-NAME>-pma.lndo.site` |
| Mailpit | `<NEW-CONTAINER-NAME>-mailpit.lndo.site` |

Edit the top-level `proxy:` block to use different hostnames.

## Fixed host ports

Fixed host ports are kept as commented blocks in `.lando.yml` so they can be enabled when needed:

- `services.appserver`: `ports: - "8080:80"`
- `services.database`: `portforward: 3306`
- `services.mailpit`: `portforward: 1025`
- Laravel `services.cache`: `portforward: 6379`

Uncomment them, or prefer a project-local `.lando.local.yml` override that is not committed to your application repository:

```yaml
services:
  appserver:
    ports:
      - "8080:80"
  database:
    portforward: 3306
```

Run `lando rebuild` after changing service configuration. `lando info` shows the active URLs and ports.

## Email testing

All recipes use the Mailpit Lando plugin for email testing. Install it once per machine:

```bash
lando plugin-add @lando/mailpit
```

Every recipe sends mail from `appserver` to the Mailpit service, with the web UI at `<project>-mailpit.lndo.site`. PHP `mail()` works through the `mailFrom` configuration. Joomla's `lando dev-config` points SMTP at `mailpit:1025`.

## PHP configuration

Each recipe ships the same compact `config/php.ini`, mounted through the `config.config.php` setting in `.lando.yml`. It sets memory and upload limits, error handling, session defaults, and the Xdebug 3 configuration:

```ini
[XDebug]
xdebug.mode = debug
xdebug.start_with_request = yes
xdebug.discover_client_host = true
xdebug.client_port = 9099
```

Add project-specific overrides to your copy of `config/php.ini` and run `lando rebuild`.

## Database anonymization

WordPress, Joomla, Drupal, and Laravel recipes include `config/db-anonymize.sql`. Review the table names and add project-specific SQL before applying it:

```bash
lando db-anonymize          # prints the SQL profile path; no data changes
lando db-anonymize --apply  # runs the profile against the local Lando database
```

The sample profiles clear passwords, so reset a local admin password after applying one. See [Pi coding agent integration](pi-agent.md#database-anonymization-after-a-production-restore) for table details and prefix notes.

## Xdebug and VS Code

Xdebug listens on port 9099 with `start_with_request=yes`. Copy `vscode/launch.json` to `.vscode/launch.json` in your project (or merge its configurations) and keep the path mapping aligned with the recipe webroot:

| Recipe | Container path | Workspace path |
| --- | --- | --- |
| `drupal/` | `/app/web` | `${workspaceRoot}/web` |
| `laravel/` | `/app/public` | `${workspaceRoot}/public` |
| `joomla/`, `lamp/`, `lemp/`, `wordpress/` | `/app/www` | `${workspaceRoot}/www` |

## Joomla defaults

Joomla ships `config/defaults.env`, loaded through `env_file`. Add environment values there for the workspace if needed. Joomla helper scripts run inside `appserver` and assume the project root is `/app` with the webroot at `/app/www`.
