package main

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/example/openvpn-community/services/api/internal/gateway"
)

func TestHealth(t *testing.T) {
	mux := newServer(fakeGatewayLister{})

	req := httptest.NewRequest(http.MethodGet, "/health", nil)
	rec := httptest.NewRecorder()
	mux.ServeHTTP(rec, req)

	if rec.Code != http.StatusOK {
		t.Fatalf("want status %d, got %d", http.StatusOK, rec.Code)
	}
	if got := rec.Header().Get("Content-Type"); got != "application/json; charset=utf-8" {
		t.Fatalf("unexpected content type: %q", got)
	}
}

func TestGatewayListUsesServiceData(t *testing.T) {
	want := []gateway.Gateway{{
		ID: "gateway-1", Name: "Test Gateway", Region: "Test", Endpoint: "not-configured", Status: "demo",
	}}
	mux := newServer(fakeGatewayLister{gateways: want})

	req := httptest.NewRequest(http.MethodGet, "/api/v1/gateways", nil)
	rec := httptest.NewRecorder()
	mux.ServeHTTP(rec, req)

	if rec.Code != http.StatusOK {
		t.Fatalf("want status %d, got %d", http.StatusOK, rec.Code)
	}
	var got struct {
		Data []gateway.Gateway `json:"data"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &got); err != nil {
		t.Fatal(err)
	}
	if len(got.Data) != 1 || got.Data[0].ID != want[0].ID {
		t.Fatalf("unexpected gateway data: %#v", got.Data)
	}
}

func TestGatewayListFailure(t *testing.T) {
	mux := newServer(fakeGatewayLister{err: errors.New("database unavailable")})

	req := httptest.NewRequest(http.MethodGet, "/api/v1/gateways", nil)
	rec := httptest.NewRecorder()
	mux.ServeHTTP(rec, req)

	if rec.Code != http.StatusInternalServerError {
		t.Fatalf("want status %d, got %d", http.StatusInternalServerError, rec.Code)
	}
}

type fakeGatewayLister struct {
	gateways []gateway.Gateway
	err      error
}

func (f fakeGatewayLister) List(context.Context) ([]gateway.Gateway, error) {
	return f.gateways, f.err
}
