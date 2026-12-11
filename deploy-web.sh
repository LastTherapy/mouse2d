#!/usr/bin/env bash
set -euo pipefail

project=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
godot=${GODOT_BIN:-"$HOME/.local/share/datsescape-godot-mcp/godot"}
caddy=${CADDY_CONTAINER:-dobroquest-proxy}
origin=${WEB_ORIGIN:-https://home.dobrocraft.ru}
current=/config/datsescape-web-current
release="/config/datsescape-web-$(date -u +%Y%m%dT%H%M%SZ)-$$"
build=$(mktemp -d)
previous=
switched=false

set_current() {
    docker exec "$caddy" sh -ec '
        target=$1
        link=$2
        staging=$link.next-$$
        ln -s "$target" "$staging"
        mv -Tf "$staging" "$link"
    ' sh "$1" "$current"
}

cleanup() {
    local result=$?
    if (( result != 0 )) && [[ "$switched" == true ]]; then
        printf 'Проверка не прошла. Восстанавливаю %s\n' "$previous" >&2
        set_current "$previous" || printf 'Не удалось восстановить предыдущую сборку\n' >&2
    fi
    rm -rf -- "$build"
}
trap cleanup EXIT

exec 9>/tmp/datsescape-web-deploy.lock
flock -x 9
previous=$(docker exec "$caddy" readlink "$current")
"$godot" --headless --path "$project" --editor --import
"$godot" --headless --path "$project" --export-release Web "$build/index.html"
for asset in index.html index.js index.pck index.wasm; do
    test -s "$build/$asset"
done
printf '%s\n' "${release##*/}" > "$build/build-id.txt"

docker exec "$caddy" mkdir "$release"
docker cp "$build/." "$caddy:$release/"
set_current "$release"
switched=true
for route in mouse simulator; do
    test "$(curl -fsS --max-time 12 "$origin/$route/build-id.txt")" = "${release##*/}"
    curl -fsSI --max-time 12 "$origin/$route/index.wasm" | tr -d '\r' | grep -iq '^content-type: application/wasm'
    curl -fsS --max-time 12 "$origin/$route/healthz" | python3 -c \
        'import json, sys; data = json.load(sys.stdin); assert data.get("ok") is True or data.get("status") == "ok"'
    printf 'Проверен %s/%s/\n' "$origin" "$route"
done
switched=false
