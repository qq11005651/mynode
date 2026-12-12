# syntax=docker/dockerfile:1.7

# ---------- 编译阶段 ----------
FROM golang:1.23.4-alpine3.20 AS builder
WORKDIR /src

# 先只复制依赖清单，最大化缓存命中
COPY go.mod go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod \
    go mod download

# 再复制源码
COPY . .

# 支持多架构：docker buildx build --platform=linux/amd64,linux/arm64
ARG TARGETOS=linux
ARG TARGETARCH
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 GOOS=${TARGETOS} GOARCH=${TARGETARCH} \
    go build -trimpath -ldflags="-s -w" -o /out/server .

# ---------- 运行阶段 ----------
FROM alpine:3.20

# tini：作为 PID 1 正确转发信号 / 回收僵尸进程
RUN apk --no-cache add ca-certificates tzdata nginx tini \
 && adduser -D -H -u 10001 -g "" appuser \
 && mkdir -p /app/static /tmp/nginx \
 && chown -R appuser:appuser /app /tmp/nginx

ENV TZ=Asia/Hong_Kong

WORKDIR /app
COPY --from=builder /out/server /app/server
COPY nginx/nginx.conf   /etc/nginx/nginx.conf
COPY nginx/default.conf /etc/nginx/http.d/default.conf
COPY static/            /app/static/
COPY start.sh           /app/start.sh

RUN chmod +x /app/start.sh && chown -R appuser:appuser /app

# 非 root 运行（nginx 监听 8080，避免需要 root 绑 80）
USER appuser

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget -qO- http://127.0.0.1:8080/healthz >/dev/null || exit 1

ENTRYPOINT ["/sbin/tini", "--"]
CMD ["/app/start.sh"]
