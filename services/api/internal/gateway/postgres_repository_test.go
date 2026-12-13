package gateway

import (
	"context"
	"os"
	"testing"

	"github.com/example/openvpn-community/services/api/internal/database"
)

func TestPostgresRepositoryListAndMigrations(t *testing.T) {
	databaseURL := os.Getenv("TEST_DATABASE_URL")
	if databaseURL == "" {
		t.Skip("TEST_DATABASE_URL is not set")
	}

	ctx := context.Background()
	pool, err := database.Open(ctx, databaseURL)
	if err != nil {
		t.Fatal(err)
	}
	defer pool.Close()

	if err := database.RunMigrations(ctx, pool); err != nil {
		t.Fatal(err)
	}
	if err := database.RunMigrations(ctx, pool); err != nil {
		t.Fatalf("second migration run should be idempotent: %v", err)
	}

	const testID = "integration-test-gateway"
	if _, err := pool.Exec(ctx, `
		INSERT INTO gateways (id, name, region, endpoint, status)
		VALUES ($1, 'Integration test gateway', 'Test region', 'not-configured', 'demo')
		ON CONFLICT (id) DO UPDATE SET name = EXCLUDED.name
	`, testID); err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() {
		_, _ = pool.Exec(context.Background(), "DELETE FROM gateways WHERE id = $1", testID)
	})

	gateways, err := NewPostgresRepository(pool).List(ctx)
	if err != nil {
		t.Fatal(err)
	}
	found := false
	for _, gateway := range gateways {
		if gateway.ID == testID {
			found = true
			break
		}
	}
	if !found {
		t.Fatalf("gateway %q was not returned", testID)
	}
}
