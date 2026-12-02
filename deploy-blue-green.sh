#!/usr/bin/env bash
set -euo pipefail

# ====== CONFIGURACIÓN ======
IMAGE="ghcr.io/norien-hue/pennyless-track:latest"
APP_INTERNAL_PORT="3000"   # Puerto interno de Axum
# ===========================

STATE_FILE="/var/lib/blue-green/active"
UPSTREAM_FILE="/etc/nginx/conf.d/app-upstream.conf"

exec 9>/run/lock/deploy-blue-green.lock
flock -n 9 || exit 0

active="$(cat "$STATE_FILE")"

case "$active" in
    blue)
        active_port=8001
        target=green
        target_port=8002
        ;;
    green)
        active_port=8002
        target=blue
        target_port=8001
        ;;
    *)
        echo "Estado inválido en $STATE_FILE: $active" >&2
        exit 1
        ;;
esac

active_container="app-$active"
target_container="app-$target"

docker pull "$IMAGE" >/dev/null

candidate_id="$(docker image inspect --format '{{.Id}}' "$IMAGE")"
active_id="$(docker inspect --format '{{.Image}}' "$active_container" 2>/dev/null || true)"

if [[ "$candidate_id" == "$active_id" ]]; then
    echo "Sin cambios: $IMAGE ya está desplegada ($candidate_id)"
    exit 0
fi

echo "Nueva imagen detectada: $candidate_id; preparando $target"

docker rm -f "$target_container" >/dev/null 2>&1 || true

docker run -d \
    --name "$target_container" \
    --restart unless-stopped \
    -p "127.0.0.1:${target_port}:${APP_INTERNAL_PORT}" \
    "$IMAGE" >/dev/null

healthy=0
for attempt in {1..30}; do
    if curl --fail --silent --max-time 2 "http://127.0.0.1:${target_port}/health" >/dev/null 2>&1 \
       && curl --fail --silent --max-time 2 "http://127.0.0.1:${target_port}/version" >/dev/null 2>&1; then
        healthy=1
        break
    fi
    sleep 2
done

if [[ "$healthy" -ne 1 ]]; then
    echo "La candidata no superó /health y /version; se conserva $active" >&2
    docker logs --tail 50 "$target_container" >&2 || true
    docker rm -f "$target_container" >/dev/null 2>&1 || true
    exit 1
fi

version="$(curl --fail --silent "http://127.0.0.1:${target_port}/version")"

backup="$(mktemp)"
cp "$UPSTREAM_FILE" "$backup"

printf 'upstream app_backend {\n    server 127.0.0.1:%s;\n}\n' "$target_port" > "$UPSTREAM_FILE"

if ! nginx -t >/dev/null 2>&1; then
    cp "$backup" "$UPSTREAM_FILE"
    rm -f "$backup"
    docker rm -f "$target_container" >/dev/null 2>&1 || true
    echo "Nginx rechazó la configuración; se revierte" >&2
    exit 1
fi

if ! systemctl reload nginx; then
    cp "$backup" "$UPSTREAM_FILE"
    nginx -t >/dev/null 2>&1 && systemctl reload nginx || true
    rm -f "$backup"
    docker rm -f "$target_container" >/dev/null 2>&1 || true
    echo "Falló la recarga de Nginx; se revierte" >&2
    exit 1
fi

printf '%s\n' "$target" > "${STATE_FILE}.tmp"
mv "${STATE_FILE}.tmp" "$STATE_FILE"
rm -f "$backup"

echo "Despliegue completado: $target, versión $version ($candidate_id)"