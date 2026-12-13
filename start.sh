#!/bin/sh
set -e

mkdir -p /tmp/nginx/client_temp /tmp/nginx/proxy_temp /tmp/nginx/fastcgi_temp /tmp/nginx/uwsgi_temp /tmp/nginx/scgi_temp

# 启动 Go 后端
PORT=8081 /app/server &
GO_PID=$!

# 启动 Nginx 前台运行
nginx -c /app/nginx.conf -g "daemon off;" &
NGINX_PID=$!

# 任一进程退出则容器退出
wait -n $GO_PID $NGINX_PID
exit $?
