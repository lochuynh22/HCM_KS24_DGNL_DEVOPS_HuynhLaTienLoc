#!/bin/sh
set -eu

container_name=nginx-tinh
site_dir=$(CDPATH='' cd "$(dirname "$0")/site" && pwd -P)

if command -v cygpath >/dev/null 2>&1; then
    site_dir=$(cygpath -am "$site_dir")
    export MSYS_NO_PATHCONV=1
fi

if docker container inspect "$container_name" >/dev/null 2>&1; then
    docker start "$container_name"
else
    docker run --detach \
        --name "$container_name" \
        --publish 8083:80 \
        --mount "type=bind,source=$site_dir,target=/usr/share/nginx/html,readonly" \
        --restart always \
        nginx:1.26-alpine
fi
