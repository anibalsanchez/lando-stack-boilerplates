# Drupal Recipe

`drupal/` is a self-contained template using Lando's `drupal11` recipe.

## Configuration

- **Recipe:** `drupal11`
- **Webroot:** `web`
- **PHP:** 8.4 on Apache 2.4
- **Database:** MySQL 8.0
- **Services:** `appserver`, `database`, `pma`, `mailpit`

The `web/` webroot matches the Drupal 11 Composer scaffold.

## Setup

```bash
cp -r drupal/. /path/to/your/project/
cd /path/to/your/project
sed -i 's/<NEW-CONTAINER-NAME>/my-project/g' .lando.yml
lando start
```

## Tooling

The `drupal11` Lando recipe provides Composer and drush tooling (for example `lando composer` and `lando drush`). No custom tooling commands are added in this template.

## Notes

- The VS Code mapping is `/app/web` ↔ `${workspaceRoot}/web`.
- The compact `config/php.ini` matches all other recipes and keeps Xdebug 3 on port 9099.
