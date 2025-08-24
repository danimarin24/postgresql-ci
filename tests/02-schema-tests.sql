-- Schema-specific tests that demonstrate SCHEMA_NAME replacement
BEGIN;

SELECT plan(4);

-- Test 1: Check if we're in the correct schema
SELECT is(
    current_schema(),
    'public',
    'Should be using the correct schema'
);

-- Test 2: Create a test table in the current schema and verify
CREATE TEMPORARY TABLE schema_test (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    location GEOMETRY(POINT, 4326)
);

SELECT has_table('schema_test', 'Should be able to create tables in current schema');

-- Test 3: Test schema-qualified operations
INSERT INTO schema_test (name, location) VALUES 
    ('Test Point 1', ST_GeomFromText('POINT(-74.006 40.7128)', 4326)),
    ('Test Point 2', ST_GeomFromText('POINT(-87.6298 41.8781)', 4326));

SELECT is(
    (SELECT COUNT(*) FROM schema_test)::INTEGER,
    2,
    'Should be able to insert data into schema tables'
);

-- Test 4: Test spatial operations within schema
SELECT ok(
    (SELECT ST_Distance(
        (SELECT location FROM schema_test WHERE name = 'Test Point 1'),
        (SELECT location FROM schema_test WHERE name = 'Test Point 2')
    ) > 0),
    'Should be able to perform spatial calculations on schema data'
);

SELECT finish();

ROLLBACK;
