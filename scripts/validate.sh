#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"

echo "==> Validating recipes"
python3 - "$ROOT" <<'PY'
import pathlib
import re
import sys

import yaml

root = pathlib.Path(sys.argv[1])
recipes = {
    "drupal": "web",
    "joomla": "www",
    "lamp": "www",
    "lemp": "www",
    "laravel": "public",
    "wordpress": "www",
}
placeholder = "<NEW-CONTAINER-NAME>"
errors = []


def err(msg):
    errors.append(msg)


def walk_keys(node, path=()):
    if isinstance(node, dict):
        for key, value in node.items():
            yield key, path
            yield from walk_keys(value, path + (key,))
    elif isinstance(node, list):
        for item in node:
            yield from walk_keys(item, path)


configs = {}
for recipe, webroot in recipes.items():
    landofile = root / recipe / ".lando.yml"
    if not landofile.exists():
        err(f"{recipe}: missing .lando.yml")
        continue
    try:
        data = yaml.safe_load(landofile.read_text(encoding="utf-8"))
    except Exception as exc:
        err(f"{recipe}: YAML parse failed: {exc}")
        continue
    if not isinstance(data, dict):
        err(f"{recipe}: .lando.yml is not a mapping")
        continue
    configs[recipe] = data
    config = data.get("config") or {}
    if str(config.get("php")) != "8.4":
        err(f"{recipe}: config.php must be '8.4'")
    if str(config.get("database")) != "mysql:8.0":
        err(f"{recipe}: config.database must be mysql:8.0")
    if config.get("xdebug") is not True:
        err(f"{recipe}: config.xdebug must be true")
    if (config.get("config") or {}).get("php") != "config/php.ini":
        err(f"{recipe}: config.config.php must be config/php.ini")
    if str(config.get("webroot")) != webroot:
        err(f"{recipe}: config.webroot must be {webroot}")
    if data.get("keys") is not False:
        err(f"{recipe}: keys must be false")
    if str(data.get("name")) != placeholder:
        err(f"{recipe}: name must be {placeholder}")

    proxy = data.get("proxy") or {}
    app_proxy_service = "appserver_nginx" if recipe == "lemp" else "appserver"
    expected_proxy = {
        app_proxy_service: placeholder + ".lndo.site",
        "pma": placeholder + "-pma.lndo.site",
        "mailpit": placeholder + "-mailpit.lndo.site",
    }
    for service, host in expected_proxy.items():
        if host not in (proxy.get(service) or []):
            err(f"{recipe}: proxy.{service} must include {host}")

    services = data.get("services") or {}
    for key, key_path in walk_keys(services):
        if key in ("ports", "portforward"):
            err(f"{recipe}: active fixed host port mapping found at services.{'.'.join(key_path + (key,))}")
        if key == "mailhog":
            err(f"{recipe}: mailhog service must not be present")
    appserver = services.get("appserver") or {}
    if appserver.get("ports"):
        err(f"{recipe}: appserver ports must stay commented out")
    database = services.get("database") or {}
    if database.get("portforward") is not None:
        err(f"{recipe}: database portforward must stay commented out")

    mailpit = services.get("mailpit") or {}
    if mailpit.get("type") != "mailpit":
        err(f"{recipe}: services.mailpit.type must be mailpit")
    if "appserver" not in (mailpit.get("mailFrom") or []):
        err(f"{recipe}: services.mailpit.mailFrom must include appserver")

    creds = database.get("creds") or {}
    expected_db = placeholder + "db"
    for field in ("user", "password", "database"):
        if str(creds.get(field)) != expected_db:
            err(f"{recipe}: database creds.{field} must be {expected_db}")

    launch = root / recipe / "vscode" / "launch.json"
    if not launch.exists():
        err(f"{recipe}: missing vscode/launch.json")
    else:
        text = launch.read_text(encoding="utf-8")
        if f'"/app/{webroot}"' not in text:
            err(f"{recipe}: launch.json missing /app/{webroot} mapping")
        if f'"${{workspaceRoot}}/{webroot}"' not in text:
            err(f"{recipe}: launch.json missing ${{workspaceRoot}}/{webroot} mapping")
        if '"port": 9099' not in text:
            err(f"{recipe}: launch.json must use port 9099")

