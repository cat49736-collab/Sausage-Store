#!/bin/bash
set -euo pipefail

COMPOSE="docker --context sausage-vm compose --env-file deploy.env -f docker-compose.yml"

echo "Определяем активный backend..."

blue_id="$($COMPOSE ps -q backend-blue || true)"
green_id="$($COMPOSE ps -q backend-green || true)"

blue_running="false"
green_running="false"

if [ -n "${blue_id}" ]; then
  blue_running="$(docker --context sausage-vm inspect -f '{{.State.Running}}' "${blue_id}" 2>/dev/null || echo false)"
fi

if [ -n "${green_id}" ]; then
  green_running="$(docker --context sausage-vm inspect -f '{{.State.Running}}' "${green_id}" 2>/dev/null || echo false)"
fi

if [ "${blue_running}" = "true" ]; then
  ACTIVE="backend-blue"
  TARGET="backend-green"
elif [ "${green_running}" = "true" ]; then
  ACTIVE="backend-green"
  TARGET="backend-blue"
else
  ACTIVE=""
  TARGET="backend-blue"
fi

echo "ACTIVE=[${ACTIVE:-none}] TARGET=[${TARGET}]"

echo "Останавливаем старый TARGET, если он существует..."
$COMPOSE stop "${TARGET}" || true
$COMPOSE rm -sf "${TARGET}" || true

echo "Скачиваем новый образ для ${TARGET}..."
$COMPOSE pull "${TARGET}"

echo "Запускаем новый контейнер ${TARGET}..."
$COMPOSE up -d --no-deps "${TARGET}"

TARGET_ID="$($COMPOSE ps -q "${TARGET}")"

if [ -z "${TARGET_ID}" ]; then
  echo "Не удалось получить container id для ${TARGET}"
  exit 1
fi

echo "Ждём healthcheck=healthy..."
ATTEMPTS=30
SLEEP_SECONDS=5
STATUS="starting"

for i in $(seq 1 "${ATTEMPTS}"); do
  STATUS="$(docker --context sausage-vm inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}no-healthcheck{{end}}' "${TARGET_ID}" 2>/dev/null || echo starting)"
  echo "Попытка ${i}/${ATTEMPTS}: status=${STATUS}"

  if [ "${STATUS}" = "healthy" ]; then
    break
  fi

  if [ "${STATUS}" = "unhealthy" ]; then
    echo "Новый контейнер стал unhealthy"
    docker --context sausage-vm logs "${TARGET_ID}" || true
    exit 1
  fi

  sleep "${SLEEP_SECONDS}"
done

if [ "${STATUS}" != "healthy" ]; then
  echo "Контейнер ${TARGET} не стал healthy за отведённое время"
  docker --context sausage-vm logs "${TARGET_ID}" || true
  exit 1
fi

if [ -n "${ACTIVE}" ]; then
  echo "Останавливаем старый активный контейнер ${ACTIVE}..."
  $COMPOSE stop "${ACTIVE}" || true
fi

echo "Текущее состояние:"
$COMPOSE ps
