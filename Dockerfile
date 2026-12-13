# syntax=docker/dockerfile:1.7

# ---------- 编译阶段 ----------
FROM golang:1.23.4-alpine3.20 AS builder
WORKDIR /src

# 优先复制依赖文件以利用缓存
COPY go.mod go.sum* ./
RUN --mount=type=cache,target=/go/pkg/mod \
    go mod download

COPY . .

# 支持多架构构建
ARG TARGETOS=linux
ARG TARGETARCH
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 GOOS=${TARGETOS} GOARCH=${TARGETARCH} \
    go build -trimpath -ldflags="-s -w" -o /out/server .

# ---------- 运行阶段 ----------
FROM alpine:3.20

RUN apk --no-cache add ca-certificates tzdata nginx tini \
    && adduser -D -H -u 10001 -g "" appuser \
    && mkdir -p /app/static /tmp/nginx/client_temp /tmp/nginx/proxy_temp /tmp/nginx/fastcgi_temp /tmp/nginx/uwsgi_temp /tmp/nginx/scgi_temp /var/log/nginx \
    && chown -R appuser:appuser /app /tmp/nginx /var/log/nginx /var/lib/nginx

ENV TZ=Asia/Hong_Kong
# 建议在 Go 代码中读取此环境变量作为监听端口（默认 8081）
ENV PORT=8081

WORKDIR /app

COPY --from=builder /out/server /app/server
COPY nginx/nginx.conf /etc/nginx/nginx.conf
COPY nginx/default.conf /etc/nginx/http.d/default.conf
COPY static/ /app/static/
COPY start.sh /app/start.sh

# 清理可能存在的 Windows CRLF 换行符并赋权
RUN sed -i 's/\r$//' /app/start.sh \
    && chmod +x /app/start.sh /app/server \
    && chown -R appuser:appuser /app

USER appuser

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget -qO- http://127.0.0.1 >/dev/null || exit 1

ENTRYPOINT ["/sbin/tini", "--"]
CMD ["/app/start.sh"]
