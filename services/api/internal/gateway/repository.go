package gateway

import "context"

type Repository interface {
	List(ctx context.Context) ([]Gateway, error)
}
