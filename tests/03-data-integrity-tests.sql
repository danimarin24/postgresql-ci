-- ==========================================================
-- Data Integrity and Constraint Tests
-- Tests foreign keys, constraints, and data validation
-- ==========================================================

BEGIN;

SELECT plan(16);

-- Test 1: Check all expected tables exist
SELECT has_table('users', 'users table should exist');
SELECT has_table('places', 'places table should exist');
SELECT has_table('areas', 'areas table should exist');
SELECT has_table('visits', 'visits table should exist');

-- Test 2: Check primary keys exist
SELECT has_pk('users', 'users table should have primary key');
SELECT has_pk('places', 'places table should have primary key');
SELECT has_pk('areas', 'areas table should have primary key');
SELECT has_pk('visits', 'visits table should have primary key');

-- Test 3: Check foreign key constraints
SELECT has_fk('places', 'places should have foreign key to users');
SELECT has_fk('areas', 'areas should have foreign key to users');
SELECT has_fk('visits', 'visits should have foreign key constraints');

-- Test 4: Check unique constraints
SELECT col_is_unique('users', 'username', 'username should be unique');
SELECT col_is_unique('users', 'email', 'email should be unique');

-- Test 5: Check NOT NULL constraints on critical columns
SELECT col_not_null('users', 'username', 'username should not be null');
SELECT col_not_null('places', 'location', 'place location should not be null');

-- Test 6: Verify data was inserted during migration
SELECT ok(
    (SELECT COUNT(*) FROM users) >= 3,
    'Should have at least 3 users from migration'
);

SELECT finish();

ROLLBACK;
