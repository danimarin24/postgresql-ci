-- ==========================================================
-- Test Runner and Summary
-- Provides overview of all available tests
-- ==========================================================

BEGIN;

SELECT plan(8);

-- Test 1: Verify test environment
SELECT ok(
    current_database() = 'testdb',
    'Should be running in test database'
);

-- Test 2: Verify schema exists
SELECT has_schema(current_schema(), 'Test schema should exist');

-- Test 3: Verify required extensions
SELECT ok(
    EXISTS(SELECT 1 FROM pg_extension WHERE extname = 'postgis'),
    'PostGIS extension should be available'
);

SELECT ok(
    EXISTS(SELECT 1 FROM pg_extension WHERE extname = 'pgtap'),
    'pgTAP extension should be available'
);

-- Test 4: Verify core tables exist
SELECT ok(
    (
        SELECT COUNT(*) FROM information_schema.tables 
        WHERE table_schema = current_schema()
        AND table_name IN ('users', 'places', 'areas', 'visits')
    ) = 4,
    'All core tables should exist'
);

-- Test 5: Verify sample data exists
SELECT ok(
    (SELECT COUNT(*) FROM users) >= 3 AND
    (SELECT COUNT(*) FROM places) >= 3 AND
    (SELECT COUNT(*) FROM areas) >= 2 AND
    (SELECT COUNT(*) FROM visits) >= 4,
    'Sample data should be loaded'
);

-- Test 6: Verify spatial functionality
SELECT ok(
    ST_IsValid(ST_GeomFromText('POINT(0 0)', 4326)),
    'Basic spatial operations should work'
);

-- Test 7: Display test suite information
SELECT ok(
    true,
    'Test Suite Overview:
    01-basic-tests.sql          - Basic PostGIS and pgTAP functionality
    02-schema-tests.sql         - Schema-specific operations and SCHEMA_NAME replacement
    03-data-integrity-tests.sql - Foreign keys, constraints, and data validation
    04-spatial-functionality.sql - PostGIS spatial operations and geometry handling
    05-migration-data-tests.sql - Migration data validation and consistency
    06-performance-tests.sql    - Index usage and query performance
    07-edge-case-tests.sql      - Boundary conditions and error scenarios
    08-security-tests.sql       - Access controls and security features'
);

-- Summary information for debugging
SELECT diag('Database: ' || current_database());
SELECT diag('Schema: ' || current_schema());
SELECT diag('User: ' || current_user);
SELECT diag('PostgreSQL Version: ' || version());
SELECT diag('PostGIS Version: ' || PostGIS_Version());

-- Display table statistics
SELECT diag('Table Statistics:');
SELECT diag('  Users: ' || (SELECT COUNT(*) FROM users)::text || ' records');
SELECT diag('  Places: ' || (SELECT COUNT(*) FROM places)::text || ' records');
SELECT diag('  Areas: ' || (SELECT COUNT(*) FROM areas)::text || ' records');
SELECT diag('  Visits: ' || (SELECT COUNT(*) FROM visits)::text || ' records');

SELECT finish();

ROLLBACK;
