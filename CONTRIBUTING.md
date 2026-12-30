# Contributing

This repository is a collection of copy-ready Lando recipe templates. Keep recipes parallel: when a baseline changes, apply it to all six recipes unless a difference is intentional and documented.

## Baseline contract

Every recipe must have:

- [ ] Lando 3 compatible `.lando.yml` with the Extly package header (`2012-2026` and `https://github.com/anibalsanchez/lando-stack-boilerplates`)
- [ ] `config.php: "8.4"` and `config.database: mysql:8.0`
- [ ] `keys: false`
- [ ] `recipe` matching the recipe type (`lamp`, `lemp`, `laravel`, `wordpress`, `drupal11`)
- [ ] Webroot `www` (Drupal `web`, Laravel `public`)
- [ ] Proxy hosts: `<NEW-CONTAINER-NAME>.lndo.site`, `<NEW-CONTAINER-NAME>-pma.lndo.site`, `<NEW-CONTAINER-NAME>-mailpit.lndo.site`
- [ ] Services: `appserver`, `database`, `pma`, `mailpit` (`type: mailpit`, `mailFrom: [appserver]`); LEMP adds the nginx service `appserver_nginx` for its application proxy
- [ ] Database credentials using `<NEW-CONTAINER-NAME>db`
- [ ] `config/php.ini` identical across all recipes, with Xdebug 3 `mode=debug`, `start_with_request=yes`, `client_port=9099`
- [ ] `vscode/launch.json` path mapping matching the webroot (see [customization](docs/customization.md#xdebug-and-vs-code))
- [ ] Placeholder `<NEW-CONTAINER-NAME>` used consistently
- [ ] No active fixed host ports; keep them as commented snippets so users can opt in
- [ ] No `mailhog` references or legacy Xdebug/mcrypt/PHP 7.4 comments

## Modifying a recipe

1. Make the change in the recipe folder.
2. Apply the same baseline change to the other recipes if it is shared.
3. Update the affected guide in `docs/recipes/`, `README.md`, and `AGENTS.md`.
4. Add an entry to `CHANGELOG.md` for user-visible changes.
5. Run the validation script.

## Adding a recipe

1. Copy the closest existing recipe as a starting point.
2. Update `.lando.yml` (recipe type, webroot, tooling, header).
3. Add `config/php.ini` (copy the canonical file), `vscode/launch.json` (matching webroot), and the webroot placeholder directory with `.gitkeep`.
4. Add `docs/recipes/<name>.md`, update the README tables, `AGENTS.md`, and this contract.
5. Run validation and smoke-test the new recipe.

## Validation

Run the local validation script (requires Python 3 with PyYAML, PHP, and POSIX shell):

```bash
./scripts/validate.sh
```

It checks YAML parsing, versions, services, proxy hosts, placeholder usage, webroot/VS Code alignment, stale references, shell syntax, and PHP syntax. CI runs the same script on every push and pull request.

## Manual smoke test

When Lando and Docker are available, verify each recipe end to end:

```bash
cp -r <recipe>/. /tmp/lando-smoke-<recipe>/
cd /tmp/lando-smoke-<recipe>
sed -i 's/<NEW-CONTAINER-NAME>/smoke-<recipe>/g' .lando.yml
lando plugin-add @lando/mailpit   # once per machine
lando start
lando info
```

Then:

- Open `https://smoke-<recipe>.lndo.site` and confirm the application responds.
- Open the `-pma` and `-mailpit` proxy URLs.
- Run the recipe's documented tooling command (for example `lando install`, `lando drush status`, `lando artisan --version`, or `lando wp --info`).
- Confirm Xdebug connects on port 9099 from VS Code.
- Run `lando destroy` and remove the temporary directory.

Record explicitly in your change summary which recipes were smoke-tested and which were not if Lando/Docker is unavailable.
