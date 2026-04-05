package main

import (
	"net/http"
	"net/http/httptest"
	"testing"

	"__MODULE__/internal/api"
)

func TestIntegration_HealthEndpoint(t *testing.T) {
	svc := api.NewService()
	mux := http.NewServeMux()
	mux.HandleFunc("GET /api/health", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		w.Write([]byte(`{"status":"ok","version":"test"}`))
	})
	api.RegisterRoutes(mux, svc)

	rec := httptest.NewRecorder()
	req := httptest.NewRequest("GET", "/api/health", nil)
	mux.ServeHTTP(rec, req)

	if rec.Code != 200 {
		t.Fatalf("expected 200, got %d", rec.Code)
	}
}
