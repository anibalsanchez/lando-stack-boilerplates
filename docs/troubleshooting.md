# Troubleshooting

## Mailpit service is missing

The Mailpit integration is a Lando plugin. Install it once per machine:

```bash
lando plugin-add @lando/mailpit
```

Then run `lando rebuild`. If the service still fails to appear, check `lando info` and `lando logs -s mailpit`.

## Port conflicts

By default, recipes do not publish fixed host ports. If you uncommented a mapping such as `8080:80`, `3306`, `1025`, or `6379` and another process is already using it, either pick another host port or comment the mapping out again. Remove or adjust the override in `.lando.local.yml` if you added one there.

Use `lando info` to see the current ports and proxy URLs.

## Proxy hostname does not resolve

Make sure you replaced `<NEW-CONTAINER-NAME>` in `.lando.yml` and ran `lando rebuild`. Each project uses its own hostnames:

- `https://<project>.lndo.site`
- `https://<project>-pma.lndo.site`
- `https://<project>-mailpit.lndo.site`

## Xdebug is not connecting

Confirm all three points:

1. `config/php.ini` has `xdebug.mode = debug`, `xdebug.start_with_request = yes`, and `xdebug.client_port = 9099`.
2. `vscode/launch.json` uses port 9099 and maps the container webroot for the recipe:
   - `/app/web` for Drupal
   - `/app/public` for Laravel
   - `/app/www` for Joomla, LAMP, LEMP, WordPress
3. VS Code is listening with the "Listen for Xdebug" configuration before the request reaches the container.

Rebuild after changing `config/php.ini`: `lando rebuild`.

## Service will not start

Inspect the service logs:

```bash
lando logs
lando logs -s appserver
```

Check that Docker is running and has file-sharing access to the project directory. If the configuration is stale, run `lando rebuild`; to start from a clean state, run `lando destroy` and `lando start`.

## Database connection issues

The database host is `database`, not `localhost`. Credentials are `<project>db` for the database, user, and password. Confirm values with `lando info`. If you changed the database version or credentials, run `lando rebuild`; the database container may need to be recreated.

## Database anonymization fails

`lando db-anonymize` runs `config/db-anonymize.sql` inside `appserver`. If the SQL fails, check the table prefix in the file (`wp_` for WordPress, `jos_` for Joomla), confirm the backup restore finished, and review the table names. Fix the file and run `lando db-anonymize --apply` again. The sample profiles clear passwords; reset a local admin account with the framework CLI after applying them.

## Permission issues

Check that Docker has the required file-sharing permissions for the project directory. Files created inside the container may be owned by the container user; adjust ownership or permissions in your host project as needed.

## Joomla CLI commands fail

Joomla 5 and 6 provide `cli/joomla.php`. Run `lando install` or `lando install-j5` first so the Joomla files exist, then run `lando install-extension` or `lando install-patchtester`. The extension installer expects the package in `www/tmp/`.

Akeeba restore commands need a `.jpa` backup in the webroot and network access to download Kickstart or Unite. `unite-restore-s3` drops the database and wipes `www`; use it deliberately.
