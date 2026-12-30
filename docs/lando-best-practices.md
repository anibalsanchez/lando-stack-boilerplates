# Lando Best Practices

These conventions keep the six recipes predictable and safe to run side by side.

## Pin explicit versions

Do not rely on recipe defaults for PHP or the database. Every `.lando.yml` pins:

- PHP `8.4`
- MySQL `8.4`
- Apache `2.4` for Apache recipes (LEMP uses the recipe's nginx service)

Explicit versions prevent surprise upgrades when Lando updates its defaults. Change a version deliberately and test the application before updating the template.

## Keep one shared baseline

All recipes share the same PHP configuration, database version, proxy pattern, Mailpit service, and Xdebug contract. When changing the baseline, apply it to all six recipes unless a recipe difference is intentional (Drupal webroot `web`, Laravel webroot `public` and Redis cache, Joomla/WordPress helper scripts).

## Namespace proxy hosts

Every recipe proxies its services under the project name:

- `<NEW-CONTAINER-NAME>.lndo.site`
- `<NEW-CONTAINER-NAME>-pma.lndo.site`
- `<NEW-CONTAINER-NAME>-mailpit.lndo.site`

Avoid shared hosts such as `phpmyadmin.lndo.site`; they collide when more than one project is running.

## Avoid fixed host ports by default

Hardcoded ports (`8080:80`, `3306`, `1025`, `6379`) cause conflicts when several local projects run at once. The templates keep these mappings commented in `.lando.yml` for convenience and document `.lando.local.yml` overrides. Use proxy URLs and `lando info` as the default way to reach services.

## Use recipe configuration before service overrides

Set the database type through `config.database` and keep `services` overrides to credentials and intentionally added services. Remove commented legacy snippets instead of carrying dead configuration.

## Keep build steps minimal and offline-friendly

Do not install application dependencies from the network in `build_as_root`. Use the tooling the recipe already provides (`lando composer`, `lando wp`, `lando drush`, `lando artisan`) or run installation commands explicitly. `build_as_root` stays limited to system prerequisites such as Apache modules.

## Mailpit instead of MailHog

MailHog is unmaintained. Mailpit is the current Lando email testing service and is configured in all recipes. The plugin must be installed once per machine:

```bash
lando plugin-add @lando/mailpit
```

## Disable SSH key loading

Every recipe sets `keys: false`. Local recipe containers do not need the host SSH agent unless a project explicitly adds it.

## Keep tooling blocks consistent

Tooling entries use `service`, `description`, and `cmd` consistently. Prefer the recipe's built-in tooling over custom scripts; keep custom helpers only for behavior the recipe does not provide.

## Document changes with the configuration

When changing a recipe baseline or behavior, update the recipe guide, `README.md`, `AGENTS.md`, and `CHANGELOG.md` together. Run `scripts/validate.sh` before committing.
