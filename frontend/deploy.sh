#!/bin/bash
set -xe

sudo docker login -u "${CI_REGISTRY_USER}" -p "${CI_REGISTRY_PASSWORD}" "${CI_REGISTRY}"

sudo docker network create -d bridge sausage_network || true

sudo docker rm -f sausage-frontend || true

sudo docker pull "${CI_REGISTRY_IMAGE}/sausage-frontend:${VERSION}"

# если порт 80 уже занят другим контейнером — удалим его
OLD_FRONT_IDS=$(sudo docker ps -q --filter publish=80)
if [ -n "${OLD_FRONT_IDS}" ]; then
  sudo docker rm -f ${OLD_FRONT_IDS} || true
fi

# если порт 80 занят системным nginx/apache — остановим
sudo systemctl stop nginx || true
sudo systemctl stop apache2 || true
sudo systemctl stop httpd || true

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

test -f /tmp/default.conf

sudo docker run -d \
  --name sausage-frontend \
  --restart=always \
  -p 80:80 \
  --network=sausage_network \
  -v /tmp/default.conf:/etc/nginx/conf.d/default.conf:ro \
  "${CI_REGISTRY_IMAGE}/sausage-frontend:${VERSION}"
