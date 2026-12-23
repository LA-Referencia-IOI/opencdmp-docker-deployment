# OpenCDMP – LA Referencia

Instalación de OpenCDMP 2.0.3 basado en el repositorio oficial
[OpenCDMP/docker-deployment](https://github.com/OpenCDMP/docker-deployment). 

Cambios respecto al original:

- **Un archivo de compose**, `docker-compose.lareferencia.yml`. Setteando en el  `.env`  con `COMPOSE_FILE`.
- **Configuración con el perfil `prod`**: los archivos `*-prod.*` sustituyen a los `*-test.*`.
- **Variables de la instalación está en `.env`**.
- **Pensado para funcionar detrás de un reverse proxy**. Ver [docs/proxy-externo.md](docs/proxy-externo.md).
- **Depósito en Dataverse y DSpace.** Zenodo está desactivado.
- **Correo de pruebas con Mailpit** en desarrollo. Arranca con `COMPOSE_PROFILES=dev`.

## Archivos en uso

```
.
├── .env                                   # var y secrets
├── .env.example                           # var y secrets
├── .gitignore
├── docker-compose.lareferencia.yml
├── docker-compose.arm.yml                 # solo ARM
├── arm/Dockerfile                         # imágenes para ARM
├── README-LAREFERENCIA.md
├── docs/
│   └── proxy-externo.md                   # Nginx Proxy Manager / Nginx
├── config-files/
│   ├── elk/elasticsearch/
│   │   ├── elasticsearch.yml
│   │   ├── index_init-prod.sh             # usuario y rol de la API en Elasticsearch
│   │   └── log4j2.properties
│   ├── keycloak/
│   │   ├── imports/
│   │   │   └── OpenCDMP-realm-prod.json   # realm; se importa en el primer arranque
│   │   └── realm-settings-prod.sh         # aplica los REALM_* del .env en cada arranque
│   ├── opencdmp/
│   │   ├── annotation/
│   │   │   ├── config/
│   │   │   │   ├── app-prod.env
│   │   │   │   ├── idpclaims-prod.yml
│   │   │   │   └── permissions-prod.yml
│   │   │   └── messages/
│   │   ├── backend/
│   │   │   ├── config/
│   │   │   │   ├── app-prod.env
│   │   │   │   ├── deposit-prod.yml       # repositorios de depósito: Dataverse y DSpace
│   │   │   │   ├── evaluator-prod.yml
│   │   │   │   └── file-transformer-prod.yml
│   │   │   └── material/                  # About, FAQ, guía, glosario, términos, cookies
│   │   ├── dataverse/config/app-prod.env
│   │   ├── dspace/config/app-prod.env
│   │   ├── evaluator-rda-madmp/config/app-prod.env
│   │   ├── file-transformer-docx/config/app-prod.env
│   │   ├── file-transformer-rda-json/
│   │   │   ├── config/app-prod.env
│   │   │   └── internal/rda-lang-map.json
│   │   ├── frontend/
│   │   │   ├── nginx.conf
│   │   │   └── WebAppNginx.conf
│   │   └── notification/
│   │       ├── config/
│   │       │   ├── app-prod.env
│   │       │   ├── idpclaims-prod.yml
│   │       │   ├── notification-prod.yml
│   │       │   └── permissions-prod.yml
│   │       ├── messages/
│   │       └── notification_templates/    # correos y avisos dentro de la aplicación
│   ├── postgres/init-scripts-prod/
│   │   └── 00-db-init.sh                  # usuarios y bases; solo se ejecuta con la base vacía
│   └── proxy/
│       ├── nginx.conf
│       └── ProxyNginx-prod.conf           # nginx interno, el destino del proxy externo
├── storage/                               # datos de Postgres, Elasticsearch, RabbitMQ, Mailpit y archivos subidos
└── logs/
```

## Archivos del proyecto original, no se usan

Se conservan para facilitar las actualizaciones y comparar cambios. Los marcados con
**[secrets]** contienen contraseñas o secrets de ejemplo del demo dev oficial.

```
.
├── docker-compose.yml
├── docker-compose.override.yml
├── README.md                              # README del repositorio oficial
└── config-files/
    ├── elk/elasticsearch/index_init.sh
    ├── keycloak/
    │   ├── keycloak.env                   [secrets]
    │   └── imports/OpenCDMP-realm.json    [secrets]
    ├── opencdmp/
    │   ├── annotation/config/
    │   │   ├── app-test.env               [secrets]
    │   │   ├── idpclaims-test.yml
    │   │   └── permissions-test.yml
    │   ├── backend/config/
    │   │   ├── app-test.env               [secrets]
    │   │   ├── deposit-test.yml
    │   │   ├── evaluator-test.yml
    │   │   └── file-transformer-test.yml
    │   ├── evaluator-rda-madmp/config/app-test.env
    │   ├── file-transformer-docx/
    │   │   ├── config/app-test.env
    │   │   └── pidLinks.json              # igual a la lista que trae la imagen, que es la que se usa
    │   ├── file-transformer-rda-json/config/app-test.env
    │   ├── notification/config/
    │   │   ├── app-test.env               [secrets]
    │   │   ├── idpclaims-test.yml
    │   │   ├── notification-test.yml
    │   │   └── permissions-test.yml
    │   └── zenodo/config/
    │       ├── app-test.env               [secrets]
    │       └── app-prod.env               # creado para LA Referencia; Zenodo está desactivado
    ├── postgres/
    │   ├── postgres.env                   [secrets]
    │   └── init-scripts/00-db-init.sql
    ├── proxy/ProxyNginx.conf
    └── rabbitmq/rabbitmq.env              [secrets]
```


## Correo: Mailpit para dev, credenciales SMTP en producción

Con `COMPOSE_PROFILES=dev` en el `.env` arranca también `opencdmp.mailpit`.  Escucha en `127.0.0.1:8025` del servidor. Para verla desde otra máquina:

```bash
ssh -L 8025:127.0.0.1:8025 <usuario>@<servidor>
```


**En producción**, en el `.env`:

- Comentar `COMPOSE_PROFILES=dev`. 
- Configurar las variables en `MAIL_*` el SMTP real. 

Keycloak solo toma el SMTP al importar el realm, en el primer arranque. Si el realm ya se creó
con Mailpit, cámbialo en la consola: realm **OpenCDMP > Realm settings > Email**. El servicio
notification, en cambio, lee `MAIL_*` en cada arranque.

## Configuraciones generales

Se configuran en el `.env`. Si una variable falta, se usa el valor por defecto.

- **Realm (`REALM_*`):** `opencdmp.keycloak.setup` los aplica en cada `docker compose up -d`.
  Si se cambian en la consola de Keycloak, el siguiente arranque vuelve a dejar los del `.env`.
- **API y proxy:** se aplican al recrear el contenedor con `docker compose up -d`.

| Variable | Por defecto | Posibles valores | Descripción |
|---|---|---|---|
| `REALM_REGISTRATION_ALLOWED` | `false` | `true`, `false` | Registro libre de cuentas desde el login. |
| `REALM_VERIFY_EMAIL` | `false` | `true`, `false` | Exige confirmar el correo antes de entrar. Requiere SMTP. |
| `REALM_RESET_PASSWORD_ALLOWED` | `true` | `true`, `false` | Muestra "¿Olvidaste tu contraseña?" en el login. Requiere SMTP. |
| `REALM_INTERNATIONALIZATION_ENABLED` | `true` | `true`, `false` | Selector de idioma en el login. |
| `REALM_SUPPORTED_LOCALES` | `es,pt-BR,en` | Códigos separados por comas: `es`, `pt-BR`, `pt`, `en`, `fr`... | Idiomas del login. |
| `REALM_DEFAULT_LOCALE` | `es` | Uno de `REALM_SUPPORTED_LOCALES` | Idioma inicial del login. |
| `SWAGGER_ENABLED` | `false` | `true`, `false` | Publica la documentación de la API en `/api/swagger-ui`. |
| `UPDATE_CHECK_ENABLED` | `false` | `true`, `false` | Consulta a diario `updates.opencdmp.eu` si hay una versión nueva. Envía el identificador de la instalación, la versión, la URL y contadores de uso. |
| `MULTIPART_MAX_FILE_SIZE` | `100MB` | Número y unidad sin espacio (`KB`, `MB`, `GB`) | Tamaño máximo de un archivo subido a la API. |
| `MULTIPART_MAX_REQUEST_SIZE` | `100MB` | Igual que la anterior | Tamaño máximo de la petición completa. Igual o mayor que `MULTIPART_MAX_FILE_SIZE`. |
| `PROXY_CLIENT_MAX_BODY_SIZE` | `1150m` | Número y unidad (`m`, `g`); `0` sin límite | Límite de subida del nginx interno. El proxy externo debe aceptar lo mismo o más (ver [docs/proxy-externo.md](docs/proxy-externo.md)). |

## Seguridad del realm

`OpenCDMP-realm-prod.json` la aplica al importarse en el primer arranque:

- **Fuerza bruta:** 10 fallos bloquean la cuenta 1 minuto, y la espera crece hasta 15 si sigue
  fallando. Dos fallos en menos de 1 segundo también bloquean 1 minuto. Aplica también al usuario
  de la API (`KEYCLOAK_API_USER`).
- **Contraseñas:** al menos 12 caracteres, distintas del usuario y del correo.
  Deben actualizarse en el primer inicio de sesión.
- **Cliente `swagger`:** no acepta usuario y contraseña directos. Swagger UI inicia sesión por
  redirección.

Una ves iniciado, los ajustes se pueden cambiar en la consola: *Realm
settings > Security defenses*, *Authentication > Policies* y *Clients > swagger*.

## Levantar el proyecto

Los comandos se ejecutan en la carpeta del proyecto. No hace falta `-f`: el `.env` indica el
compose con `COMPOSE_FILE`.

### Primera vez

```bash
cp .env.example .env
chmod 600 .env
```

Completa el `.env`:

- Reemplaza cada `__SECRETO__` con `openssl rand -hex 24`, y la clave y el IV con los comandos
  de su comentario. El formato hexadecimal evita `$`, comillas y barras invertidas, que rompen
  el `.env` o el JSON del realm.
- `OPENCDMP_HOST`, `OPENCDMP_URL`, `OPENCDMP_ADMIN_EMAIL`, `CONTACT_SUPPORT_EMAIL_ADDRESS` y el correo.
- En producción, comenta `COMPOSE_PROFILES=dev`.

En un servidor ARM, sigue los pasos de [Servidor ARM](#servidor-arm).
Para AMD,

```bash
docker compose pull
docker compose up -d
docker compose ps -a
```

Después, entra en `https://<OPENCDMP_HOST>` con `OPENCDMP_ADMIN_EMAIL` y
`OPENCDMP_ADMIN_PASSWORD`. Keycloak pide cambiar la contraseña.

### Servidor ARM

Las imágenes de OpenCDMP, notification, etc solo existen para AMD.
`arm/Dockerfile` copia el prog de cada imagen oficial sobre una base ARM, no edita nada.

1. Comprueba que el servidor sea ARM de 64 bits. 

   ```bash
   uname -m
   ```

2. En el `.env`, agrega el segundo archivo a `COMPOSE_FILE`:

   ```bash
   COMPOSE_FILE=docker-compose.lareferencia.yml:docker-compose.arm.yml
   ```

3. Construye las imágenes y levanta el proyecto:

   ```bash
   docker compose up -d --build
   docker compose ps -a
   ```

Para actualizar, cambia las versiones (`*_TAG`) en el `.env` y repite el paso 3.

## Conectar Dataverse y DSpace

1. Completa en el `.env` las secciones *Dataverse* y *DSpace*. Los requisitos de cada cuenta
   están en sus comentarios.
2. Aplica los cambios. Solo se recrean `opencdmp.dataverse` y `opencdmp.dspace`.

   ```bash
   docker compose up -d
   docker compose ps opencdmp.dataverse opencdmp.dspace
   ```

   Esperar el `healthy`.
3. Compruebar la conexión desde los contenedores.

   **Dataverse:** token y colección. Los dos deben responder `"status":"OK"`.

   ```bash
   docker compose exec opencdmp.dataverse sh -c 'curl -sS -H "X-Dataverse-key: $DEPOSIT_DATAVERSE_ACCESS_TOKEN" "${DEPOSIT_DATAVERSE_URL}users/:me"'
   ```

   ```bash
   docker compose exec opencdmp.dataverse sh -c 'curl -sS -H "X-Dataverse-key: $DEPOSIT_DATAVERSE_ACCESS_TOKEN" "${DEPOSIT_DATAVERSE_URL}dataverses/$DEPOSIT_DATAVERSE_HOST"'
   ```

   **DSpace:** inicio de sesión y colección. Debe mostrar `200` y el nombre de la colección.

   ```bash
   docker compose exec opencdmp.dspace sh -c '
   c=/tmp/csrf; u=$DEPOSIT_DSPACE_URL
   t=$(curl -sS -c $c -D - -o /dev/null "${u}security/csrf" | tr -d "\r" | sed -n "s/^dspace-xsrf-token: //Ip")
   r=$(curl -sS -b $c -D - -o /dev/null -H "X-XSRF-TOKEN: $t" --data-urlencode "user=$DEPOSIT_DSPACE_USERNAME" --data-urlencode "password=$DEPOSIT_DSPACE_PASSWORD" "${u}authn/login" | tr -d "\r")
   echo "$r" | head -1
   curl -sS -H "$(echo "$r" | grep -i "^authorization:")" "${u}core/collections/$DEPOSIT_DSPACE_COLLECTION_ID" | grep -o "\"name\" *: *\"[^\"]*\"" | head -1
   rm -f $c'
   ```

4. Deposita un plan de prueba en cada repositorio desde OpenCDMP. El depósito crea registros
   reales: usa colecciones de prueba. Si falla, revisar los logs.

## Después del primer arranque: administración de Keycloak

### Administrador permanente

`KEYCLOAK_ADMIN_USER` es un administrador **temporal** del realm `master`. Keycloak lo crea en el
primer arranque y lo marca como tal en la consola.

1. Entra en `https://<OPENCDMP_HOST>/auth/admin` con ese usuario y su contraseña.
2. En el realm **master**, ve a **Users > Create user** y crea el usuario.
3. En la pestaña **Credentials**, asígnale una contraseña con **Temporary** desactivado.
4. En **Role mapping > Assign role**, filtra por roles del realm y asigna `admin`.
5. Cierra la sesión, entra con el usuario nuevo y borra el temporal en **Users**.

Despues de esto, `KEYCLOAK_ADMIN_USER` y `KEYCLOAK_ADMIN_PASSWORD` del `.env` ya no tienen efecto.

### Restringir la consola por IP

Se restringe en el nginx interno. Dentro de `location /auth/` de `config-files/proxy/ProxyNginx-prod.conf`,
después de sus `proxy_redirect`, añade:

```nginx
        location ~ ^/auth/(admin|realms/master)/ {
            allow 172.16.0.0/12;     # contenedores de OpenCDMP
            allow 198.51.100.20;     # Asignar IP de administración
            deny  all;
            set $destino http://opencdmp.keycloak:8080;
            proxy_pass $destino;
        }
```

Después reinicia `opencdmp.proxy`.

- **Permitir `172.16.0.0/12`:** la API gestiona los usuarios de OpenCDMP con la
  API de administración de Keycloak (`/auth/admin/realms/OpenCDMP/...`), y llega a ella a través
  del proxy externo. 
- **Queda accesible desde fuera el login de los usuarios y el resto del realm `OpenCDMP`.**
  Desde las IPs no permitidas, la consola y el login del realm `master` responden 403.

## Copias de seguridad 

Para producción:

| Respaldar | Pasos |
|---|---|
| Bases `opencdmp` y `keycloak` | `docker exec opencdmp.postgres pg_dump -U postgres -Fc opencdmp > opencdmp.dump`, y lo mismo para `keycloak`.  |
| `storage/opencdmp/backend/` | Los archivos que suben los usuarios. |
| `.env` | Sin `TENANT_CONFIG_ENCRYPTION_AES_KEY` y `TENANT_CONFIG_ENCRYPTION_AES_IV` no se pueden leer los secretos de plugins guardados en la base. |

Omitir:
- **Elasticsearch:** se reconstruye desde la aplicación, en *Maintenance tasks > Search index > Rebuild plan and asset indexes*.
- **RabbitMQ:** solo contiene mensajes en tránsito.
- **`logs/`.**
