#!/bin/sh
set -e

echo "[start] go server -> 127.0.0.1:8080"
/app/server &
SERVER_PID=$!

echo "[start] nginx -> 0.0.0.0:8080"
nginx -g "daemon off;" &
NGINX_PID=$!

# TERM / INT：先让 Go 优雅退出，再让 nginx graceful shutdown
term_handler() {
    echo "[stop] received signal, shutting down gracefully"
    kill -TERM "$SERVER_PID" 2>/dev/null || true
    kill -QUIT "$NGINX_PID"  2>/dev/null || true
    wait "$SERVER_PID" 2>/dev/null || true
    wait "$NGINX_PID"  2>/dev/null || true
    exit 0
}
trap term_handler TERM INT

# 任一进程退出则容器退出（避免后端崩溃但容器还在）
while kill -0 "$SERVER_PID" 2>/dev/null && kill -0 "$NGINX_PID" 2>/dev/null; do
    sleep 1
done

echo "[fatal] a child process exited unexpectedly, stopping container"
kill -TERM "$SERVER_PID" 2>/dev/null || true
kill -QUIT "$NGINX_PID"  2>/dev/null || true
wait || true
exit 1
