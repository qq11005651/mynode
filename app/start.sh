#!/bin/sh
set -e

# 1. 启动 Go 后端（监听 127.0.0.1:8081）
/app/server &
GO_PID=$!

# 2. 启动 Nginx（监听 8080）
nginx -g "daemon off;" &
NGINX_PID=$!

# 3. 转发终止信号给子进程，实现优雅停机
trap "kill -TERM $GO_PID $NGINX_PID 2>/dev/null" TERM INT

# 4. 监控双进程：任一进程退出，则清理另一进程并退出容器
while kill -0 $GO_PID 2>/dev/null && kill -0 $NGINX_PID 2>/dev/null; do
    sleep 1
done

kill -TERM $GO_PID $NGINX_PID 2>/dev/null || true
wait
exit 1

