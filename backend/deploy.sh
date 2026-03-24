#! /bin/bash

#Если свалится одна из команд, рухнет и весь скрипт
set -euxo pipefail

APP_DIR="/opt/sausage-store/bin"
APP_JAR="${APP_DIR}/sausage-store.jar"
SERVICE_FILE="/etc/systemd/system/backend.service"

GROUP_PATH="com/yandex/practicum/devops"
ARTIFACT_ID="sausage-store"

ARTIFACT_URL="${NEXUS_REPO_URL}/repository/${NEXUS_REPO_BACKEND_NAME}/${GROUP_PATH}/${ARTIFACT_ID}/${VERSION}/${ARTIFACT_ID}-${VERSION}.jar"

#Перезаливаем дескриптор сервиса на ВМ для деплоя
sudo mkdir -p "${APP_DIR}"
sudo mkdir -p /var/sausage-store/logs /var/sausage-store/reports

sudo cp -f "$HOME/backend.service" "${SERVICE_FILE}"

#Переносим артефакт в нужную папку
curl -fSL -u "${NEXUS_REPO_USER}:${NEXUS_REPO_PASS}" \
  -o sausage-store.jar \
  "${ARTIFACT_URL}"

test -s sausage-store.jar
test "$(head -c 2 sausage-store.jar)" = "PK"

sudo install -o backend -g backend -m 0644 sausage-store.jar "${APP_JAR}"
sudo chown -R backend:backend /var/sausage-store

#Обновляем конфиг systemd с помощью рестарта
sudo systemctl daemon-reload

sudo systemctl enable backend.service
#Перезапускаем сервис сосисочной
sudo systemctl restart backend.service
sudo systemctl status backend.service --no-pager --full
