# Pi Coding Agent Integration

The [`pi/.lando.base.yml`](../pi/.lando.base.yml) fragment adds the [Pi coding agent](https://pi.dev/) to any recipe as a `lando pi` tooling command running inside `appserver`.

Lando loads `.lando.base.yml` before `.lando.yml`, so the fragment stays separate from the recipe and does not need to be repeated in every recipe.

## Assumptions

The following choices fill the blanks left open for this integration:

| Topic | Assumption |
| --- | --- |
| Target service | `appserver` in all six recipes (including LEMP, which also has `appserver_nginx`). |
| Execution mode | In-container `lando pi`; a host-side Pi can still use `lando` commands in the repository. |
| Sharing model | One reusable base fragment copied to the project root as `.lando.base.yml`. |
| Host config path | `~/.pi/agent`, available inside the container as `/user/.pi/agent` through Lando's built-in `$HOME:/user` mount. |
| Config/state | Settings, skills, prompts, extensions, packages, memory, and `auth.json` come from the mounted host config; sessions default to a container-local per-site directory. |
| Secrets | Mounted `auth.json` is the default. Provider API keys can instead be passed through an uncommitted `.lando.local.yml` tooling environment. |
| Node/Pi versions | Node `v24.24.0` and Pi `1.12.0`, installed during the `appserver` build step. |
| Permissions | Lando maps `www-data` to the host UID/GID, so the mounted host config is readable/writable by the container user. |
| Project layout | Every recipe mounts the project root at `/app` and runs on Linux containers (`amd64` or `arm64`). |
| DB anonymization | `lando db-anonymize` runs the shared `pi/db-anonymize.php` script; core user-table profiles are provided for WordPress 6.8+, Joomla, Laravel, and Drupal. |

## Install the fragment

In a project that already uses one of the recipes:

```bash
cp /path/to/lando-stack-boilerplates/pi/.lando.base.yml .lando.base.yml
lando start
```

If the app is already running, apply the build and environment changes with:

```bash
lando rebuild -y
```

The first build downloads Node and installs Pi into `$HOME/.local` inside the `appserver` container. The host `~/.pi/agent` directory is not copied; it is mounted at `/user/.pi/agent` by Lando.

## Minimal per-site override

Only site-specific state belongs in `.lando.local.yml` (keep this file out of version control):

```yaml
services:
  appserver:
    overrides:
      environment:
        PI_CODING_AGENT_SESSION_DIR: /user/.pi/agent/sessions/my-project
```

Without this override, sessions live at `/var/www/.pi-agent/sessions` inside each app container and are isolated from other projects by the container boundary. The override keeps sessions on the host under a project-specific directory and survives `lando rebuild`.

The base fragment already sets `PI_CODING_AGENT_DIR=/user/.pi/agent` and the default session directory, so no `.lando.yml` change is required. Lando also exposes project metadata such as `LANDO_APP_NAME`, `LANDO_WEBROOT`, and `LANDO_INFO`; Pi can read `AGENTS.md`, `.lando.yml`, and the recipe's webroot directly under `/app`.

If the site already has a `tooling.pi` definition, Lando merges it over the base command; changing `cmd` replaces the fragment's command. Keep only the keys your site needs, or disable the inherited command explicitly:

```yaml
tooling:
  pi: disabled
```

## Database anonymization after a production restore

The fragment also adds a `tooling.db-anonymize` command. It only connects to the local Lando database from `LANDO_INFO` and is a dry run unless `--apply` is passed.

Install the shared script once on the host, where Lando exposes it to every container through the existing `/user` mount:

```bash
mkdir -p ~/.pi/agent/lando
cp pi/db-anonymize.php ~/.pi/agent/lando/db-anonymize.php
```

After restoring a production backup into the Lando database:

```bash
# 1. Inspect what would change; this does not modify the database
lando db-anonymize

# 2. Apply the anonymization in a transaction
lando db-anonymize --apply
```

The detected profiles anonymize core user records with deterministic development values (`user<ID>`, `user<ID>@example.test`, `User <ID>`) and a bcrypt development password. The default password is `password`; override it per project in `.lando.local.yml`:

```yaml
tooling:
  db-anonymize:
    env:
      PI_DB_ANONYMIZE_PASSWORD: change-me
```

The auto-detected profiles cover:

| Framework | Tables/fields handled |
| --- | --- |
| WordPress 6.8+ | `users` login, nicename, email, display name, pass; `usermeta` names, email-like keys, descriptions |
| Joomla | `users` name, username, email, password, activation/OTP; clears sessions |
| Laravel | `users` name, email, password, remember token; clears password reset and personal access tokens |
| Drupal | `users_field_data` name, email, pass, init; clears sessions |

For custom tables, extension data, or an unsupported framework, add a project-specific `/app/.lando/db-anonymize.php` script. The wrapper checks `.lando/db-anonymize.php` before the shared host script, so it can run custom SQL with the same `LANDO_INFO` credentials. Examples include Joomla custom fields, Drupal custom user fields, WordPress plugin/order tables, and stored API keys. Review the dry run and keep a backup before applying anonymization; anonymization does not remove secrets from application files, `.env` files, or repository history.

An in-container Pi agent can run the same script directly after a restore:

```bash
php /user/.pi/agent/lando/db-anonymize.php
php /user/.pi/agent/lando/db-anonymize.php --apply
```

A host-side Pi agent can run `lando db-anonymize` in the project directory. Always confirm the target is the local Lando database before using `--apply`; the script uses `LANDO_INFO`'s internal Lando connection and never reads production connection details.

## Rebuild and restart

| Change | Command |
| --- | --- |
| First copy of `.lando.base.yml` | `lando start` |
| Fragment change, build step change, or service environment change | `lando rebuild -y` |
| Only a tooling command changed and it does not appear | `lando --clear` then `lando list` |
| Restart without applying configuration changes | `lando restart` |

`lando restart` does not rerun build steps or apply changed service environment values. Use `lando rebuild -y` for those changes.

## Verification checklist

```bash
# Confirm the tooling route and Pi installation
lando pi --version
lando ssh -s appserver -c 'id -u; id -g; node --version; pi --version'
lando ssh -s appserver -c 'echo "$PI_CODING_AGENT_DIR"; ls -l /user/.pi/agent/auth.json'

# Confirm the session directory is writable
lando ssh -s appserver -c 'mkdir -p "$PI_CODING_AGENT_SESSION_DIR" && touch "$PI_CODING_AGENT_SESSION_DIR/.write-test"'
```

Check that:

- `id -u` and `id -g` inside the container match `id -u` and `id -g` on the host. If they do not, verify that Lando's user permission sweep is enabled and that host file permissions allow access to `~/.pi/agent`.
- `lando pi` appears once in `lando list`, and `lando pi --version` reports the expected version.
- The session directory for each concurrent site is distinct, either through the container-local default or a unique per-site override.
- `auth.json` is readable by the mapped container user; do not make it world-readable to work around UID/GID mismatches.
- Existing `tooling.pi` entries are merged intentionally and do not accidentally replace `service`, `cmd`, or `env`.

## Secrets, permissions, and collisions

- **Auth file:** Pi reads `~/.pi/agent/auth.json` through `/user/.pi/agent/auth.json`. This keeps secrets out of repository files. The mounted config is shared by all projects, so avoid running `pi login` concurrently in multiple containers. Note that Lando mounts the whole `$HOME` directory at `/user`; the fragment only points Pi at `/user/.pi/agent`, but other host home files are visible inside the container as usual for Lando.
- **Environment variables:** If a provider key must be supplied by environment, put it in an uncommitted `.lando.local.yml` under `tooling.pi.env` rather than the shared fragment, so the PHP application does not inherit it. Do not commit secrets.
- **UID/GID:** Lando remaps `www-data` to the host user at startup. Rootless Docker, disabled user permissions, or an SELinux policy that blocks bind mounts can prevent access to the host `~/.pi/agent` files; fix the host mount permissions or mount a dedicated config directory instead of loosening permissions.
- **Symlinks:** Host config entries that are symlinks to paths outside `$HOME` (for example skills or prompts in another workspace directory) are not visible inside the container unless that path is also mounted.
- **Concurrent sites:** Each Lando app has its own container, so container-local sessions and caches do not collide. Shared host config (`settings.json`, packages, memory) is common to all sites; use the per-site `PI_CODING_AGENT_SESSION_DIR` override when sessions must be kept separately on the host.

## Future Lando plugin path

A global `@lando/pi` plugin can later replace the copied base fragment by contributing the same `tooling.pi` route, `appserver` environment values, and build step from an app/plugin hook. This fragment is the compatibility baseline for that plugin: the tooling shape, environment variables, mount assumptions, and per-site session override stay the same.
