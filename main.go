package main

import (
	"encoding/json"
	"log"
	"net/http"
	"os"
	"runtime"
	"time"
)

type PingResponse struct {
	Status     string            `json:"status"`
	Message    string            `json:"message"`
	ServerTime string            `json:"server_time"`
	GoVersion  string            `json:"go_version"`
	Headers    map[string]string `json:"forwarded_headers"`
}

func main() {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8081"
	}

	http.HandleFunc("/api/ping", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json; charset=utf-8")

		resp := PingResponse{
			Status:     "ok",
			Message:    "Go 后端响应成功！",
			ServerTime: time.Now().Format("2006-01-02 15:04:05"),
			GoVersion:  runtime.Version(),
			Headers: map[string]string{
				"Host":            r.Host,
				"X-Real-IP":       r.Header.Get("X-Real-IP"),
				"X-Forwarded-For": r.Header.Get("X-Forwarded-For"),
			},
		}
		json.NewEncoder(w).Encode(resp)
	})

	log.Printf("Go server listening on 127.0.0.1:%s\n", port)
	if err := http.ListenAndServe("127.0.0.1:"+port, nil); err != nil {
		log.Fatal(err)
	}
}
