# LEMP Recipe

`lemp/` is the generic PHP 8.4 + nginx + MySQL template using Lando's `lemp` recipe.

## Configuration

- **Recipe:** `lemp`
- **Webroot:** `www`
- **PHP:** 8.4 on nginx
- **Database:** MySQL 8.0
- **Services:** `appserver` (PHP), `appserver_nginx` (nginx), `database`, `pma`, `mailpit`
- **Proxy:** the application host proxies to `appserver_nginx`

## Setup

```bash
cp -r lemp/. /path/to/your/project/
cd /path/to/your/project
sed -i 's/<NEW-CONTAINER-NAME>/my-project/g' .lando.yml
lando start
```

## Notes

- This recipe is Apache-free: there is no `a2enmod` build step.
- The recipe adds no custom tooling commands; use `lando composer`, `lando php`, `lando mysql`, and the recipe defaults.
- The webroot is `www`; the VS Code mapping is `/app/www` ↔ `${workspaceRoot}/www`.
- Use the [LAMP recipe](lamp.md) when the application requires Apache.
