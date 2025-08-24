-- Basic pgTAP tests for database setup
BEGIN;

-- Plan the number of tests
SELECT plan(6);

-- Test 1: Check if PostGIS extension is installed
SELECT has_extension('postgis', 'PostGIS extension should be installed');

-- Test 2: Check if pgTAP extension is installed
SELECT has_extension('pgtap', 'pgTAP extension should be installed');

-- Test 3: Test basic PostGIS functionality
SELECT ok(
    ST_AsText(ST_GeomFromText('POINT(0 0)')) = 'POINT(0 0)',
    'PostGIS should work correctly'
);

-- Test 4: Check if we can create a geometry column
CREATE TEMPORARY TABLE test_geom (
    id SERIAL PRIMARY KEY,
    geom GEOMETRY(POINT, 4326)
);

SELECT has_table('test_geom', 'Should be able to create table with geometry column');

-- Test 5: Test geometry insertion and retrieval
INSERT INTO test_geom (geom) VALUES (ST_GeomFromText('POINT(-122.4194 37.7749)', 4326));

SELECT is(
    ST_AsText(ST_Transform((SELECT geom FROM test_geom WHERE id = 1), 4326)),
    'POINT(-122.4194 37.7749)',
    'Should be able to insert and retrieve geometry data'
);

-- Test 6: Test spatial query
SELECT ok(
    ST_DWithin(
        ST_GeomFromText('POINT(-122.4194 37.7749)', 4326),
        ST_GeomFromText('POINT(-122.4094 37.7649)', 4326),
        0.1
    ),
    'Should be able to perform spatial distance queries'
);

-- Finish the tests
SELECT finish();

ROLLBACK;
