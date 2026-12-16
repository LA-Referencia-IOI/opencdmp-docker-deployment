#!/bin/bash
### Perfil prod - LA Referencia. Reemplaza a init-scripts/00-db-init.sql.
###
### Lo ejecuta la imagen oficial de Postgres una sola vez: en el primer arranque,
### cuando la carpeta de datos está vacía. En los arranques siguientes no se ejecuta.
### Si falla a la mitad, hay que borrar la carpeta de datos y volver a arrancar.
###
### Crea un usuario dueño de cada base:
###   KC_DB_USER  -> base "keycloak" (Keycloak)
###   API_DB_USER -> base "opencdmp" (API, notification y annotation)
### Los usuarios y contraseñas llegan del .env a través de docker-compose.lareferencia.yml.
### Las tablas las crean después Keycloak y la API al arrancar.
set -euo pipefail

: "${KC_DB_USER:?}" "${KC_DB_PASSWORD:?}" "${API_DB_USER:?}" "${API_DB_PASSWORD:?}"

# Los valores se pasan como variables de psql (:"..." y :'...'), que se encargan
# de las comillas: no se insertan en el SQL como texto.
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname postgres \
  -v kc_user="$KC_DB_USER" -v kc_pass="$KC_DB_PASSWORD" \
  -v api_user="$API_DB_USER" -v api_pass="$API_DB_PASSWORD" <<'EOSQL'
CREATE ROLE :"kc_user" LOGIN PASSWORD :'kc_pass';
CREATE ROLE :"api_user" LOGIN PASSWORD :'api_pass';

CREATE DATABASE "keycloak" WITH OWNER :"kc_user";

-- Mismas opciones que init-scripts/00-db-init.sql, con dueño propio.
CREATE DATABASE "opencdmp" WITH OWNER :"api_user" TEMPLATE template0 ENCODING 'UTF8' LOCALE_PROVIDER libc LOCALE 'en_US.utf8';

-- Por defecto cualquier usuario puede conectarse a cualquier base. Así cada
-- usuario solo entra en la suya (el dueño y el superusuario siguen pudiendo).
REVOKE CONNECT ON DATABASE "keycloak" FROM PUBLIC;
REVOKE CONNECT ON DATABASE "opencdmp" FROM PUBLIC;
EOSQL

echo "Usuarios y bases de OpenCDMP creados."
