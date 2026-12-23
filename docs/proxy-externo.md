# Proxy externo para OpenCDMP

Reverse Proxy debe enviar todo al nginx interno del stack (`opencdmp.proxy`).

Configuración del  nginx interno  (`config-files/proxy/ProxyNginx-prod.conf`):
forza conexión es HTTPS, toma la IP real del usuario de
`X-Forwarded-For` y pone las cabeceras de seguridad. 

## 1. Variables del `.env` según dónde esté el reverse proxy externo

| Proxy externo | `PROXY_BIND_IP` | `REVERSE_PROXY_IP` | Destino que se configura en el proxy |
|---|---|---|---|
| Contenedor Docker en este mismo servidor | `172.17.0.1` | `host-gateway` | `http://172.17.0.1:8180` |
| Instalado en este servidor, sin Docker | `127.0.0.1` | `host-gateway` | `http://127.0.0.1:8180` |
| En otra máquina | IP interna de este servidor, o `0.0.0.0` con un firewall que solo deje entrar al proxy | IP del proxy | `http://<IP de este servidor>:8180` |

- `8180` es `PROXY_APP_PORT`.
- `REVERSE_PROXY_IP` es la dirección por la que los contenedores llegan al proxy externo
  cuando piden `https://<dominio>/...`.
- Si el proxy está en otra máquina y su IP no es privada, se debe añadir  `set_real_ip_from` en `ProxyNginx-prod.conf`

## 2. Requisitos para cualquier proxy

