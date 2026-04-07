#! /bin/bash
set -xe
echo "$CI_REGISTRY_PASSWORD" | sudo docker login "$CI_REGISTRY" -u "$CI_REGISTRY_USER" --password-stdin
sudo docker network create -d bridge sausage_network || true
sudo docker rm -f sausage-backend || true
sudo docker pull ${CI_REGISTRY_IMAGE}/sausage-backend:${VERSION}
sudo docker run -d \
     --name sausage-backend \
     --restart unless-stopped \
     --env SPRING_CLOUD_VAULT_TOKEN=${SPRING_CLOUD_VAULT_TOKEN} \
     --env SPRING_DATASOURCE_URL="${SPRING_DATASOURCE_URL}?sslmode=require" \
     --env SPRING_DATASOURCE_USERNAME="${SPRING_DATASOURCE_USERNAME}" \
     --env SPRING_DATASOURCE_PASSWORD="${SPRING_DATASOURCE_PASSWORD}" \
     --env SPRING_DATA_MONGODB_URI="${SPRING_DATA_MONGODB_URI}?tls=trued&replicaSet=rs01" \
     --network=sausage_network \
     "${CI_REGISTRY_IMAGE}/sausage-backend:${VERSION}" 
