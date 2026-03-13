#! /bin/bash

#Если свалится одна из команд, рухнет и весь скрипт
set -xe

#Перезаливаем дескриптор сервиса на ВМ для деплоя
sudo mkdir -p /var/www-data
sudo cp -rf "$HOME/frontend.service" /etc/systemd/system/frontend.service

#Переносим артефакт в нужную папку
curl -u ${NEXUS_REPO_USER}:${NEXUS_REPO_PASS} -o sausage-store.tar.gz ${NEXUS_REPO_URL}/${NEXUS_REPO_FRONTEND_NAME}/${VERSION}/sausage-store-${VERSION}.tar.gz
sudo rm -rf /var/www-data/dist
sudo tar -xzf ./sausage-store.tar.gz -C /var/www-data
sudo chown -R frontend:frontend /var/www-data

#Обновляем конфиг systemd с помощью рестарта
sudo systemctl daemon-reload

#Перезапускаем сервис сосисочной
sudo systemctl restart frontend.service
sudo systemctl status frontend.service --no-pager
