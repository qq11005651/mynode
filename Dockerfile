# 第一阶段：编译阶段
FROM golang:1.23-alpine AS builder

WORKDIR /app

# 仅复制 go.mod（当前项目无第三方依赖，如有依赖并生成了 go.sum 可改为 COPY go.mod go.sum ./）
COPY go.mod ./
RUN go mod download

COPY . .

# 静态编译并去除调试符号
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -o /app/server .

# 第二阶段：生产运行阶段
FROM alpine:latest

RUN apk --no-cache add ca-certificates tzdata
ENV TZ=Asia/Hong_Kong

# 创建非 root 运行用户
RUN adduser -D -g '' appuser

WORKDIR /app
COPY --from=builder /app/server /app/server

USER appuser

EXPOSE 8080

CMD ["/app/server"]
