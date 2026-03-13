#! /bin/bash

#Если свалится одна из команд, рухнет и весь скрипт
set -xe

#Перезаливаем дескриптор сервиса на ВМ для деплоя
sudo mkdir -p /opt/sausage-store/bin
sudo cp -rf "$HOME/backend.service" /etc/systemd/system/backend.service

#Переносим артефакт в нужную папку
curl -u ${NEXUS_REPO_USER}:${NEXUS_REPO_PASS} -o sausage-store.jar ${NEXUS_REPO_URL}/${NEXUS_REPO_BACKEND_NAME}/com/yandex/practicum/devops/sausage-store/${VERSION}/sausage-store-${VERSION}.jar
sudo cp -f ./sausage-store.jar /opt/sausage-store/bin/sausage-store-0.0.1.jar
sudo chown backend:backend /opt/sausage-store/bin/sausage-store-0.0.1.jar

#Обновляем конфиг systemd с помощью рестарта
sudo systemctl daemon-reload

#Перезапускаем сервис сосисочной
sudo systemctl restart backend.service
sudo systemctl status backend.service --no-pager
