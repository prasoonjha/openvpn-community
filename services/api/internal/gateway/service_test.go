package gateway

import (
	"context"
	"errors"
	"testing"
)

type fakeRepository struct {
	gateways []Gateway
	err      error
	calls    int
}

func (f *fakeRepository) List(context.Context) ([]Gateway, error) {
	f.calls++
	return f.gateways, f.err
}

func TestServiceList(t *testing.T) {
	repository := &fakeRepository{gateways: []Gateway{{ID: "gateway-1"}}}
	service := NewService(repository)

	got, err := service.List(context.Background())
	if err != nil {
		t.Fatal(err)
	}
	if repository.calls != 1 {
		t.Fatalf("repository called %d times, want 1", repository.calls)
	}
	if len(got) != 1 || got[0].ID != "gateway-1" {
		t.Fatalf("unexpected gateways: %#v", got)
	}
}

func TestServicePropagatesRepositoryError(t *testing.T) {
	want := errors.New("database unavailable")
	service := NewService(&fakeRepository{err: want})

	_, err := service.List(context.Background())
	if !errors.Is(err, want) {
		t.Fatalf("want error %v, got %v", want, err)
	}
}
