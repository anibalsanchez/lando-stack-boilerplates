# LAMP Recipe

`lamp/` is the generic PHP 8.4 + Apache + MySQL template using Lando's `lamp` recipe.

## Configuration

- **Recipe:** `lamp`
- **Webroot:** `www`
- **PHP:** 8.4 on Apache 2.4
- **Database:** MySQL 8.0
- **Services:** `appserver`, `database`, `pma`, `mailpit`

## Setup

```bash
cp -r lamp/. /path/to/your/project/
cd /path/to/your/project
sed -i 's/<NEW-CONTAINER-NAME>/my-project/g' .lando.yml
lando start
```

## Notes

- The recipe adds no custom tooling commands; use `lando composer`, `lando php`, `lando mysql`, and the recipe defaults.
- The webroot is `www`; the VS Code mapping is `/app/www` ↔ `${workspaceRoot}/www`.
- Use the [LEMP recipe](lemp.md) when the application requires nginx instead of Apache.