| Requisito | Valor | Por qué |
|---|---|---|
| Destino | Todo `/` hacia el destino de la tabla anterior, por `http` | El nginx interno reparte las rutas. |
| Cabeceras | Pasar `Host` sin cambiar y añadir `X-Forwarded-For` | El nginx interno usa `Host` para las redirecciones y `X-Forwarded-For` para la IP real. NPM y BunkerWeb lo hacen por defecto. |
| HTTP → HTTPS | Redirigir siempre | |
| Websockets | Activados | La API usa `/ws/`. |
| Tamaño de subida | Al menos `1150m` | Es el límite del nginx interno (`PROXY_CLIENT_MAX_BODY_SIZE` en el `.env`). |
| Tiempo de espera | `3600s` | Para los websockets; las peticiones normales las corta antes (90 s) el nginx interno. |
| Buffers | `proxy_buffer_size 128k`, `proxy_buffers 4 256k`, `proxy_busy_buffers_size 256k` | Keycloak responde con cabeceras grandes (cookies y tokens). |
| Errores | No reemplazar las páginas de error del destino | La API responde los errores en JSON y el frontend los lee. |
| Métodos | `GET POST HEAD PUT PATCH DELETE OPTIONS` | La API los usa. |
| Cabeceras de seguridad | No añadir HSTS, `X-Content-Type-Options`, `X-Frame-Options` ni `Permissions-Policy`, o respetar las del destino | Ya las pone el nginx interno; Keycloak pone las suyas en sus páginas. |
| Cookies | No reescribirlas | Keycloak fija sus atributos; su cookie `KEYCLOAK_SESSION` debe poder leerse desde JavaScript. |
| IPs de Docker (`172.16.0.0/12`) | Sin desafíos antibot, límites ni bloqueos | Los contenedores de OpenCDMP también pasan por el proxy. |
| Certificado | De una autoridad pública (Let's Encrypt o comercial) | Los servicios Java comprueban el certificado al llamar a Keycloak. Con una CA interna o un certificado autofirmado habría que añadir esa CA a los contenedores. |

## 3. Nginx

Ejemplo de bloques `server` para el sitio,

```nginx
server {
    listen 80;
    listen [::]:80;
    server_name dmp.example.org;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl;
    listen [::]:443 ssl;
    http2 on;
    server_name dmp.example.org;

    ssl_certificate     /etc/letsencrypt/live/dmp.example.org/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/dmp.example.org/privkey.pem;

    client_max_body_size        1150m;
    large_client_header_buffers 4 32k;

    proxy_http_version      1.1;
    proxy_read_timeout      3600s;
    proxy_send_timeout      3600s;
    proxy_buffer_size       128k;
    proxy_buffers           4 256k;
    proxy_busy_buffers_size 256k;

    location / {
        proxy_pass       http://172.17.0.1:8180;
        proxy_set_header Host            $host;
        proxy_set_header X-Forwarded-For $remote_addr;
    }

    # Websockets. Repite Host y X-Forwarded-For: un location con proxy_set_header
    # propios no hereda los de otro.
    location /ws/ {
        proxy_pass       http://172.17.0.1:8180;
        proxy_set_header Host            $host;
        proxy_set_header X-Forwarded-For $remote_addr;
        proxy_set_header Upgrade         $http_upgrade;
        proxy_set_header Connection      "upgrade";
    }
}
```

## 4. BunkerWeb (1.6)

Ajustes del sitio en el `compose.yml` de BunkerWeb, con `MULTISITE=yes` y el dominio en
`SERVER_NAME`. `OPENCDMP_DOMAIN` es el dominio; el destino es el de la tabla 1.

```yaml
      - ${OPENCDMP_DOMAIN}_USE_REVERSE_PROXY=yes
      - ${OPENCDMP_DOMAIN}_REVERSE_PROXY_URL=/
      - ${OPENCDMP_DOMAIN}_REVERSE_PROXY_HOST=http://172.17.0.1:8180
      # Websockets (/ws/) y conexiones largas; las peticiones normales las corta
      # antes (90 s) el nginx interno.
      - ${OPENCDMP_DOMAIN}_REVERSE_PROXY_WS=yes
      - ${OPENCDMP_DOMAIN}_REVERSE_PROXY_READ_TIMEOUT=3600s
      - ${OPENCDMP_DOMAIN}_REVERSE_PROXY_SEND_TIMEOUT=3600s
      # Los errores de la API (JSON) deben llegar tal cual al frontend.
      - ${OPENCDMP_DOMAIN}_REVERSE_PROXY_INTERCEPT_ERRORS=no
      - ${OPENCDMP_DOMAIN}_MAX_CLIENT_SIZE=1150m
      # Cabeceras grandes de Keycloak.
      - ${OPENCDMP_DOMAIN}_PROXY_BUFFER_SIZE=128k
      - ${OPENCDMP_DOMAIN}_PROXY_BUFFERS=4 256k
      - ${OPENCDMP_DOMAIN}_PROXY_BUSY_BUFFERS_SIZE=256k
      - ${OPENCDMP_DOMAIN}_ALLOWED_METHODS=GET|POST|HEAD|PUT|PATCH|DELETE|OPTIONS
      # Respetar las cabeceras de seguridad del nginx interno y de Keycloak;
      # BunkerWeb solo añade las que falten.
      - ${OPENCDMP_DOMAIN}_KEEP_UPSTREAM_HEADERS=*
      # No reescribir cookies (por defecto añade HttpOnly y SameSite=Lax a todas).
      - ${OPENCDMP_DOMAIN}_COOKIE_FLAGS=
      # Los contenedores de OpenCDMP también entran por aquí.
      - ${OPENCDMP_DOMAIN}_USE_WHITELIST=yes
      - ${OPENCDMP_DOMAIN}_WHITELIST_IP=172.16.0.0/12
      # Capas que rompen una aplicación Angular con API: el antibot desafía las
      # llamadas de la API; el límite por defecto (2 peticiones/s) y "bad behavior"
      # (bloquea IPs con varios 401/404) afectan a usuarios normales; el CRS de
      # ModSecurity da falsos positivos con los textos que se guardan.
      - ${OPENCDMP_DOMAIN}_USE_ANTIBOT=no
      - ${OPENCDMP_DOMAIN}_USE_LIMIT_REQ=no
      - ${OPENCDMP_DOMAIN}_USE_LIMIT_CONN=no
      - ${OPENCDMP_DOMAIN}_USE_BAD_BEHAVIOR=no
      - ${OPENCDMP_DOMAIN}_USE_MODSECURITY=no
      - ${OPENCDMP_DOMAIN}_USE_MODSECURITY_CRS=no
      - ${OPENCDMP_DOMAIN}_USE_DNSBL=no
```

Por defecto BunkerWeb ya redirige HTTP a HTTPS y quita la cabecera `Server`.

### Antibot (opcional)

Para activarlo, cambia `USE_ANTIBOT=no` por el tipo de desafío y agrega las dos exclusiones:

```yaml
      # javascript: prueba invisible en el navegador. Otros: cookie, captcha, turnstile,
      # hcaptcha, recaptcha.
      - ${OPENCDMP_DOMAIN}_USE_ANTIBOT=javascript
      # Sin desafío: API, Keycloak, websockets y el logo de los correos. Sus llamadas no
      # pueden resolverlo.
      - ${OPENCDMP_DOMAIN}_ANTIBOT_IGNORE_URI=^/api/ ^/auth/ ^/ws/ ^/assets/images/nav-logo[.]svg
      # Sin desafío: los contenedores de OpenCDMP. La lista blanca ya los excluye; esta
      # línea los mantiene fuera aunque se quite.
      - ${OPENCDMP_DOMAIN}_ANTIBOT_IGNORE_IP=172.16.0.0/12
```

Aplica con `docker compose up -d` en la carpeta de BunkerWeb. El desafío se pide en las páginas
del frontend (`/`, `/explore-plans`...) y vale 1 día (`ANTIBOT_TIME_VALID`).

## 5. Comprobación

Con OpenCDMP arrancado,

```bash
# Desde fuera: debe responder 200 y mostrar Strict-Transport-Security.
curl -sI https://dmp.example.org/ | grep -iE '^HTTP|strict-transport'

# El emisor de los tokens debe ser https://<dominio>/auth/realms/OpenCDMP.
curl -s https://dmp.example.org/auth/realms/OpenCDMP/.well-known/openid-configuration | grep -o '"issuer":"[^"]*"'

# Como lo hacen los contenedores (por REVERSE_PROXY_IP): debe dar 200, no 302 ni 403.
docker run --rm --add-host dmp.example.org:host-gateway nginx:1.30.9-alpine \
  curl -s -o /dev/null -w '%{http_code}\n' https://dmp.example.org/auth/realms/OpenCDMP/.well-known/openid-configuration
```
