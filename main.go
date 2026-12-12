package main

import (
	"fmt"
	"log"
	"net/http"
	"os"
	"time"
)

const indexHTML = `<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Nginx + Go 生产环境</title>
    <style>
        body {
            font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
            background-color: #f0f2f5;
            display: flex;
            justify-content: center;
            align-items: center;
            height: 100vh;
            margin: 0;
            color: #333;
        }
        .card {
            background: #ffffff;
            padding: 40px 50px;
            border-radius: 12px;
            box-shadow: 0 4px 20px rgba(0, 0, 0, 0.08);
            text-align: center;
            max-width: 520px;
        }
        h1 { color: #00add8; margin-bottom: 10px; }
        .badge {
            display: inline-block;
            background: #e6f7ed;
            color: #1e8e3e;
            padding: 4px 12px;
            border-radius: 20px;
            font-size: 14px;
            font-weight: bold;
            margin-bottom: 20px;
        }
        .info {
            text-align: left;
            background: #f8f9fa;
            padding: 16px;
            border-radius: 8px;
            font-size: 14px;
            line-height: 1.9;
            color: #444;
        }
    </style>
</head>
<body>
    <div class="card">
        <h1>Nginx + Go v3架构运行中</h1>
        <div class="badge">● 生产环境就绪 (80 端口代理)</div>
        <div class="info">
            <div><strong>后端容器 ID：</strong>%s</div>
            <div><strong>您的真实 IP：</strong>%s</div>
            <div><strong>服务器时间：</strong>%s</div>
            <div><strong>健康检查接口：</strong><a href="/health">/health</a></div>
        </div>
    </div>
</body>
</html>`

// 获取经过 Nginx 代理后的真实客户端 IP
func getClientIP(r *http.Request) string {
	if ip := r.Header.Get("X-Real-IP"); ip != "" {
		return ip
	}
	if ip := r.Header.Get("X-Forwarded-For"); ip != "" {
		return ip
	}
	return r.RemoteAddr
}

func main() {
	http.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/" {
			http.NotFound(w, r)
			return
		}
		hostname, _ := os.Hostname()
		clientIP := getClientIP(r)
		currentTime := time.Now().Format("2006-01-02 15:04:05 MST")

		w.Header().Set("Content-Type", "text/html; charset=utf-8")
		fmt.Fprintf(w, indexHTML, hostname, clientIP, currentTime)
	})

	http.HandleFunc("/health", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(http.StatusOK)
		w.Write([]byte(`{"status":"ok","proxy":"nginx"}`))
	})

	port := "8080"
	log.Printf("Go 后端服务已启动，内部监听端口 :%s", port)
	if err := http.ListenAndServe(":"+port, nil); err != nil {
		log.Fatalf("服务启动失败: %v", err)
	}
}

