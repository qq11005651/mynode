# 第一阶段：编译阶段
FROM golang:1.23-alpine AS builder
WORKDIR /app

COPY go.mod ./
RUN go mod download
COPY . .

# 静态编译并去除调试符号
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -o /app/server .

# 第二阶段：生产运行阶段
FROM alpine:latest

# 安装基础依赖及 nginx
RUN apk --no-cache add ca-certificates tzdata nginx
ENV TZ=Asia/Hong_Kong

# 创建非 root 运行用户
RUN adduser -D -g '' appuser

WORKDIR /app
COPY --from=builder /app/server /app/server
# 复制自定义 nginx 配置（见下方第 2 步）
COPY COPY nginx/default.conf /etc/nginx/http.d/default.conf

# 创建启动脚本：后台启动 Go 服务，前台运行 Nginx 保持容器存活
RUN printf '#!/bin/sh\n/app/server &\nnginx -g "daemon off;"\n' > /app/start.sh && \
    chmod +x /app/start.sh && \
    chown -R appuser:appuser /app

# 暴露 80 端口（外部访问入口）
EXPOSE 80

# 注意：Nginx 绑定 80 端口默认需要 root 权限（或者改用 root 启动 nginx master，worker 自动降权）
CMD ["/app/start.sh"]