# Canonical php.ini
ini_files = [root / recipe / "config" / "php.ini" for recipe in recipes]
canonical = ini_files[0]
if not canonical.exists():
    err("lamp/config/php.ini is missing")
else:
    canonical_bytes = canonical.read_bytes()
    for recipe in recipes:
        path = root / recipe / "config" / "php.ini"
        if not path.exists():
            err(f"{recipe}: missing config/php.ini")
        elif path.read_bytes() != canonical_bytes:
            err(f"{recipe}: config/php.ini differs from the canonical file")
    ini_text = canonical.read_text(encoding="utf-8")
    required_xdebug = [
        "xdebug.mode = debug",
        "xdebug.start_with_request = yes",
        "xdebug.discover_client_host = true",
        "xdebug.client_port = 9099",
    ]
    for line in required_xdebug:
        if line not in ini_text:
            err(f"php.ini missing required Xdebug setting: {line}")

# Stale references inside recipe folders
old_slug = "lando-lamp-boilerplate"
for recipe in recipes:
    folder = root / recipe
    if not folder.is_dir():
        err(f"missing recipe directory: {recipe}")
        continue
    for path in folder.rglob("*"):
        if not path.is_file():
            continue
        try:
            text = path.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue
        if re.search(r"mailhog", text, re.IGNORECASE):
            err(f"{path.relative_to(root)}: stale mailhog reference")
        if old_slug in text:
            err(f"{path.relative_to(root)}: stale old repository slug")
        if "2012-2025" in text:
            err(f"{path.relative_to(root)}: stale copyright year")

# Unexpected recipe folders
found_lando = {p.parent.name for p in root.glob("*/.lando.yml")}
for name in sorted(found_lando - set(recipes)):
    err(f"unexpected recipe directory with .lando.yml: {name}")

# Required documentation
required_docs = [
    "README.md",
    "AGENTS.md",
    "CONTRIBUTING.md",
    "CHANGELOG.md",
    "docs/customization.md",
    "docs/lando-best-practices.md",
    "docs/troubleshooting.md",
    "docs/migration.md",
    "docs/pi-agent.md",
    "docs/recipes/README.md",
] + [f"docs/recipes/{recipe}.md" for recipe in recipes]
for doc in required_docs:
    if not (root / doc).exists():
        err(f"missing required documentation: {doc}")

readme = (root / "README.md").read_text(encoding="utf-8") if (root / "README.md").exists() else ""
if "# Lando Stack Boilerplates" not in readme:
    err("README.md missing project title")
if readme and "Lando LAMP Boilerplates" in readme.splitlines()[0]:
    err("README.md still has the old title")

pi_base = root / "pi" / ".lando.base.yml"
if not pi_base.exists():
    err("missing pi/.lando.base.yml")
