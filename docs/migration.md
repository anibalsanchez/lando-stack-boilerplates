# Migration from Lando LAMP Boilerplates

This release renames the project from **Lando LAMP Boilerplates** (`anibalsanchez/lando-lamp-boilerplate`) to **Lando Stack Boilerplates** (`anibalsanchez/lando-stack-boilerplates`) and aligns all recipes with current Lando practices. The GitHub repository redirect handles the old URL.

If you copied an older recipe into a project, update the copied files using this checklist.

## Required changes

1. **Install the Mailpit plugin** once per machine:

   ```bash
   lando plugin-add @lando/mailpit
   ```

2. **Replace MailHog with Mailpit** in `.lando.yml`:
   - Remove `services.mailhog` and any `mailhog` proxy entry.
   - Add:

     ```yaml
     services:
       mailpit:
         type: mailpit
         mailFrom:
           - appserver
     ```

   - Update the proxy to `<NEW-CONTAINER-NAME>-mailpit.lndo.site`.
   - In Joomla projects, update `$smtphost` in `config/dev-configuration.sh` from `mailhog` to `mailpit` and re-run `lando dev-config` if you use it.
   - Update your copy of `README.md` if it documents `mailhog.lndo.site`.

3. **Update proxy hostnames** to the project-namespaced pattern:
   - Application: `<project>.lndo.site`
   - phpMyAdmin: `<project>-pma.lndo.site` (was `phpmyadmin.lndo.site`)
   - Mailpit: `<project>-mailpit.lndo.site` (was `mailhog.lndo.site`)

4. **Update Drupal webroot** (Drupal projects only):
   - Rename `www/` to `web/`.
   - Set `config.webroot: web`.
   - Update `vscode/launch.json` path mapping from `/app/www` to `/app/web` and `${workspaceRoot}/www` to `${workspaceRoot}/web`.

5. **Update Laravel VS Code mapping** (Laravel projects only):
   - Set path mapping to `/app/public` and `${workspaceRoot}/public`.
   - Update the "Launch Built-in web server" `cwd` to `${workspaceRoot}/public`.

6. **Pin versions explicitly**:
   - `config.php: "8.4"`
   - `config.database: mysql:8.0` (LAMP, Joomla, Drupal, and Laravel previously relied on unversioned or recipe defaults; WordPress already pinned MySQL 8.0)
   - `keys: false` in every recipe (LAMP previously omitted it)

7. **Fixed host ports**:
   - The templates no longer configure fixed host port mappings by default. Add the commented `ports`/`portforward` lines back from the updated `.lando.yml`, or use a `.lando.local.yml` override if you need `http://localhost:8080` or direct host database/mail/Redis access.
   - URLs documented as `http://localhost:8080` should be updated to the project proxy URL unless you re-enable the mapping.

8. **PHP configuration**:
   - Replace the copied `config/php.ini` with the compact template file. It preserves the existing active settings and the Xdebug contract: `mode=debug`, `start_with_request=yes`, `client_port=9099`.
   - If you added custom directives, copy them into the new file before replacing it.

9. **Laravel build step**:
   - Remove any local `build_as_root` command that runs `composer global require laravel/installer`; the Lando Laravel recipe handles Composer and Artisan tooling, and the recipes no longer install packages during build.

## Database anonymization SQL profiles

WordPress, Joomla, Drupal, and Laravel recipes now include `config/db-anonymize.sql`. Copy the matching file into an existing project's `config/` folder to use the `lando db-anonymize` workflow. Review table prefixes and add custom tables before running `lando db-anonymize --apply`; the sample profiles clear passwords.

## New LEMP recipe

Add a LEMP stack by copying `lemp/.` from the updated repository. It uses `recipe: lemp` (nginx), PHP 8.4, MySQL 8.0, Mailpit, phpMyAdmin, and webroot `www`.

## Joomla tooling changes

- `lando install` now installs Joomla 6 (6.2.2) and `lando install-j5` installs Joomla 5 (5.4.12). The old Joomla 3 and 4 alpha commands were removed.
- `lando install-extension` and `lando install-patchtester` now use the core Joomla CLI (`php www/cli/joomla.php extension:install --path=...`). The vendored Joomla 3 extension installer was removed.
- `lando install-patchtester` installs Patch Tester 5.1.0.
- `lando kick-restore` downloads Kickstart 9.2.0.
- Existing restore workflows and `lando dev-config` remain, with SMTP pointed at Mailpit.

## Verification after migrating

```bash
lando rebuild
lando info
lando start
```

Open the application and phpMyAdmin proxy URLs, run your recipe tooling, and confirm Xdebug connects on port 9099.
