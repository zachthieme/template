package api

import "net/http"

type Service struct{}

func NewService() *Service {
	return &Service{}
}

func RegisterRoutes(mux *http.ServeMux, svc *Service) {
	// Register API routes here as the project grows.
}
