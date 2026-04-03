#!/bin/bash
set -xe

sudo docker login -u "${CI_REGISTRY_USER}" -p "${CI_REGISTRY_PASSWORD}" "${CI_REGISTRY}"

sudo docker network create -d bridge sausage_network || true

sudo docker rm -f sausage-frontend || true

# Удаляем любые контейнеры, которые уже пробросили хостовый 80 порт
PORT80_CONTAINERS=$(sudo docker ps --format '{{.ID}} {{.Ports}}' | awk '/0\.0\.0\.0:80->|:::80->/ {print $1}')
if [ -n "${PORT80_CONTAINERS}" ]; then
  sudo docker rm -f ${PORT80_CONTAINERS} || true
fi

# если порт 80 занят системным nginx/apache — остановим
sudo systemctl stop nginx || true
sudo systemctl stop apache2 || true
sudo systemctl stop httpd || true

# Если порт всё ещё занят — покажем кем и аварийно завершимся
if sudo ss -ltnp | grep -q ':80 '; then
  echo "Порт 80 всё ещё занят:"
  sudo ss -ltnp | grep ':80 ' || true
  exit 1
fi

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

test -f /home/${DEV_USER}/frontend/default.conf

sudo docker run -d \
  --name sausage-frontend \
  --restart=always \
  -p 80:80 \
  --network=sausage_network \
  -v /home/${DEV_USER}/frontend/default.conf:/etc/nginx/conf.d/default.conf:ro \
  "${CI_REGISTRY_IMAGE}/sausage-frontend:${VERSION}"
