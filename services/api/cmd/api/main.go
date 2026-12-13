package main

import (
	"context"
	"encoding/json"
	"log"
	"net/http"
	"os"
	"time"

	"github.com/example/openvpn-community/services/api/internal/database"
	"github.com/example/openvpn-community/services/api/internal/gateway"
)

type response struct {
	Data any `json:"data"`
}

func main() {
	ctx := context.Background()
	databaseURL := os.Getenv("DATABASE_URL")
	if databaseURL == "" {
		log.Fatal("DATABASE_URL is required")
	}

	pool, err := database.Open(ctx, databaseURL)
	if err != nil {
		log.Fatal(err)
	}
	defer pool.Close()

	if err := database.RunMigrations(ctx, pool); err != nil {
		log.Fatal(err)
	}

	gatewayService := gateway.NewService(gateway.NewPostgresRepository(pool))
	server := newServer(gatewayService)

	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	httpServer := &http.Server{
		Addr:              ":" + port,
		Handler:           securityHeaders(server),
		ReadHeaderTimeout: 5 * time.Second,
	}

	log.Printf("API listening on :%s (local development only)", port)
	log.Fatal(httpServer.ListenAndServe())
}

type gatewayLister interface {
	List(ctx context.Context) ([]gateway.Gateway, error)
}

func newServer(gateways gatewayLister) *http.ServeMux {
	mux := http.NewServeMux()

	mux.HandleFunc("GET /health", func(w http.ResponseWriter, r *http.Request) {
		writeJSON(w, http.StatusOK, map[string]string{
			"status":  "ok",
			"service": "openvpn-community-api",
			"mode":    "local-development",
		})
	})

	mux.HandleFunc("GET /api/v1/gateways", func(w http.ResponseWriter, r *http.Request) {
		data, err := gateways.List(r.Context())
		if err != nil {
			log.Printf("list gateways: %v", err)
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "gateway_list_failed"})
			return
		}
		writeJSON(w, http.StatusOK, response{Data: data})
	})

	mux.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "not_found"})
	})
	return mux
}

func securityHeaders(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("X-Content-Type-Options", "nosniff")
		w.Header().Set("Referrer-Policy", "no-referrer")
		w.Header().Set("Cache-Control", "no-store")
		next.ServeHTTP(w, r)
	})
}

func writeJSON(w http.ResponseWriter, status int, value any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	if err := json.NewEncoder(w).Encode(value); err != nil {
		log.Printf("encode response: %v", err)
	}
}
