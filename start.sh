#!/bin/sh
set -e

mkdir -p /tmp/nginx/client_temp /tmp/nginx/proxy_temp /tmp/nginx/fastcgi_temp /tmp/nginx/uwsgi_temp /tmp/nginx/scgi_temp

# 1. 启动 Go 后端
PORT=8081 /app/server &
GO_PID=$!

# 2. 校验配置并前台启动 Nginx（自动读取 /etc/nginx/nginx.conf）
nginx -t
nginx -g "daemon off;" &
NGINX_PID=$!

# 3. 转发退出信号（优雅停机）
trap 'kill -TERM $GO_PID $NGINX_PID 2>/dev/null || true' TERM INT

# 4. 兼容 Alpine /bin/sh 的进程守护：任一进程退出则容器退出
while kill -0 $GO_PID 2>/dev/null && kill -0 $NGINX_PID 2>/dev/null; do
    sleep 2
done

# 清理残留进程并返回错误码
kill -TERM $GO_PID $NGINX_PID 2>/dev/null || true
exit 1
