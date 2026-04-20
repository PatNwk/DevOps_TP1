#!/bin/bash

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${SCRIPT_DIR}/.env"

if [ -f "$ENV_FILE" ]; then
  set -a
  . "$ENV_FILE"
  set +a
fi

CONTAINER_NAME="${CONTAINER_NAME:-blog-container}"
MONGO_ROOT_USERNAME="${MONGODB_INITDB_ROOT_USERNAME:-${MONGO_INITDB_ROOT_USERNAME:-}}"
MONGO_ROOT_PASSWORD="${MONGODB_INITDB_ROOT_PASSWORD:-${MONGO_INITDB_ROOT_PASSWORD:-}}"

if [ -z "${MONGO_ROOT_USERNAME}" ] || [ -z "${MONGO_ROOT_PASSWORD}" ]; then
  echo "ERREUR: variables Mongo manquantes. Definissez MONGODB_INITDB_ROOT_USERNAME et MONGODB_INITDB_ROOT_PASSWORD ou renseignez-les dans ${ENV_FILE}."
  exit 1
fi

docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$" || {
  echo "ERREUR: le conteneur n'est pas en cours d'execution."
  exit 1
}

MONGO_CHECK_OUTPUT=$(docker exec "${CONTAINER_NAME}" mongosh -u "$MONGO_ROOT_USERNAME" -p "$MONGO_ROOT_PASSWORD" --authenticationDatabase admin --quiet --eval '
const blogDb = db.getSiblingDB("blog_db");
const ping = db.runCommand({ ping: 1 });
const count = blogDb.posts.countDocuments();
const sample = blogDb.posts.findOne({});

if (ping.ok === 1 && count >= 5 && sample && typeof sample.titre === "string" && typeof sample.auteur === "string") {
  print("OK_DATA");
} else {
  print("KO_DATA");
  quit(1);
}
' 2>&1) || {
  echo "ERREUR: le test mongosh a echoue."
  echo "$MONGO_CHECK_OUTPUT"
  exit 1
}

echo "$MONGO_CHECK_OUTPUT" | grep -q "OK_DATA" || {
  echo "ERREUR: blog_db ou la collection posts n'est pas correcte."
  exit 1
}

USER_INSIDE=$(docker exec "${CONTAINER_NAME}" whoami) || {
  echo "ERREUR: impossible de verifier l'utilisateur du service dans le conteneur."
  exit 1
}

if [ -z "$USER_INSIDE" ]; then
  echo "ERREUR: la verification de l'utilisateur du service a retourne une valeur vide."
  exit 1
fi

if [ "$USER_INSIDE" = "root" ]; then
  echo "ERREUR: le conteneur tourne en root."
  exit 1
fi

echo "SUCCES: tout est conforme."
echo "Utilisateur interne: $USER_INSIDE"
