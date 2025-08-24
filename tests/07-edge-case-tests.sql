-- ==========================================================
-- Edge Case and Error Handling Tests
-- Tests boundary conditions and error scenarios
-- ==========================================================

BEGIN;

SELECT plan(16);

-- Test 1: Test NULL handling in spatial operations
SELECT ok(
    ST_IsValid(ST_GeomFromText('POINT(0 0)', 4326)) IS NOT NULL,
    'Valid geometry should not be NULL'
);

-- Test 2: Test invalid geometry handling
SELECT throws_ok(
    $$SELECT ST_GeomFromText('INVALID GEOMETRY', 4326)$$,
    NULL,
    'Invalid geometry should throw error'
);

-- Test 3: Test coordinate boundary conditions
-- Test extreme coordinates
SELECT ok(
    ST_IsValid(ST_GeomFromText('POINT(-180 -90)', 4326)),
    'Should handle minimum coordinate values'
);

SELECT ok(
    ST_IsValid(ST_GeomFromText('POINT(180 90)', 4326)),
    'Should handle maximum coordinate values'
);

-- Test 4: Test empty geometry handling
SELECT ok(
    ST_IsEmpty(ST_GeomFromText('POINT EMPTY', 4326)),
    'Should be able to create empty geometries'
);

-- Test 5: Test large polygon handling
CREATE TEMPORARY TABLE test_large_polygon AS
SELECT ST_GeomFromText(
    'POLYGON((-180 -90, 180 -90, 180 90, -180 90, -180 -90))',
    4326
) as world_polygon;

SELECT ok(
    ST_IsValid((SELECT world_polygon FROM test_large_polygon)),
    'Should handle large world-spanning polygons'
);

-- Test 6: Test constraint violations
-- Try to insert duplicate username (should fail due to unique constraint)
SELECT throws_ok(
    $$INSERT INTO users (username, email) VALUES ('alice', 'alice2@example.com')$$,
    '23505',  -- unique violation error code
    'duplicate key value violates unique constraint "users_username_key"',
    'Should prevent duplicate usernames'
);

-- Test 7: Test foreign key constraint violations
SELECT throws_ok(
    $$INSERT INTO places (name, location, owner_id) VALUES ('Test Place', ST_GeomFromText('POINT(0 0)', 4326), 999)$$,
    '23503',  -- foreign key violation error code
    'insert or update on table "places" violates foreign key constraint "places_owner_id_fkey"',
    'Should prevent invalid foreign key references'
);

-- Test 8: Test spatial reference system handling
-- Try to mix different SRIDs
SELECT throws_ok(
    $$SELECT ST_Distance(
        ST_GeomFromText('POINT(0 0)', 4326),
        ST_GeomFromText('POINT(0 0)', 3857)
    )$$,
    NULL,
    'Should handle SRID mismatch appropriately'
);

-- Test 9: Test very small distances
CREATE TEMPORARY TABLE test_precision AS
SELECT 
    ST_GeomFromText('POINT(0.0000000 0.0000000)', 4326) as point1,
    ST_GeomFromText('POINT(0.0000001 0.0000001)', 4326) as point2;

SELECT ok(
    (SELECT ST_Distance(point1, point2) FROM test_precision) >= 0,
    'Should handle very small coordinate differences'
);

-- Test 10: Test NULL coordinate handling
SELECT ok(
    ST_GeomFromText('POINT(0 0)', 4326) IS NOT NULL,
    'Valid coordinates should create non-NULL geometry'
);

-- Test 11: Test polygon self-intersection
CREATE TEMPORARY TABLE test_invalid_polygon AS
SELECT ST_GeomFromText(
    'POLYGON((0 0, 2 0, 0 2, 2 2, 0 0))',  -- Self-intersecting polygon
    4326
) as bad_polygon;

SELECT ok(
    NOT ST_IsValid((SELECT bad_polygon FROM test_invalid_polygon)),
    'Self-intersecting polygon should be invalid'
);

-- Test 12: Test very long text fields
CREATE TEMPORARY TABLE test_long_text AS
SELECT repeat('a', 1000) as long_string;

SELECT ok(
    length((SELECT long_string FROM test_long_text)) = 1000,
    'Should handle long text strings'
);

-- Test 13: Test date boundary conditions
CREATE TEMPORARY TABLE test_dates AS
SELECT 
    '1900-01-01'::date as old_date,
    '2100-12-31'::date as future_date,
    NOW() as current_time;

SELECT ok(
    (SELECT old_date FROM test_dates) < CURRENT_DATE,
    'Should handle old dates correctly'
);

-- Test 14: Test timezone handling
SELECT ok(
    NOW() AT TIME ZONE 'UTC' IS NOT NULL,
    'Should handle timezone conversions'
);

-- Test 15: Test case sensitivity in text searches
SELECT ok(
    (
        SELECT COUNT(*) FROM places 
        WHERE LOWER(name) = LOWER('CENTRAL PARK')
    ) = (
        SELECT COUNT(*) FROM places 
        WHERE name ILIKE 'central park'
    ),
    'Case-insensitive searches should be consistent'
);

SELECT finish();

ROLLBACK;
