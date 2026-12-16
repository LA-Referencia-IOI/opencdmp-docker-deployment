#!/bin/bash
### Perfil prod - LA Referencia. Copia de index_init.sh con nombres sin "-test".
### se ejecuta por el servicio opencdmp.elasticsearch.setup de docker-compose.lareferencia.yml.
### Estos nombres deben coincidir con ELASTIC_USER, ELASTIC_PLAN_INDEX y
### ELASTIC_DESCRIPTION_INDEX en config-files/opencdmp/backend/config/app-prod.env.
### -f hace que un error HTTP (p. ej. contraseña incorrecta) detenga el setup
### en lugar de terminar como si todo hubiera ido bien.
set -e

API_USER="opencdmp-api"
PLAN_INDEX="opencdmp-plans"
DESCRIPTION_INDEX="opencdmp-descriptions"

echo "Creating Elasticsearch indexes, roles, and users..."

# Command to create the role
curl -sS -f -XPOST "opencdmp.elasticsearch:9200/_security/role/${API_USER}/" -u "elastic:$ELASTIC_PASSWORD" -H 'Content-Type: application/json' -d '{
  "cluster": ["monitor"],
  "indices": [
    {
      "names": [ "'"$PLAN_INDEX"'", "'"$DESCRIPTION_INDEX"'" ],
      "privileges": [ "all" ]
    }
  ]
}' || { echo "Failed to create the role"; exit 1; }

# Command to create the user
curl -sS -f -XPOST "opencdmp.elasticsearch:9200/_security/user/${API_USER}/" -u "elastic:$ELASTIC_PASSWORD" -H 'Content-Type: application/json' -d '
{
  "password" : "'"$ELASTIC_API_PASSWORD"'",
  "roles" : [ "'"$API_USER"'" ]
}' || { echo "Failed to create the user"; exit 1; }

echo
echo "Initialization complete."
