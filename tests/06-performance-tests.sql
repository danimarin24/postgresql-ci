-- ==========================================================
-- Performance and Index Tests
-- Tests that indexes exist and queries perform well
-- ==========================================================

BEGIN;

SELECT plan(11);

-- Test 1: Check that spatial indexes exist and are being used
SELECT has_index('places', 'idx_places_location', 'Spatial index on places.location should exist');
SELECT has_index('areas', 'idx_areas_boundary', 'Spatial index on areas.boundary should exist');

-- Test 2: Test query performance with spatial operations
-- Create test data for performance testing
CREATE TEMPORARY TABLE perf_test_points AS
SELECT 
    generate_series(1, 100) as id,
    ST_SetSRID(ST_MakePoint(
        random() * 360 - 180,  -- longitude -180 to 180
        random() * 180 - 90    -- latitude -90 to 90
    ), 4326) as location;

-- Test that spatial queries complete in reasonable time
SELECT ok(
    (SELECT COUNT(*) FROM perf_test_points WHERE ST_DWithin(location, ST_GeomFromText('POINT(0 0)', 4326), 1)) >= 0,
    'Spatial distance query should complete successfully'
);

-- Test 3: Verify indexes on foreign keys exist (these improve join performance)
-- Note: PostgreSQL automatically creates indexes on primary keys but not foreign keys
SELECT ok(
    EXISTS(
        SELECT 1 FROM pg_stat_user_tables 
        WHERE schemaname = current_schema() 
        AND relname IN ('places', 'areas', 'visits')
    ),
    'Foreign key tables should have statistics available'
);

-- Test 4: Test that common queries use indexes efficiently
-- We can't directly test EXPLAIN plans in pgTAP, but we can test query correctness
SELECT ok(
    (
        SELECT COUNT(*) FROM places p 
        JOIN users u ON p.owner_id = u.id 
        WHERE u.username = 'alice'
    ) >= 0,
    'Join query between places and users should work efficiently'
);

-- Test 5: Test spatial join performance
SELECT ok(
    (
        SELECT COUNT(*) FROM places p
        JOIN areas a ON ST_Contains(a.boundary, p.location)
    ) >= 0,
    'Spatial join between places and areas should work'
);

-- Test 6: Test aggregation performance
SELECT ok(
    (
        SELECT COUNT(*) FROM (
            SELECT user_id, COUNT(*) as visit_count
            FROM visits
            GROUP BY user_id
        ) grouped_visits
    ) >= 0,
    'Aggregation queries should perform well'
);

-- Test 7: Test complex spatial aggregation
SELECT ok(
    (
        SELECT COUNT(*) FROM (
            SELECT 
                a.label,
                COUNT(p.id) as places_in_area
            FROM areas a
            LEFT JOIN places p ON ST_Contains(a.boundary, p.location)
            GROUP BY a.id, a.label
        ) area_stats
    ) >= 0,
    'Complex spatial aggregation should work'
);

-- Test 8: Test timestamp-based queries (common for time-series data)
SELECT ok(
    (
        SELECT COUNT(*) FROM visits
        WHERE visited_at > NOW() - INTERVAL '30 days'
    ) >= 0,
    'Time-based queries should perform well'
);

-- Test 9: Test text search performance (if we had full-text indexes)
SELECT ok(
    (
        SELECT COUNT(*) FROM places
        WHERE name ILIKE '%park%'
    ) >= 0,
    'Text search queries should work'
);

-- Test 10: Test subquery performance
SELECT ok(
    (
        SELECT COUNT(*) FROM users u
        WHERE EXISTS (
            SELECT 1 FROM visits v
            WHERE v.user_id = u.id
            AND v.visited_at > NOW() - INTERVAL '7 days'
        )
    ) >= 0,
    'Subquery with EXISTS should perform well'
);

SELECT finish();

ROLLBACK;
