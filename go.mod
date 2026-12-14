cat << 'EOF' > main.go
package main

import (
	"encoding/json"
	"log"
	"net/http"
	"os"
	"time"
)

type Response struct {
	Status    string `json:"status"`
	Message   string `json:"message"`
	Path      string `json:"received_path"`
	Timestamp string `json:"timestamp"`
}

func apiHandler(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	resp := Response{
		Status:    "ok",
		Message:   "Go 后端响应成功！",
		Path:      r.URL.Path,
		Timestamp: time.Now().Format("2006-01-02 15:04:05"),
	}
	json.NewEncoder(w).Encode(resp)
}

func main() {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8081"
	}

	mux := http.NewServeMux()
	mux.HandleFunc("/health", apiHandler)
	mux.HandleFunc("/api/ping", apiHandler)
	mux.HandleFunc("/ping", apiHandler)

	addr := "127.0.0.1:" + port
	log.Printf("Go 测试服务已启动，监听地址: %s\n", addr)
	if err := http.ListenAndServe(addr, mux); err != nil {
		log.Fatalf("服务启动失败: %v", err)
	}
}
EOF
