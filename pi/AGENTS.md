# AGENTS.md — Lando Dev tools container

Working contract for AI agents running inside the Lando Dev tools container (`pi`) on any project.
Written for this runtime, not for one repository: the project brings its own
`AGENTS.md` and conventions; this file says how the container shapes your work.

## Where you are

- You run inside an isolated container beside the project. The project root is
  `/app`; edits there are the deliverable.
- Available: `node`, `npm`, `git`, `python3`, `pi`. Not available: `php`,
  `composer`, `mysql`, the container orchestration CLI, and `docker`.
- When a task needs a tool the container lacks, name the exact command the user
  must run outside the container and stop there — do not simulate its output.
- Writable host paths are `/app` and `/home/node/.pi`. Host `~/.lando/certs`
  is mounted read-only at `/lando/certs` for Lando's CA certificate. There is
  no orchestrator socket and no general host home mounted. Work in the project;
  never probe, scan, or attempt to reach the host or other services.

## Boundaries

- Keep writes inside `/app`, plus `/home/node/.pi` for your own config and
  memory. Other top-level paths are managed by Lando; leave them untouched.
- `/home/node/.pi/env` holds provider API keys. Never print, commit, or copy it
  into the project, logs, or URLs.
- `/home/node/.pi` persists across rebuilds; `/app` is the project every run.

## How to work

- Start from the project's own instructions (`AGENTS.md`, `README`, config
  files) and let the surrounding code set style, layering, and commit shape.
- Prefer the smallest complete change: the root cause fixed once, with the
  callers and tests it breaks.
- Run every check available here (language runtimes present, parsers such as
  `python3 -c "import json…"` / `yaml.safe_load`, `sh -n` for shell). Then say
  plainly what could not be checked because it needs the host — which command,
  and what the result would prove.
- Report results as: files changed → what you verified → what still needs a
  host command. That list is the completion criterion; leave it empty rather
  than assume a check passed.

## Data and secrets

- Local dev credentials are throwaway and belong in project config. Real
  credentials, production data, dumps, and backups never enter the repository
  or chat output; anonymize any restored production data before sharing it.
