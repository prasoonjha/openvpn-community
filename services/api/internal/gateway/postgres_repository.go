package gateway

import (
	"context"

	"github.com/jackc/pgx/v5/pgxpool"
)

type PostgresRepository struct {
	pool *pgxpool.Pool
}

func NewPostgresRepository(pool *pgxpool.Pool) *PostgresRepository {
	return &PostgresRepository{pool: pool}
}

func (r *PostgresRepository) List(ctx context.Context) ([]Gateway, error) {
	rows, err := r.pool.Query(ctx, `
		SELECT id, name, region, endpoint, status
		FROM gateways
		ORDER BY id
	`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	gateways := make([]Gateway, 0)
	for rows.Next() {
		var gateway Gateway
		if err := rows.Scan(&gateway.ID, &gateway.Name, &gateway.Region, &gateway.Endpoint, &gateway.Status); err != nil {
			return nil, err
		}
		gateways = append(gateways, gateway)
	}
	if err := rows.Err(); err != nil {
		return nil, err
	}
	return gateways, nil
}
