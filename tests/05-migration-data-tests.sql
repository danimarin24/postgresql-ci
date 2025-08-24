-- ==========================================================
-- Migration Data Validation Tests
-- Tests that migration data was loaded correctly
-- ==========================================================

BEGIN;

SELECT plan(21);

-- Test 1: Verify users were created correctly
SELECT is(
    (SELECT COUNT(*) FROM users)::INTEGER,
    3,
    'Should have exactly 3 users from migration'
);

-- Test 2: Check specific users exist
SELECT ok(
    EXISTS(SELECT 1 FROM users WHERE username = 'alice'),
    'User alice should exist'
);

SELECT ok(
    EXISTS(SELECT 1 FROM users WHERE username = 'bob'),
    'User bob should exist'
);

SELECT ok(
    EXISTS(SELECT 1 FROM users WHERE username = 'carol'),
    'User carol should exist'
);

-- Test 3: Verify places were created
SELECT ok(
    (SELECT COUNT(*) FROM places) >= 3,
    'Should have at least 3 places from migration'
);

-- Test 4: Check specific places exist with correct coordinates
SELECT ok(
    EXISTS(
        SELECT 1 FROM places 
        WHERE name = 'Central Park' 
        AND ST_X(location) BETWEEN -74 AND -73
        AND ST_Y(location) BETWEEN 40 AND 41
    ),
    'Central Park should exist with correct coordinates'
);

SELECT ok(
    EXISTS(
        SELECT 1 FROM places 
        WHERE name = 'Golden Gate Bridge'
        AND ST_X(location) BETWEEN -123 AND -122
        AND ST_Y(location) BETWEEN 37 AND 38
    ),
    'Golden Gate Bridge should exist with correct coordinates'
);

SELECT ok(
    EXISTS(
        SELECT 1 FROM places 
        WHERE name = 'Eiffel Tower'
        AND ST_X(location) BETWEEN 2 AND 3
        AND ST_Y(location) BETWEEN 48 AND 49
    ),
    'Eiffel Tower should exist with correct coordinates'
);

-- Test 5: Verify areas were created
SELECT ok(
    (SELECT COUNT(*) FROM areas) >= 2,
    'Should have at least 2 areas from migration'
);

-- Test 6: Check that areas are valid polygons
SELECT ok(
    (SELECT COUNT(*) FROM areas WHERE ST_GeometryType(boundary) = 'ST_Polygon') = (SELECT COUNT(*) FROM areas),
    'All areas should be polygons'
);

-- Test 7: Verify visits data
SELECT ok(
    (SELECT COUNT(*) FROM visits) >= 4,
    'Should have at least 4 visits from migration'
);

-- Test 8: Check foreign key relationships are valid
SELECT ok(
    (SELECT COUNT(*) FROM places WHERE owner_id NOT IN (SELECT id FROM users)) = 0,
    'All places should have valid owner references'
);

SELECT ok(
    (SELECT COUNT(*) FROM visits WHERE user_id NOT IN (SELECT id FROM users)) = 0,
    'All visits should have valid user references'
);

SELECT ok(
    (SELECT COUNT(*) FROM visits WHERE place_id NOT IN (SELECT id FROM places)) = 0,
    'All visits should have valid place references'
);

-- Test 9: Check timestamp fields
SELECT ok(
    (SELECT COUNT(*) FROM users WHERE created_at IS NULL) = 0,
    'All users should have creation timestamps'
);

SELECT ok(
    (SELECT COUNT(*) FROM places WHERE created_at IS NULL) = 0,
    'All places should have creation timestamps'
);

SELECT ok(
    (SELECT COUNT(*) FROM visits WHERE visited_at IS NULL) = 0,
    'All visits should have visit timestamps'
);

-- Test 10: Verify spatial relationships
SELECT ok(
    EXISTS(
        SELECT 1 FROM places p
        JOIN areas a ON ST_Contains(a.boundary, p.location)
        WHERE p.name = 'Central Park' AND a.label = 'Manhattan'
    ),
    'Central Park should be within Manhattan area'
);

-- Test 11: Check data consistency
SELECT ok(
    (SELECT COUNT(DISTINCT owner_id) FROM places) <= (SELECT COUNT(*) FROM users),
    'Number of place owners should not exceed number of users'
);

-- Test 12: Verify email format (basic check)
SELECT ok(
    (SELECT COUNT(*) FROM users WHERE email NOT LIKE '%@%') = 0,
    'All user emails should contain @ symbol'
);

-- Test 13: Check username uniqueness
SELECT is(
    (SELECT COUNT(DISTINCT username) FROM users)::INTEGER,
    (SELECT COUNT(*) FROM users)::INTEGER,
    'All usernames should be unique'
);

SELECT finish();

ROLLBACK;
