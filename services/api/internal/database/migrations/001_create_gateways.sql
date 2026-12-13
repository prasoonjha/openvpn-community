CREATE TABLE IF NOT EXISTS gateways (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    region TEXT NOT NULL,
    endpoint TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'demo'
);

INSERT INTO gateways (id, name, region, endpoint, status)
VALUES ('demo-ireland-1', 'Local demo gateway', 'Ireland (demo)', 'not-configured', 'demo')
ON CONFLICT (id) DO NOTHING;
