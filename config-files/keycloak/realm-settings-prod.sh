#!/bin/bash
# Aplica al realm los ajustes REALM_* del .env. Lo ejecuta opencdmp.keycloak.setup en cada
# arranque, cuando Keycloak ya está listo: lo que se cambie en la consola de Keycloak para
# estos ajustes se sobrescribe con los valores del .env.
#
# Entra con el usuario de la API (rol realm-admin del realm), el mismo que usa el backend,
# así que no depende del administrador temporal del realm master.
set -euo pipefail

kcadm=/opt/keycloak/bin/kcadm.sh
config=/tmp/kcadm.config

"$kcadm" config credentials --config "$config" \
  --server http://opencdmp.keycloak:8080/auth --realm "$KEYCLOAK_REALM" \
  --client api --secret "$KEYCLOAK_API_CLIENT_SECRET" \
  --user "$KEYCLOAK_API_USER" --password "$KEYCLOAK_API_PASSWORD"

# "es, pt-BR,en" -> ["es","pt-BR","en"]
locales="${REALM_SUPPORTED_LOCALES// /}"
locales="[\"${locales//,/\",\"}\"]"

"$kcadm" update "realms/$KEYCLOAK_REALM" --config "$config" \
  -s "registrationAllowed=$REALM_REGISTRATION_ALLOWED" \
  -s "verifyEmail=$REALM_VERIFY_EMAIL" \
  -s "resetPasswordAllowed=$REALM_RESET_PASSWORD_ALLOWED" \
  -s "internationalizationEnabled=$REALM_INTERNATIONALIZATION_ENABLED" \
  -s "supportedLocales=$locales" \
  -s "defaultLocale=$REALM_DEFAULT_LOCALE"

echo "Realm $KEYCLOAK_REALM: registro=$REALM_REGISTRATION_ALLOWED, verificar correo=$REALM_VERIFY_EMAIL," \
  "recuperar contraseña=$REALM_RESET_PASSWORD_ALLOWED, idiomas=$locales (inicial $REALM_DEFAULT_LOCALE)"