else:
    try:
        pi_data = yaml.safe_load(pi_base.read_text(encoding="utf-8"))
    except Exception as exc:
        err(f"pi/.lando.base.yml: YAML parse failed: {exc}")
    else:
        if not isinstance(pi_data, dict):
            err("pi/.lando.base.yml is not a mapping")
        else:
            pi_tools = pi_data.get("tooling") or {}
            pi_tooling = pi_tools.get("pi") or {}
            if pi_tooling.get("service") != "pi":
                err("pi/.lando.base.yml: tooling.pi.service must be pi")
            db_tooling = pi_tools.get("db-anonymize") or {}
            if db_tooling.get("service") != "appserver":
                err("pi/.lando.base.yml: tooling.db-anonymize.service must be appserver")
            db_cmd = str(db_tooling.get("cmd") or "")
            if "/app/config/db-anonymize.sql" not in db_cmd:
                err("pi/.lando.base.yml: db-anonymize must use /app/config/db-anonymize.sql")
            if "--apply" not in db_cmd:
                err("pi/.lando.base.yml: db-anonymize must require --apply")
            pi_service = (pi_data.get("services") or {}).get("pi") or {}
            if pi_service.get("type") != "node:24":
                err("pi/.lando.base.yml: services.pi.type must be node:24")
            if pi_service.get("build_as_root"):
                err("pi/.lando.base.yml: no network installs in build_as_root")
            pi_overrides = pi_service.get("overrides") or {}
            pi_env = pi_overrides.get("environment") or {}
            expected_env = {
                "PI_CODING_AGENT_DIR": "/home/node/.pi/agent",
                "PI_CODING_AGENT_SESSION_DIR": "/home/node/.pi/tasks",
                "PI_MEMORY_DIR": "/home/node/.pi/agent/memory",
            }
            for key, value in expected_env.items():
                if pi_env.get(key) != value:
                    err(f"pi/.lando.base.yml: {key} must be {value}")
            pi_run = "\n".join(str(cmd) for cmd in (pi_service.get("run") or []))
            for package in [
                "@earendil-works/pi-coding-agent@1.12.0",
                "@colbymchenry/codegraph@1.6.7",
                "@tobilu/qmd@2.9.0",
            ]:
                if package not in pi_run:
                    err(f"pi/.lando.base.yml: run steps must pin {package}")
            masked = set()
            config_mount = False
            certs_mount = False
            for volume in pi_overrides.get("volumes") or []:
                if isinstance(volume, dict) and volume.get("type") == "tmpfs":
                    masked.add(volume.get("target"))
                if isinstance(volume, str) and volume == "${HOME}/.lando/pi:/home/node/.pi":
                    config_mount = True
                if (
                    isinstance(volume, dict)
                    and volume.get("type") == "bind"
                    and volume.get("source") == "${HOME}/.lando/certs"
                    and volume.get("target") == "/lando/certs"
                    and volume.get("read_only") is True
                ):
                    certs_mount = True
            if not { "/user", "/lando"}.issubset(masked):
                err("pi/.lando.base.yml: pi service must mask /user and /lando with tmpfs")
            if not certs_mount:
                err("pi/.lando.base.yml: pi service must mount ~/.lando/certs read-only at /lando/certs")
            if not config_mount:
                err("pi/.lando.base.yml: pi service must mount ~/.lando/pi at /home/node/.pi")

for platform in ["drupal", "joomla", "laravel", "wordpress"]:
    sql_path = root / platform / "config" / "db-anonymize.sql"
    if not sql_path.exists():
        err(f"missing {platform}/config/db-anonymize.sql")
    else:
        sql_text = sql_path.read_text(encoding="utf-8")
        if "START TRANSACTION;" not in sql_text or "COMMIT;" not in sql_text:
            err(f"{platform}/config/db-anonymize.sql must wrap updates in a transaction")

if errors:
    print("Validation failed:")
    for message in errors:
        print(f"  - {message}")
    sys.exit(1)

print(f"  OK: {len(recipes)} recipes and documentation validated")
PY

echo "==> Linting shell scripts"
SHELL_FILES=$(find . -path ./.git -prune -o -name '*.sh' -print)
for file in $SHELL_FILES; do
    shebang=$(head -n 1 "$file")
    case "$shebang" in
        *bash*) bash -n "$file" ;;
        *) sh -n "$file" ;;
    esac
done
echo "  OK: shell syntax"

echo "==> Linting PHP files"
if ! command -v php >/dev/null 2>&1; then
    echo "php is required for validation" >&2
    exit 1
fi
PHP_FILES=$(find . -path ./.git -prune -o -name '*.php' -print)
for file in $PHP_FILES; do
    php -l "$file" >/dev/null
done
echo "  OK: PHP syntax"

echo "Validation passed."
