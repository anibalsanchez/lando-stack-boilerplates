# Pi Coding Agent Integration

The [`pi/.lando.base.yml`](../pi/.lando.base.yml) fragment adds the [Pi coding agent](https://pi.dev/) to any recipe as an isolated `pi` service and a `lando pi` tooling command. The service uses Lando's `node:24` service type, following the [Pi plain Docker guidance](https://docs.earendil.com/pi/latest/containerization#run-pi-in-plain-docker).

Lando loads `.lando.base.yml` before `.lando.yml`, so the fragment stays separate from the recipe and does not need to be repeated in every recipe.

## Assumptions

The integration assumes:

| Topic | Assumption |
| --- | --- |
| Target service | Isolated `pi` service using Lando `type: node:24`; `appserver` is left unchanged. `lando db-anonymize` still runs in `appserver`. |
| Execution mode | In-container `lando pi` in the `pi` service; a host-side Pi can still use `lando` commands in the repository. |
| Sharing model | One reusable base fragment copied to the project root as `.lando.base.yml`. |
| Host config path | `~/.lando/pi`, mounted only into the `pi` service as `/home/node/.pi`. Pi's agent directory is `/home/node/.pi/agent` (host `~/.lando/pi/agent`). |
| Isolation | The `pi` service masks Lando's `/user` and `/lando` mounts with tmpfs mounts, with host `~/.lando/certs` mapped read-only at `/lando/certs`. The only host project mount is `/app`; the agent config is outside `/app` at `/home/node/.pi`. |
| Config/state | Settings, skills, prompts, extensions, packages, memory, tasks, and `auth.json` come from the mounted host config. |
| Secrets | Mounted `auth.json` and the optional `~/.lando/pi/env` file are the defaults. Provider API keys can instead be passed through an uncommitted `.lando.local.yml` tooling environment. |
| Node/Pi versions | Node 24 supplied by Lando's `node:24` service; Pi `1.12.0`, codegraph `1.6.7`, and qmd `2.9.0` installed in pinned npm `run` steps. No manual Node download is performed. |
| Permissions | Lando maps the `node` service user to the host UID/GID in the `pi` service, so the mounted host config is readable/writable by that service user. |
| Project layout | Every recipe mounts the project root at `/app` and runs on Linux containers (`amd64` or `arm64`). |
| DB anonymization | `lando db-anonymize` runs the project `config/db-anonymize.sql` profile in `appserver`; sample profiles ship with WordPress, Joomla, Laravel, and Drupal. |

## Install the fragment

In a project that already uses one of the recipes:

```bash
mkdir -p ~/.lando/pi/agent
cp /path/to/lando-stack-boilerplates/pi/.lando.base.yml .lando.base.yml
cp /path/to/lando-stack-boilerplates/pi/AGENTS.md AGENTS.md
lando start
```

Copy both files together. `.lando.base.yml` and and `AGENTS.md` live in the project root. Create `~/.lando/pi/agent` before the first start. Lando's CA certificate at `~/.lando/certs/LandoCA.crt` is mapped read-only into the `pi` service so Node does not warn about a missing `NODE_EXTRA_CA_CERTS` file. If your host has no CA yet, start any Lando app once to generate it. If the app is already running, apply the build and environment changes with:

```bash
lando rebuild -y
```

The `node:24` image supplies Node, npm, make, git, and basic build tools. The `run` steps install Pi and the optional npm tools into the container's npm global prefix. They also:

- Add a guarded `source /home/node/.pi/env` line to `/home/node/.bashrc` when the file is present.
- Run `npm install` in `/home/node/.pi/agent/npm` only when that directory has a `package.json`.

The `pi` service does not use a PHP image. The host `~/.lando/pi` directory is not copied; it is mounted at `/home/node/.pi` in the `pi` container only.

## Isolation boundary

Lando adds a `$HOME:/user` mount to every service by default. The `pi` service overrides the target paths of `/user` and `/lando` with tmpfs volumes, so Pi cannot browse the rest of the host home directory or `~/.lando`. The only exceptions are the `~/.lando/pi` subdirectory, mounted at `/home/node/.pi` for Pi's config, auth, tasks, and memory, and `~/.lando/certs`, mounted read-only at `/lando/certs` so Node can load Lando's CA certificate.

What remains visible inside the `pi` container:

- `/app`: the project root.
- `/home/node/.pi`: host `~/.lando/pi`, for Pi's configuration and authentication.
- `/lando/certs`: host `~/.lando/certs`, read-only, for Lando's CA certificate.
- The container's own system binaries and runtime files, needed to run Pi and Node.

`/app/.pi-agent` is not created by this fragment, so no `.gitignore` entry is needed for the mounted config.

## Minimal per-site override

Only site-specific state belongs in `.lando.local.yml` (keep this file out of version control). The default session directory is shared by all projects that use the same host config. Use a unique per-site directory to keep tasks and sessions separate:

```yaml
services:
  pi:
    overrides:
      environment:
        PI_CODING_AGENT_SESSION_DIR: /home/node/.pi/tasks/my-project
```

That path maps to host `~/.lando/pi/tasks/my-project` and survives `lando rebuild`. Without the override, sessions live in `/home/node/.pi/tasks` and are shared across projects; two sites can see each other's sessions.

The base fragment sets `PI_CODING_AGENT_DIR=/home/node/.pi/agent`, `PI_CODING_AGENT_SESSION_DIR=/home/node/.pi/tasks`, and `PI_MEMORY_DIR=/home/node/.pi/agent/memory`. No `.lando.yml` change is required. Lando also exposes project metadata such as `LANDO_APP_NAME`, `LANDO_WEBROOT`, and `LANDO_INFO`; Pi can read `AGENTS.md`, `.lando.yml`, and the recipe's webroot directly under `/app`.

If the site already has a `tooling.pi` definition, Lando merges it over the base command; changing `cmd` replaces the fragment's command. Keep only the keys your site needs, or disable the inherited command explicitly:

```yaml
tooling:
  pi: disabled
```

The `lando pi` command sources `/home/node/.pi/env` before starting Pi when that file exists. The file is optional; create it on the host at `~/.lando/pi/env` for provider keys or shell variables. Use `export KEY=value` or plain `KEY=value` assignments.

## Database anonymization after a production restore

The WordPress, Joomla, Laravel, and Drupal recipe folders ship a sample `config/db-anonymize.sql` profile. The file is copied with the recipe and runs against the local Lando database from `appserver`, where the MySQL client and PHP are available. The isolated `pi` node container is not involved.

After restoring a production backup into the Lando database:

1. Review `config/db-anonymize.sql` and adjust the table prefix or add project-specific updates where noted.
1. Run `lando db-anonymize` to print the active SQL profile without changing data.
1. Run `lando db-anonymize --apply` to execute the profile in a transaction.

```bash
lando db-anonymize          # prints the SQL profile path; no data changes
lando db-anonymize --apply  # runs the profile against the local Lando database
```

The sample profiles anonymize core user records with deterministic development values (`user<ID>`, `user<ID>@example.test`, `User <ID>`):

| Framework | Tables/fields handled |
| --- | --- |
| WordPress | `wp_users` login, nicename, email, display name, pass; `wp_usermeta` names, email-like keys, descriptions; clears activation key and URL |
| Joomla | `jos_users` name, username, email, password, activation/OTP; clears `jos_session` |
| Laravel | `users` name, email, password, remember token; clears `password_reset_tokens`; optional Sanctum token cleanup is commented |
| Drupal 11 | `users_field_data` name, mail, pass, init; clears `sessions` |

The SQL profiles clear passwords instead of generating new ones, so the SQL stays simple and no production credential remains. Reset a local admin password with the framework CLI after applying the profile. Table prefixes are editable in the SQL files; WordPress defaults to `wp_` and Joomla to `jos_`. LAMP and LEMP are generic recipes and have no framework profile; add `config/db-anonymize.sql` if needed.

For custom tables, extension data, or additional PII, append SQL inside the transaction in `config/db-anonymize.sql`. Examples include Joomla custom fields, Drupal custom user fields, WordPress plugin/order tables, and stored API keys. Keep a backup before applying anonymization; anonymization does not remove secrets from application files, `.env` files, or repository history. Always confirm the target is the local Lando database; the command reads only `LANDO_INFO`'s internal Lando connection and never production connection details.

## Rebuild and restart

| Change | Command |
| --- | --- |
| First copy of `.lando.base.yml` | `lando start` |
| Fragment change, `run` step change, or service environment change | `lando rebuild -y` |
| Only a tooling command changed and it does not appear | `lando --clear` then `lando list` |
| Restart without applying configuration changes | `lando restart` |

`lando restart` does not rerun `run` steps or apply changed service environment values. Use `lando rebuild -y` for those changes. If you change `~/.lando/pi/agent/npm/package.json` after the first start, rerun `npm install` in that directory inside the container or rebuild.

## Verification checklist

```bash
# Confirm the tooling route and Pi installation
lando pi --version
lando ssh -s pi -c 'id -u; id -g; node --version; pi --version'
lando ssh -s pi -c 'echo "$PI_CODING_AGENT_DIR"; ls -l /home/node/.pi/agent/auth.json'

# Confirm the isolation boundary: /user must be empty and /lando only holds certs
lando ssh -s pi -c 'ls -A /user; ls -A /lando; test -r /lando/certs/LandoCA.crt'

# Confirm the host config mount is visible, not under /app
lando ssh -s pi -c 'ls -A /home/node/.pi; test ! -e /app/.pi-agent'

# Confirm the session directory is writable
lando ssh -s pi -c 'mkdir -p "$PI_CODING_AGENT_SESSION_DIR" && touch "$PI_CODING_AGENT_SESSION_DIR/.write-test"'
```

Check that:

- `id -u` and `id -g` inside the `pi` container match `id -u` and `id -g` on the host. If they do not, verify that Lando's user permission sweep is enabled and that host file permissions allow access to `~/.lando/pi`.
- `ls -A /user` prints nothing, and `ls -A /lando` prints only `certs`. If anything else appears, another mount source is exposing the host home directory and the isolation is incomplete. `test -r /lando/certs/LandoCA.crt` succeeds and Node starts without the missing-certificate warning.
- `lando pi` appears once in `lando list`, and `lando pi --version` reports the expected version.
- The session directory for each concurrent site is distinct; use a unique `PI_CODING_AGENT_SESSION_DIR` override when multiple sites share `~/.lando/pi`.
- `auth.json` is readable by the mapped container user; do not make it world-readable to work around UID/GID mismatches.
- Existing `tooling.pi` entries are merged intentionally and do not accidentally replace `service`, `cmd`, or `env`.

## Secrets, permissions, and collisions

- **Auth file:** Pi reads `~/.lando/pi/agent/auth.json` through `/home/node/.pi/agent/auth.json` inside its service. This keeps secrets out of repository files. The mounted config is shared by all projects, so avoid running `pi login` concurrently in multiple containers.
- **Environment file:** `~/.lando/pi/env` is sourced by `lando pi` and interactive `pi-ssh` shells when present. Do not commit it. If you prefer Lando environment variables, put provider keys in an uncommitted `.lando.local.yml` under `tooling.pi.env` rather than the shared fragment, so the PHP application does not inherit them.
- **Home isolation:** The `pi` service replaces Lando's `/user` and `/lando` mounts with tmpfs mounts. Only `~/.lando/pi` (at `/home/node/.pi`) and `~/.lando/certs` (read-only at `/lando/certs`) are mounted from the host home directory.
- **UID/GID:** Lando remaps the `node` service user to the host user at startup. Rootless Docker, disabled user permissions, or an SELinux policy that blocks bind mounts can prevent access to the host `~/.lando/pi` files; fix the host mount permissions or mount a dedicated config directory instead of loosening permissions.
- **Config path portability:** The volume source uses `${HOME}/.lando/pi`. On hosts where Docker Compose does not expand `${HOME}`, override the `/home/node/.pi` volume source in `.lando.local.yml` with the absolute host path. Make sure `~/.lando/pi` exists before starting the app.
- **Symlinks:** Host config entries that are symlinks to paths outside `~/.lando/pi` (for example skills or prompts in another workspace directory) are not visible inside the container unless that path is also mounted.
- **Concurrent sites:** Each Lando app has its own container, so container-local state does not collide. The host `~/.lando/pi` directory is shared across sites, including sessions at `/home/node/.pi/tasks` by default; use the per-site `PI_CODING_AGENT_SESSION_DIR` override to keep sessions separate.

## Future Lando plugin path

A global `@lando/pi` plugin can later replace the copied base fragment by
contributing the same isolated `pi` service, `tooling.pi` route, environment
values, masked mounts, and `run` steps from an app/plugin hook. This fragment
is the compatibility baseline for that plugin: the tooling shape, environment
variables, mount assumptions, and per-site session override stay the same.
