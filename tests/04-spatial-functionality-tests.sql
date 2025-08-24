-- ==========================================================
-- Spatial Functionality Tests
-- Tests PostGIS spatial operations and geometry handling
-- ==========================================================

BEGIN;

SELECT plan(13);

-- Test 1: Verify PostGIS functions work
SELECT ok(
    ST_IsValid(ST_GeomFromText('POINT(0 0)', 4326)),
    'Should be able to create valid geometries'
);

-- Test 2: Test spatial reference system
SELECT is(
    ST_SRID(ST_GeomFromText('POINT(0 0)', 4326)),
    4326,
    'Geometry should have correct SRID'
);

-- Test 3: Test distance calculations work
SELECT ok(
    ST_Distance(
        ST_GeomFromText('POINT(0 0)', 4326),
        ST_GeomFromText('POINT(1 1)', 4326)
    ) > 0,
    'Distance calculation should work'
);

-- Test 4: Test spatial indexes exist
SELECT has_index('places', 'idx_places_location', 'places should have spatial index');
SELECT has_index('areas', 'idx_areas_boundary', 'areas should have spatial index');

-- Test 5: Test geometry types are correct
SELECT col_type_is('places', 'location', 'geometry(Point,4326)', 'places.location should be Point geometry');
SELECT col_type_is('areas', 'boundary', 'geometry(Polygon,4326)', 'areas.boundary should be Polygon geometry');

-- Test 6: Test spatial containment
-- Create a test polygon and point
CREATE TEMPORARY TABLE test_spatial AS
SELECT 
    ST_GeomFromText('POLYGON((0 0, 2 0, 2 2, 0 2, 0 0))', 4326) as test_polygon,
    ST_GeomFromText('POINT(1 1)', 4326) as test_point_inside,
    ST_GeomFromText('POINT(3 3)', 4326) as test_point_outside;

SELECT ok(
    (SELECT ST_Contains(test_polygon, test_point_inside) FROM test_spatial),
    'Point should be contained within polygon'
);

SELECT ok(
    NOT (SELECT ST_Contains(test_polygon, test_point_outside) FROM test_spatial),
    'Point should not be contained within polygon'
);

-- Test 7: Test real data spatial queries
SELECT ok(
    (SELECT COUNT(*) FROM places WHERE ST_IsValid(location)) = (SELECT COUNT(*) FROM places),
    'All place geometries should be valid'
);

SELECT ok(
    (SELECT COUNT(*) FROM areas WHERE ST_IsValid(boundary)) = (SELECT COUNT(*) FROM areas),
    'All area geometries should be valid'
);

-- Test 8: Test spatial proximity queries
SELECT ok(
    EXISTS(
        SELECT 1 FROM places p1, places p2 
        WHERE p1.id != p2.id 
        AND ST_DWithin(
            ST_Transform(p1.location, 3857),
            ST_Transform(p2.location, 3857),
            20000000  -- 20,000km in meters (covers global distances)
        )
    ),
    'Should be able to find places within distance of each other'
);

-- Test 9: Test geometry transformation
SELECT ok(
    ST_SRID(ST_Transform(ST_GeomFromText('POINT(-74.006 40.7128)', 4326), 3857)) = 3857,
    'Should be able to transform geometries to different projections'
);

SELECT finish();

ROLLBACK;
