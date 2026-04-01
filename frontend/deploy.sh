#!/bin/bash
set -xe

NGINX_CONF="/tmp/default.conf"

sudo docker login -u "${CI_REGISTRY_USER}" -p "${CI_REGISTRY_PASSWORD}" "${CI_REGISTRY}"

sudo docker network create -d bridge sausage_network || true

sudo docker rm -f sausage-frontend || true

sudo docker pull "${CI_REGISTRY_IMAGE}/sausage-frontend:${VERSION}"

# Немного ждём появления backend-контейнера.
# Даже если он ещё не поднялся, frontend потом всё равно перезапустится благодаря --restart=always.
for i in $(seq 1 15); do
  if sudo docker inspect sausage-backend >/dev/null 2>&1; then
    echo "sausage-backend найден"
    break
  fi
  echo "ожидание sausage-backend..."
  sleep 2
done

test -f "${NGINX_CONF}"

sudo docker run -d \
  --name sausage-frontend \
  --restart=always \
  -p 80:80 \
  --network=sausage_network \
  -v "${NGINX_CONF}:/etc/nginx/conf.d/default.conf:ro" \
  "${CI_REGISTRY_IMAGE}/sausage-frontend:${VERSION}"
