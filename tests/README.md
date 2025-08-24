# PostgreSQL CI Test Suite

This directory contains comprehensive pgTAP tests for the PostgreSQL spatial database setup.

## Test Files Overview

| Test File | Description | Test Count | Focus Area |
|-----------|-------------|------------|------------|
| `00-test-runner.sql` | Test environment validation and overview | 8 | Environment setup |
| `01-basic-tests.sql` | Basic PostGIS and pgTAP functionality | 6 | Core functionality |
| `02-schema-tests.sql` | Schema operations and placeholder replacement | 4 | Schema handling |
| `03-data-integrity-tests.sql` | Foreign keys, constraints, data validation | 15 | Data integrity |
| `04-spatial-functionality-tests.sql` | PostGIS spatial operations and geometry | 12 | Spatial features |
| `05-migration-data-tests.sql` | Migration data validation and consistency | 20 | Data migration |
| `06-performance-tests.sql` | Index usage and query performance | 10 | Performance |
| `07-edge-case-tests.sql` | Boundary conditions and error scenarios | 15 | Edge cases |
| `08-security-tests.sql` | Access controls and security features | 12 | Security |

**Total Tests: ~102 individual test assertions**

## Test Categories

### 🔧 Core Infrastructure Tests
- Extension availability (PostGIS, pgTAP)
- Schema creation and access
- Database connectivity
- Basic spatial operations

### 📊 Data Integrity Tests
- Primary key constraints
- Foreign key relationships
- Unique constraints
- NOT NULL constraints
- Data consistency checks

### 🗺️ Spatial Functionality Tests
- Geometry creation and validation
- Spatial reference systems (SRID)
- Distance calculations
- Spatial indexes
- Geometry transformations
- Spatial containment queries

### 📈 Performance Tests
- Index existence and usage
- Query performance validation
- Spatial query optimization
- Join performance
- Aggregation performance

### 🛡️ Security Tests
- Schema access controls
- Function permissions
- Table privileges
- SQL injection prevention
- System catalog protection

### ⚠️ Edge Case Tests
- Invalid geometry handling
- Coordinate boundary conditions
- Error condition handling
- Large data handling
- Type conversion edge cases

## Running Tests

### Run All Tests
```bash
make test
```

### Run Individual Test Files
```bash
make test-single TEST=01-basic-tests.sql
make test-single TEST=03-data-integrity-tests.sql
```

### List Available Tests
```bash
make list-tests
```

### Run with Verbose Output
```bash
make test-verbose
```

## Test Structure

Each test file follows this structure:

```sql
-- Test file header with description
BEGIN;

SELECT plan(N);  -- Number of planned tests

-- Test 1: Description
SELECT test_function(...);

-- Test 2: Description  
SELECT test_function(...);

-- ... more tests

SELECT finish();

ROLLBACK;
```

## Common pgTAP Functions Used

### Table and Schema Tests
- `has_table(table, description)` - Table exists
- `has_schema(schema, description)` - Schema exists
- `has_pk(table, description)` - Primary key exists
- `has_fk(table, description)` - Foreign key exists
- `has_index(table, index, description)` - Index exists

### Column Tests
- `col_not_null(table, column, description)` - Column is NOT NULL
- `col_is_unique(table, column, description)` - Column has unique constraint
- `col_type_is(table, column, type, description)` - Column has specific type

### Data and Logic Tests
- `ok(boolean, description)` - General boolean test
- `is(actual, expected, description)` - Equality test
- `throws_ok(sql, error_code, description)` - Error handling test

### Extension Tests
- `has_extension(extension, description)` - Extension is installed
- `has_function_privilege(user, function, privilege)` - Function permissions

## Test Data Dependencies

Tests assume the following sample data from migrations:

### Users Table
- 3 users: alice, bob, carol
- Valid email addresses
- Unique usernames

### Places Table  
- 3+ places including Central Park, Golden Gate Bridge, Eiffel Tower
- Valid Point geometries with SRID 4326
- Foreign key references to users

### Areas Table
- 2+ areas including Manhattan, San Francisco Bay
- Valid Polygon geometries with SRID 4326
- Foreign key references to users

### Visits Table
- 4+ visit records
- Valid foreign key references
- Realistic timestamp data

## Spatial Test Coverage

### Geometry Types Tested
- Point geometries (places)
- Polygon geometries (areas)
- Empty geometries
- Invalid geometries

### Spatial Operations Tested
- Geometry creation (`ST_GeomFromText`)
- Validity checking (`ST_IsValid`)
- Distance calculations (`ST_Distance`, `ST_DWithin`)
- Spatial containment (`ST_Contains`)
- Coordinate transformation (`ST_Transform`)
- SRID handling

### Coordinate Systems
- WGS84 (SRID 4326) - Geographic coordinates
- Web Mercator (SRID 3857) - Projected coordinates for distance calculations

## Error Scenarios Tested

### Constraint Violations
- Duplicate username insertion
- Invalid foreign key references
- NULL value insertion where NOT NULL required

### Spatial Errors
- Invalid geometry creation
- SRID mismatches
- Self-intersecting polygons
- Coordinate boundary violations

### Security Scenarios
- System catalog access attempts
- Privilege escalation attempts
- SQL injection patterns

## Performance Considerations

Tests validate that:
- Spatial indexes exist on geometry columns
- Foreign key relationships are properly indexed
- Common query patterns perform efficiently
- Large dataset operations complete successfully

## Extending the Test Suite

To add new tests:

1. Create new `.sql` file in tests directory
2. Follow the pgTAP structure (BEGIN, plan, tests, finish, ROLLBACK)
3. Update this README with test description
4. Run `make check-tests` to validate

### Test Naming Convention
- `NN-category-tests.sql` where NN is sequence number
- Use descriptive category names
- Keep test files focused on specific areas

## Troubleshooting Tests

### Common Issues
1. **Schema reference errors**: Ensure using current_schema() or table names without schema prefix
2. **Data dependency failures**: Check that migration data loaded correctly  
3. **Extension missing**: Verify PostGIS and pgTAP are installed
4. **Permission errors**: Check user privileges on test database

### Debugging Failed Tests
```bash
# Run specific test with detailed output
make test-single TEST=failing-test.sql

# Check database state
make connect
# Then run: \dt, \di, SELECT * FROM table_name;

# View container logs
make logs
```

## Test Philosophy

These tests follow the principle of:
- **Comprehensive coverage** - Test all major functionality
- **Isolation** - Each test is independent and uses transactions
- **Realistic scenarios** - Test actual use cases, not just happy paths
- **Performance awareness** - Validate that queries will perform well
- **Security consciousness** - Ensure proper access controls

The test suite serves as both validation and documentation of the expected database behavior.
